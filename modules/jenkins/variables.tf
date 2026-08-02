variable "cluster_name" {
  description = "Name of the EKS cluster Jenkins is deployed into"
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
  description = "Kubernetes namespace to install Jenkins into"
  type        = string
  default     = "jenkins"
}

variable "release_name" {
  description = "Helm release name for Jenkins"
  type        = string
  default     = "jenkins"
}

variable "chart_version" {
  description = "Version of the jenkins/jenkins Helm chart"
  type        = string
  default     = "5.9.45"
}

variable "chart_repository" {
  description = "Helm chart repository for Jenkins"
  type        = string
  default     = "https://charts.jenkins.io"
}

variable "oidc_provider_arn" {
  description = "ARN of the EKS cluster's IAM OIDC provider (for IRSA)"
  type        = string
}

variable "oidc_provider_url" {
  description = "URL of the EKS cluster's IAM OIDC provider (without https://, for IRSA trust policy), e.g. oidc.eks.us-west-2.amazonaws.com/id/XXXX"
  type        = string
}

variable "ecr_repository_arn" {
  description = "ARN of the ECR repository the Jenkins Kaniko agent is allowed to push images to"
  type        = string
}

variable "ecr_repository_url" {
  description = "URL of the ECR repository (e.g. 123456789012.dkr.ecr.us-west-2.amazonaws.com/django-app), shown in the Jenkins agent pod template help text"
  type        = string
}

variable "service_account_name" {
  description = "Name of the Kubernetes ServiceAccount used by Jenkins agent pods (annotated for IRSA so Kaniko can push to ECR without static credentials)"
  type        = string
  default     = "jenkins-agent"
}

variable "admin_password" {
  description = "Initial Jenkins admin password (set via Helm values; change after first login). Supplied by the root module (random_password) - no default here to avoid a weak checked-in fallback."
  type        = string
  sensitive   = true
}

variable "persistence_size" {
  description = "Size of the persistent volume for the Jenkins controller (JENKINS_HOME)"
  type        = string
  default     = "8Gi"
}
