variable "cluster_name" {
  description = "Name of the EKS cluster Argo CD is deployed into"
  type        = string
}

variable "cluster_endpoint" {
  description = "API server endpoint of the EKS cluster"
  type        = string
}

variable "cluster_ca_certificate" {
  description = "Base64-encoded certificate authority data of the EKS cluster"
  type        = string
}

variable "aws_region" {
  description = "AWS region of the EKS cluster (used by the aws eks get-token exec plugin)"
  type        = string
}

variable "namespace" {
  description = "Kubernetes namespace to install Argo CD into"
  type        = string
  default     = "argocd"
}

variable "release_name" {
  description = "Helm release name for Argo CD"
  type        = string
  default     = "argocd"
}

variable "chart_version" {
  description = "Version of the argo/argo-cd Helm chart"
  type        = string
  default     = "7.7.11"
}

variable "chart_repository" {
  description = "Helm chart repository for Argo CD"
  type        = string
  default     = "https://argoproj.github.io/argo-helm"
}

variable "admin_password_bcrypt" {
  description = "Bcrypt hash of the Argo CD admin password (generate with `htpasswd -nbBC 10 \"\" <password> | tr -d ':\\n' | sed 's/$2y/$2a/'`). Leave empty to keep the chart-generated random initial admin secret."
  type        = string
  default     = ""
  sensitive   = true
}

variable "git_repo_url" {
  description = "URL of the Git repository containing the Helm chart Argo CD should track (the GitOps repo Jenkins pushes image-tag updates to)"
  type        = string
}

variable "git_target_revision" {
  description = "Git branch/tag Argo CD tracks for sync"
  type        = string
  default     = "main"
}

variable "git_chart_path" {
  description = "Path within the Git repository to the Helm chart (charts/django-app)"
  type        = string
  default     = "charts/django-app"
}

variable "app_name" {
  description = "Name of the Argo CD Application managing the Django app"
  type        = string
  default     = "django-app"
}

variable "app_namespace" {
  description = "Kubernetes namespace the Django app is deployed into by Argo CD"
  type        = string
  default     = "django-app"
}

variable "app_of_apps_chart_version" {
  description = "Version of the local charts/ (App-of-Apps) Helm chart that creates the Argo CD Application/AppProject resources"
  type        = string
  default     = "0.1.0"
}

# ---------- Підключення Django до БД (outputs модуля rds) ----------

variable "db_host" {
  description = "Hostname RDS/Aurora (module.rds.host). Порожнє значення -> чарт використовує локальну БД із values.yaml"
  type        = string
  default     = ""
}

variable "db_port" {
  description = "Порт БД"
  type        = number
  default     = 5432
}

variable "db_name" {
  description = "Назва БД (POSTGRES_DB)"
  type        = string
  default     = "app_db"
}

variable "db_user" {
  description = "Користувач БД (POSTGRES_USER)"
  type        = string
  default     = "app_user"
}

variable "db_password" {
  description = "Пароль БД (POSTGRES_PASSWORD). Зберігається у Kubernetes Secret, а не в Git"
  type        = string
  default     = ""
  sensitive   = true
}
