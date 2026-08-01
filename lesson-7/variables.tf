variable "bucket_name" {
  description = "Name of the S3 bucket used to store Terraform state for lesson-7"
  type        = string
  default     = "yulia-lesson7-tfstate-678780124631"
}

variable "dynamodb_table_name" {
  description = "Name of the DynamoDB table used for Terraform state locking for lesson-7"
  type        = string
  default     = "terraform-locks-lesson7"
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
  default     = "lesson-7-eks"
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
