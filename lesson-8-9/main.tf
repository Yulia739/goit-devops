terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# S3 + DynamoDB для стейту lesson-8-9 (окремий бекенд, як і в lesson-5/lesson-7)
module "s3_backend" {
  source      = "./modules/s3-backend"
  bucket_name = var.bucket_name
  table_name  = var.dynamodb_table_name
}

# Та сама VPC, що й у lesson-5/lesson-7 (data source lookup, нічого не створює)
module "vpc" {
  source   = "./modules/vpc"
  vpc_name = var.vpc_name
}

# ECR-репозиторій для Docker-образу Django, який Jenkins збирає й пушить
module "ecr" {
  source       = "./modules/ecr"
  ecr_name     = var.ecr_name
  scan_on_push = true
}

# EKS-кластер + OIDC provider (IRSA) + EBS CSI driver addon
module "eks" {
  source              = "./modules/eks"
  cluster_name        = var.cluster_name
  kubernetes_version  = var.kubernetes_version
  cluster_subnet_ids  = concat(module.vpc.public_subnet_ids, module.vpc.private_subnet_ids)
  node_subnet_ids     = module.vpc.private_subnet_ids
  node_instance_types = var.node_instance_types
  node_desired_size   = var.node_desired_size
  node_min_size       = var.node_min_size
  node_max_size       = var.node_max_size
  aws_region          = var.aws_region
}

# Jenkins (Helm-реліз через Terraform) з Kubernetes-агентом (Kaniko + Git),
# якому через IRSA дозволено пушити образи в ECR без статичних AWS-ключів.
module "jenkins" {
  source = "./modules/jenkins"

  cluster_name           = module.eks.cluster_name
  cluster_endpoint       = module.eks.cluster_endpoint
  cluster_ca_certificate = module.eks.cluster_certificate_authority_data
  aws_region             = var.aws_region
  oidc_provider_arn      = module.eks.oidc_provider_arn
  oidc_provider_url      = module.eks.oidc_provider_url
  ecr_repository_arn     = module.ecr.repository_arn
  ecr_repository_url     = module.ecr.repository_url
  admin_password         = var.jenkins_admin_password
}

# Argo CD (Helm-реліз через Terraform) + Application, що стежить за
# charts/django-app у Git-репозиторії й автоматично синхронізує кластер.
module "argo_cd" {
  source = "./modules/argo_cd"

  cluster_name           = module.eks.cluster_name
  cluster_endpoint       = module.eks.cluster_endpoint
  cluster_ca_certificate = module.eks.cluster_certificate_authority_data
  aws_region             = var.aws_region

  git_repo_url        = var.git_repo_url
  git_target_revision = var.git_target_revision
  git_chart_path      = var.git_chart_path
  app_name            = var.ecr_name
  app_namespace       = var.django_app_namespace
}
