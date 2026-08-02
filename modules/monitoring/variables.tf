variable "cluster_name" {
  description = "Name of the EKS cluster the monitoring stack is deployed into"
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
  description = "Kubernetes namespace to install the monitoring stack into"
  type        = string
  default     = "monitoring"
}

variable "release_name" {
  description = "Helm release name for kube-prometheus-stack"
  type        = string
  default     = "kube-prometheus-stack"
}

variable "chart_version" {
  description = "Version of the prometheus-community/kube-prometheus-stack Helm chart"
  type        = string
  default     = "88.0.1"
}

variable "chart_repository" {
  description = "Helm chart repository for kube-prometheus-stack"
  type        = string
  default     = "https://prometheus-community.github.io/helm-charts"
}

variable "grafana_admin_password" {
  description = "Grafana admin password. Supplied by the root module (random_password) - no default here to avoid a weak checked-in fallback."
  type        = string
  sensitive   = true
}

variable "grafana_service_name" {
  description = "Kubernetes Service name Grafana is exposed under (kubectl port-forward svc/<this> -n <namespace>)"
  type        = string
  default     = "grafana"
}
