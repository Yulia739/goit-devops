variable "aws_region" {
  description = "AWS region for all resources"
  type        = string
  default     = "us-west-2"
}

variable "bucket_name" {
  description = "Name of the S3 bucket used to store Terraform state for lesson-8-9"
  type        = string
  default     = "yulia-lesson8-9-tfstate-678780124631"
}

variable "dynamodb_table_name" {
  description = "Name of the DynamoDB table used for Terraform state locking for lesson-8-9"
  type        = string
  default     = "terraform-locks-lesson8-9"
}

variable "vpc_name" {
  description = "Name tag of the existing VPC (created in lesson-5) to reuse for the EKS cluster"
  type        = string
  default     = "lesson-5-vpc"
}

variable "ecr_name" {
  description = "Name of the ECR repository for the Django application image"
  type        = string
  default     = "django-app"
}

variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
  default     = "lesson-8-9-eks"
}

variable "kubernetes_version" {
  description = "Kubernetes version for the EKS cluster"
  type        = string
  default     = "1.29"
}

variable "node_instance_types" {
  description = "EC2 instance types for the EKS managed node group"
  type        = list(string)
  default     = ["t3.medium"]
}

variable "node_desired_size" {
  description = "Desired number of worker nodes"
  type        = number
  default     = 2
}

variable "node_min_size" {
  description = "Minimum number of worker nodes"
  type        = number
  default     = 2
}

variable "node_max_size" {
  description = "Maximum number of worker nodes"
  type        = number
  default     = 4
}

variable "jenkins_admin_password" {
  description = "Initial Jenkins admin password"
  type        = string
  sensitive   = true
  default     = "changeMe123!"
}

variable "git_repo_url" {
  description = "URL of the Git repository containing charts/django-app that Argo CD tracks and Jenkins pushes image-tag updates to"
  type        = string
  default     = "https://github.com/Yulia739/goit-devops.git"
}

variable "git_target_revision" {
  description = "Git branch Argo CD tracks for sync (the branch Jenkins pushes the Helm chart update to)"
  type        = string
  default     = "main"
}

variable "git_chart_path" {
  description = "Path within the Git repository to the Helm chart"
  type        = string
  default     = "charts/django-app"
}

variable "django_app_namespace" {
  description = "Kubernetes namespace the Django app is deployed into"
  type        = string
  default     = "django-app"
}

# ---------- RDS / Aurora (modules/rds) ----------

variable "use_aurora" {
  description = "true -> Aurora PostgreSQL cluster (writer), false -> звичайна RDS PostgreSQL instance"
  type        = bool
  default     = false
}

variable "rds_instance_class" {
  description = "Клас інстансу БД"
  type        = string
  default     = "db.t3.medium"
}

variable "rds_engine_version" {
  description = "Версія PostgreSQL (16.4 -> family postgres16 / aurora-postgresql16)"
  type        = string
  default     = "16.4"
}

variable "rds_multi_az" {
  description = "Multi-AZ для звичайної RDS instance (ігнорується для Aurora)"
  type        = bool
  default     = false
}

variable "rds_db_name" {
  description = "Назва бази даних Django-застосунку (POSTGRES_DB)"
  type        = string
  default     = "app_db"
}

variable "rds_username" {
  description = "Master-користувач БД (POSTGRES_USER)"
  type        = string
  default     = "app_user"
}

variable "rds_password" {
  description = "Master-пароль БД (POSTGRES_PASSWORD). Без значення за замовчуванням - передайте через TF_VAR_rds_password або terraform.tfvars (не комітиться)"
  type        = string
  sensitive   = true
}
