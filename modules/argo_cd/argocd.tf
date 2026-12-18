resource "kubernetes_namespace" "argocd" {
  metadata {
    name = var.namespace
  }
}

resource "helm_release" "argocd" {
  name             = var.release_name
  repository       = var.chart_repository
  chart            = "argo-cd"
  version          = var.chart_version
  namespace        = var.namespace
  create_namespace = false
  timeout          = 600

  values = [
    templatefile("${path.module}/values.yaml", {
      admin_password_bcrypt = var.admin_password_bcrypt
    })
  ]

  depends_on = [kubernetes_namespace.argocd]
}

# App-of-Apps: локальний Helm-чарт (charts/) створює Argo CD Application
# (і Repository), який стежить за Git-репозиторієм із Helm-чартом django-app
# та автоматично синхронізує кластер після кожного push у main (саме туди
# Jenkins pipeline пушить оновлений image.tag).
#
# Якщо передано db_host (output модуля rds), Application додатково
# перевизначає значення чарта django-app: Django підключається до RDS/Aurora,
# а пароль береться з Kubernetes Secret "django-app-db" (не з Git).
locals {
  use_external_db = var.db_host != ""

  db_helm_parameters = local.use_external_db ? [
    { name = "env.POSTGRES_HOST", value = var.db_host },
    { name = "env.POSTGRES_PORT", value = tostring(var.db_port) },
    { name = "env.POSTGRES_DB", value = var.db_name },
    { name = "env.POSTGRES_USER", value = var.db_user },
    { name = "env.POSTGRES_SSLMODE", value = "require" },
    { name = "secret.existingSecret", value = local.db_secret_name },
  ] : []

  db_secret_name = "django-app-db"
}

resource "random_password" "django_secret_key" {
  length  = 50
  special = false
}

# Namespace застосунку створюємо тут, щоб Secret існував до першої синхронізації Argo CD.
resource "kubernetes_namespace" "app" {
  count = local.use_external_db ? 1 : 0

  metadata {
    name = var.app_namespace
  }
}

resource "kubernetes_secret" "django_db" {
  count = local.use_external_db ? 1 : 0

  metadata {
    name      = local.db_secret_name
    namespace = kubernetes_namespace.app[0].metadata[0].name
  }

  data = {
    POSTGRES_PASSWORD = var.db_password
    DJANGO_SECRET_KEY = random_password.django_secret_key.result
  }
}

resource "helm_release" "argocd_apps" {
  name             = "${var.release_name}-apps"
  chart            = "${path.module}/charts"
  version          = var.app_of_apps_chart_version
  namespace        = var.namespace
  create_namespace = false

  values = [
    yamlencode({
      applications = [{
        name                 = var.app_name
        destinationNamespace = var.app_namespace
        repoURL              = var.git_repo_url
        targetRevision       = var.git_target_revision
        path                 = var.git_chart_path
        helmParameters       = local.db_helm_parameters
      }]
      repositories = [{
        name = "goit-devops-gitops"
        url  = var.git_repo_url
        type = "git"
      }]
    })
  ]

  depends_on = [helm_release.argocd, kubernetes_secret.django_db]
}
