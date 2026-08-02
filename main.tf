terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.31"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

# Root-level kubernetes provider, used only for the namespace + credentials
# Secret that glue the rds/eks modules to the GitOps-deployed Django app
# (kubernetes_namespace.django_app / kubernetes_secret.django_app below).
# Configured against the cluster created by module.eks in this same apply —
# host/CA are unknown at plan time, which is fine because only *resources*
# (not data sources) use this provider. Same exec-based auth pattern as the
# local providers.tf in modules/jenkins, modules/argo_cd and modules/monitoring.
provider "kubernetes" {
  host                   = module.eks.cluster_endpoint
  cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", module.eks.cluster_name, "--region", var.aws_region]
  }
}

########################################
# Terraform state backend (S3 + DynamoDB)
########################################

module "s3_backend" {
  source = "./modules/s3-backend"

  bucket_name                        = var.state_bucket_name
  table_name                         = var.state_lock_table_name
  noncurrent_version_expiration_days = var.state_bucket_noncurrent_version_expiration_days
}

########################################
# Networking
########################################

module "vpc" {
  source = "./modules/vpc"

  vpc_name           = var.vpc_name
  vpc_cidr_block     = var.vpc_cidr_block
  public_subnets     = var.public_subnet_cidrs
  private_subnets    = var.private_subnet_cidrs
  availability_zones = var.availability_zones
  cluster_name       = var.cluster_name
}

########################################
# Container registry
########################################

module "ecr" {
  source = "./modules/ecr"

  ecr_name                   = var.ecr_repository_name
  scan_on_push               = var.ecr_scan_on_push
  image_tag_mutability       = var.ecr_image_tag_mutability
  untagged_image_expiry_days = var.ecr_untagged_image_expiry_days
  max_tagged_image_count     = var.ecr_max_tagged_image_count
}

########################################
# Kubernetes cluster
########################################

module "eks" {
  source = "./modules/eks"

  cluster_name       = var.cluster_name
  kubernetes_version = var.kubernetes_version
  aws_region         = var.aws_region

  cluster_subnet_ids = concat(module.vpc.public_subnet_ids, module.vpc.private_subnet_ids)
  node_subnet_ids    = module.vpc.private_subnet_ids

  node_instance_types = var.node_instance_types
  node_desired_size   = var.node_desired_size
  node_min_size       = var.node_min_size
  node_max_size       = var.node_max_size
}

########################################
# Database
########################################

# Generated instead of hardcoded so the master password never appears in
# committed code; it only ever lives in Terraform state (S3, encrypted) and
# the Kubernetes Secret created below for the Django app.
resource "random_password" "rds" {
  length           = 20
  special          = true
  override_special = "!#$%^&*()-_=+[]{}<>?"
}

module "rds" {
  source = "./modules/rds"

  identifier     = var.db_identifier
  use_aurora     = var.db_use_aurora
  engine         = var.db_engine
  engine_version = var.db_engine_version
  family         = var.db_family
  instance_class = var.db_instance_class

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids
  # Only the EKS nodes' security group may reach the database - no CIDR-based
  # ingress, no public accessibility.
  allowed_security_group_ids = [module.eks.cluster_security_group_id]

  db_name  = var.db_name
  username = var.db_username
  password = random_password.rds.result
  port     = var.db_port

  allocated_storage       = var.db_allocated_storage
  multi_az                = var.db_multi_az
  backup_retention_period = var.db_backup_retention_period
  deletion_protection     = var.db_deletion_protection
  skip_final_snapshot     = var.db_skip_final_snapshot

  tags = {
    Project = var.project_name
  }
}

########################################
# CI: Jenkins
########################################

resource "random_password" "jenkins_admin" {
  # No special characters: this value is interpolated unescaped into a YAML
  # Helm values templatefile (modules/jenkins/values.yaml) - keeping it
  # alphanumeric avoids YAML-quoting edge cases entirely.
  length  = 20
  special = false
}

module "jenkins" {
  source = "./modules/jenkins"

