########################################
# State backend
########################################

output "s3_bucket_name" {
  description = "Name of the S3 bucket used for Terraform state"
  value       = module.s3_backend.s3_bucket_name
}

output "dynamodb_table_name" {
  description = "Name of the DynamoDB table used for Terraform state locking"
  value       = module.s3_backend.dynamodb_table_name
}

########################################
# Networking
########################################

output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = module.vpc.private_subnet_ids
}

########################################
# Container registry
########################################

output "ecr_repository_url" {
  description = "URL of the ECR repository (put this into charts/django-app/values.yaml image.repository)"
  value       = module.ecr.repository_url
}

########################################
# EKS
########################################

output "eks_cluster_name" {
  description = "Name of the EKS cluster"
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "API server endpoint of the EKS cluster"
  value       = module.eks.cluster_endpoint
}

output "configure_kubectl" {
  description = "Command to configure kubectl for this cluster"
  value       = "aws eks update-kubeconfig --name ${module.eks.cluster_name} --region ${var.aws_region}"
}

########################################
# Database
########################################

output "rds_endpoint" {
  description = "RDS endpoint (host:port) - the Django app reads it from the Kubernetes Secret, not from this output"
  value       = module.rds.endpoint
  sensitive   = true
}

########################################
# Jenkins
########################################

output "jenkins_url_command" {
  description = "Command to fetch the external LoadBalancer hostname for the Jenkins UI"
  value       = module.jenkins.get_url_command
}

output "jenkins_admin_user" {
  description = "Jenkins admin username"
  value       = module.jenkins.admin_user
}

output "jenkins_admin_password" {
  description = "Jenkins admin password (also settable via `kubectl port-forward svc/jenkins 8080:8080 -n jenkins` then logging in)"
  value       = random_password.jenkins_admin.result
  sensitive   = true
}

########################################
# Argo CD
########################################

output "argocd_url_command" {
  description = "Command to fetch the external LoadBalancer hostname for the Argo CD UI"
  value       = module.argo_cd.get_url_command
}

output "argocd_admin_password" {
  description = "Argo CD admin password (username: admin)"
  value       = random_password.argocd_admin.result
  sensitive   = true
}

########################################
# Monitoring
########################################

output "grafana_url_command" {
  description = "Command to fetch the external LoadBalancer hostname for the Grafana UI"
  value       = module.monitoring.get_url_command
}

output "grafana_admin_password" {
  description = "Grafana admin password (username: admin)"
  value       = random_password.grafana_admin.result
  sensitive   = true
}
