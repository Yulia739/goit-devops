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
# (і, за потреби, Repository), який стежить за Git-репозиторієм із
# Helm-чартом django-app (charts/django-app) та автоматично синхронізує
# кластер після кожного push у main (саме туди Jenkins pipeline пушить
# оновлений image.tag).
resource "helm_release" "argocd_apps" {
  name             = "${var.release_name}-apps"
  chart            = "${path.module}/charts"
  version          = var.app_of_apps_chart_version
  namespace        = var.namespace
  create_namespace = false

  set {
    name  = "applications[0].name"
    value = var.app_name
  }

  set {
    name  = "applications[0].destinationNamespace"
    value = var.app_namespace
  }

  set {
    name  = "applications[0].repoURL"
    value = var.git_repo_url
  }

  set {
    name  = "applications[0].targetRevision"
    value = var.git_target_revision
  }

  # Helm's `--set` replaces list elements wholesale rather than merging by
  # index, so any field of applications[0] NOT set here is lost even though
  # charts/values.yaml has a default for it - automatedSync/createNamespace
  # gate the whole syncPolicy block in templates/application.yaml and have
  # no template-level fallback, so they MUST be set explicitly or Argo CD
  # silently falls back to manual-only sync.
  set {
    name  = "applications[0].automatedSync"
    value = "true"
  }

  set {
    name  = "applications[0].createNamespace"
    value = "true"
  }

  set {
    name  = "applications[0].path"
    value = var.git_chart_path
  }

  # Same wholesale-array-replace issue as above: repositories[0].name has a
  # chart default ("goit-devops-gitops") that gets silently dropped once any
  # repositories[0].* field is set here, leaving the Secret named "repo-"
  # (invalid Kubernetes object name) unless set explicitly too.
  set {
    name  = "repositories[0].name"
    value = "goit-devops-gitops"
  }

  set {
    name  = "repositories[0].url"
    value = var.git_repo_url
  }

  depends_on = [helm_release.argocd]
}