  cluster_name           = module.eks.cluster_name
  cluster_endpoint       = module.eks.cluster_endpoint
  cluster_ca_certificate = module.eks.cluster_certificate_authority_data
  aws_region             = var.aws_region

  namespace        = var.jenkins_namespace
  chart_version    = var.jenkins_chart_version
  persistence_size = var.jenkins_persistence_size

  service_account_name = var.jenkins_service_account_name
  oidc_provider_arn    = module.eks.oidc_provider_arn
  oidc_provider_url    = module.eks.oidc_provider_url
  ecr_repository_arn   = module.ecr.repository_arn
  ecr_repository_url   = module.ecr.repository_url

  admin_password = random_password.jenkins_admin.result
}

########################################
# CD: Argo CD
########################################

resource "random_password" "argocd_admin" {
  length  = 20
  special = false
}

# bcrypt() re-salts on every evaluation, so calling it directly in the module
# call below would make the argo_cd Helm release's rendered values (and thus
# the release itself) show as changed on every single `terraform plan`, even
# with nothing actually different. Freezing it in a terraform_data resource
# computes the hash once and keeps it stable across applies.
resource "terraform_data" "argocd_admin_password_bcrypt" {
  input = bcrypt(random_password.argocd_admin.result)

  lifecycle {
    ignore_changes = [input]
  }
}

module "argo_cd" {
  source = "./modules/argo_cd"

  cluster_name           = module.eks.cluster_name
  cluster_endpoint       = module.eks.cluster_endpoint
  cluster_ca_certificate = module.eks.cluster_certificate_authority_data
  aws_region             = var.aws_region

  namespace     = var.argocd_namespace
  chart_version = var.argocd_chart_version

  admin_password_bcrypt = terraform_data.argocd_admin_password_bcrypt.output

  git_repo_url        = var.git_repo_url
  git_target_revision = var.git_target_revision
  git_chart_path      = var.git_chart_path
  app_name            = var.django_app_name
  app_namespace       = var.django_app_namespace
}

########################################
# Monitoring: Prometheus + Grafana
########################################

resource "random_password" "grafana_admin" {
  length  = 20
  special = false
}

module "monitoring" {
  source = "./modules/monitoring"

  cluster_name           = module.eks.cluster_name
  cluster_endpoint       = module.eks.cluster_endpoint
  cluster_ca_certificate = module.eks.cluster_certificate_authority_data
  aws_region             = var.aws_region

  namespace     = var.monitoring_namespace
  chart_version = var.monitoring_chart_version

  grafana_service_name   = var.monitoring_grafana_service_name
  grafana_admin_password = random_password.grafana_admin.result
}

########################################
# Django app credentials (consumed by charts/django-app via envFrom.secretRef)
########################################

# Terraform (not the GitOps chart) owns this namespace + secret because it is
# the only layer that actually knows the RDS endpoint/credentials - keeps
# POSTGRES_PASSWORD/DJANGO_SECRET_KEY out of the Git-tracked Helm values.
resource "kubernetes_namespace" "django_app" {
  metadata {
    name = var.django_app_namespace
  }
}

resource "random_password" "django_secret_key" {
  length  = 50
  special = true
}

resource "kubernetes_secret" "django_app" {
  metadata {
    # Must match charts/django-app's values.yaml `externalSecretName` default.
    name      = "${var.django_app_name}-secrets"
    namespace = kubernetes_namespace.django_app.metadata[0].name
  }

  data = {
    # aws_db_instance.endpoint is "address:port" - split off the host only,
    # since Django's DATABASES["default"]["HOST"] expects a bare hostname.
    POSTGRES_HOST     = split(":", module.rds.endpoint)[0]
    POSTGRES_PORT     = tostring(module.rds.port)
    POSTGRES_DB       = var.db_name
    POSTGRES_USER     = var.db_username
    POSTGRES_PASSWORD = random_password.rds.result
    DJANGO_SECRET_KEY = random_password.django_secret_key.result
  }
}
