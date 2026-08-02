########################################
# General
########################################

variable "aws_region" {
  description = "AWS region to deploy all resources into"
  type        = string
  default     = "us-west-2"
}

variable "project_name" {
  description = "Project name used for resource tagging"
  type        = string
  default     = "goit-devops-final"
}

variable "environment" {
  description = "Environment name used for resource tagging"
  type        = string
  default     = "final-project"
}

########################################
# S3 backend (bootstrap)
########################################

variable "state_bucket_name" {
  description = "Name of the S3 bucket used to store Terraform state"
  type        = string
  default     = "yulia-final-project-tfstate-678780124631"
}

variable "state_lock_table_name" {
  description = "Name of the DynamoDB table used for Terraform state locking"
  type        = string
  default     = "final-project-terraform-locks"
}

variable "state_bucket_noncurrent_version_expiration_days" {
  description = "Days after which noncurrent (overwritten) Terraform state versions are permanently expired from the S3 bucket"
  type        = number
  default     = 90
}

########################################
# VPC
########################################

variable "vpc_name" {
  description = "Name tag for the VPC and its resources"
  type        = string
  default     = "final-project-vpc"
}

variable "vpc_cidr_block" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets (one per availability zone)"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets (one per availability zone)"
  type        = list(string)
  default     = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"]
}

variable "availability_zones" {
  description = "Availability zones to spread subnets across"
  type        = list(string)
  default     = ["us-west-2a", "us-west-2b", "us-west-2c"]
}

########################################
# ECR
########################################

variable "ecr_repository_name" {
  description = "Name of the ECR repository for the Django app image"
  type        = string
  default     = "django-app"
}

variable "ecr_scan_on_push" {
  description = "Enable automatic image vulnerability scanning on push"
  type        = bool
  default     = true
}

variable "ecr_image_tag_mutability" {
  description = "Whether image tags in the repository can be overwritten (MUTABLE or IMMUTABLE)"
  type        = string
  default     = "MUTABLE"
}

variable "ecr_untagged_image_expiry_days" {
  description = "Days after which untagged images are expired by the ECR lifecycle policy"
  type        = number
  default     = 14
}

variable "ecr_max_tagged_image_count" {
  description = "Maximum number of tagged images to retain before the oldest are expired by the ECR lifecycle policy"
  type        = number
  default     = 20
}

########################################
# EKS
########################################

variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
  default     = "final-project-eks"
}

variable "kubernetes_version" {
  description = "Kubernetes version for the EKS cluster"
  type        = string
  default     = "1.36"
}

variable "node_instance_types" {
  description = "EC2 instance types for the managed node group"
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

########################################
# RDS
########################################

variable "db_identifier" {
  description = "Identifier for the RDS instance"
  type        = string
  default     = "final-project-db"
}

variable "db_use_aurora" {
  description = "Deploy an Aurora cluster instead of a standard RDS instance"
  type        = bool
  default     = false
}

variable "db_engine" {
  description = "Database engine"
  type        = string
  default     = "postgres"
}

variable "db_engine_version" {
  description = "Database engine version"
  type        = string
  default     = "16.9"
}

variable "db_family" {
  description = "DB/cluster parameter group family matching db_engine + db_engine_version"
  type        = string
  default     = "postgres16"
}

variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.medium"
}

variable "db_allocated_storage" {
  description = "Allocated storage in GiB (standard RDS instance only)"
  type        = number
  default     = 20
}

variable "db_name" {
  description = "Name of the database created on the RDS instance"
  type        = string
  default     = "app_db"
}

variable "db_username" {
  description = "Master username for the RDS instance"
  type        = string
  default     = "app_user"
  sensitive   = true
}

variable "db_port" {
  description = "Port the database listens on"
  type        = number
  default     = 5432
}

variable "db_multi_az" {
  description = "Deploy the RDS instance in Multi-AZ mode"
  type        = bool
  default     = false
}

variable "db_backup_retention_period" {
  description = "Number of days to retain automated backups"
  type        = number
  default     = 7
}

variable "db_deletion_protection" {
  description = "Enable deletion protection on the RDS instance"
  type        = bool
  default     = false
}

variable "db_skip_final_snapshot" {
  description = "Skip creating a final snapshot when the RDS instance is destroyed"
  type        = bool
  default     = true
}

########################################
# Jenkins
########################################

variable "jenkins_namespace" {
  description = "Kubernetes namespace for Jenkins"
  type        = string
  default     = "jenkins"
}

variable "jenkins_chart_version" {
  # 5.7.7's default controller image (2.462.3) is too old for the *current*
  # (unpinned) plugin versions in modules/jenkins/values.yaml installPlugins -
  # they require Jenkins core >= 2.504.3, so the controller crashlooped on
  # first boot. 5.9.45 ships appVersion 2.568.1, which satisfies them.
  description = "Version of the jenkins/jenkins Helm chart"
  type        = string
  default     = "5.9.45"
}

variable "jenkins_persistence_size" {
  description = "Size of the persistent volume for the Jenkins controller (JENKINS_HOME)"
  type        = string
  default     = "8Gi"
}

variable "jenkins_service_account_name" {
  description = "Name of the IRSA-annotated ServiceAccount used by Jenkins agent pods (Kaniko -> ECR push)"
  type        = string
  default     = "jenkins-agent"
}

########################################
# Argo CD
########################################

variable "argocd_namespace" {
  description = "Kubernetes namespace for Argo CD"
  type        = string
  default     = "argocd"
}

variable "argocd_chart_version" {
  description = "Version of the argo/argo-cd Helm chart"
  type        = string
  default     = "7.7.11"
}

variable "git_repo_url" {
  description = "URL of the GitOps Git repository Argo CD tracks and Jenkins pushes image-tag updates to"
  type        = string
  default     = "https://github.com/Yulia739/goit-devops.git"
}

variable "git_target_revision" {
  description = "Git branch Argo CD tracks for sync"
  type        = string
  default     = "main"
}

variable "git_chart_path" {
  description = "Path within the Git repository to the Django app Helm chart"
  type        = string
  default     = "charts/django-app"
}

variable "django_app_name" {
  description = "Name of the Argo CD Application / Helm release for the Django app"
  type        = string
  default     = "django-app"
}

variable "django_app_namespace" {
  description = "Kubernetes namespace the Django app is deployed into"
  type        = string
  default     = "django-app"
}

########################################
# Monitoring (Prometheus + Grafana)
########################################

variable "monitoring_namespace" {
  description = "Kubernetes namespace for the Prometheus/Grafana monitoring stack"
  type        = string
  default     = "monitoring"
}

variable "monitoring_chart_version" {
  description = "Version of the prometheus-community/kube-prometheus-stack Helm chart"
  type        = string
  default     = "88.0.1"
}

variable "monitoring_grafana_service_name" {
  description = "Kubernetes Service name Grafana is exposed under (kubectl port-forward svc/<this> -n monitoring)"
  type        = string
  default     = "grafana"
}
