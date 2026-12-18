output "s3_bucket_name" {
  description = "S3 bucket used for Terraform state"
  value       = module.s3_backend.s3_bucket_name
}

output "dynamodb_table_name" {
  description = "DynamoDB table used for Terraform state locking"
  value       = module.s3_backend.dynamodb_table_name
}

output "vpc_id" {
  description = "ID of the (reused) VPC"
  value       = module.vpc.vpc_id
}

output "ecr_repository_url" {
  description = "URL of the ECR repository"
  value       = module.ecr.repository_url
}

output "eks_cluster_name" {
  description = "Name of the EKS cluster"
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "API endpoint of the EKS cluster"
  value       = module.eks.cluster_endpoint
}

output "configure_kubectl" {
  description = "Command to configure kubectl access to the cluster"
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name}"
}

output "jenkins_url_command" {
  description = "Command to fetch the Jenkins UI LoadBalancer hostname"
  value       = module.jenkins.get_url_command
}

output "jenkins_admin_user" {
  description = "Jenkins admin username"
  value       = module.jenkins.admin_user
}

output "argocd_url_command" {
  description = "Command to fetch the Argo CD UI LoadBalancer hostname"
  value       = module.argo_cd.get_url_command
}

output "argocd_initial_admin_password_command" {
  description = "Command to read the Argo CD initial admin password"
  value       = module.argo_cd.get_initial_admin_password_command
}

output "rds_endpoint" {
  description = "Endpoint БД (host:port для звичайної RDS, writer endpoint для Aurora)"
  value       = module.rds.endpoint
}

output "rds_host" {
  description = "Hostname БД - підставляється в POSTGRES_HOST чарта django-app"
  value       = module.rds.host
}

output "rds_port" {
  description = "Порт БД"
  value       = module.rds.port
}

output "rds_db_name" {
  description = "Назва БД (POSTGRES_DB)"
  value       = module.rds.db_name
}
