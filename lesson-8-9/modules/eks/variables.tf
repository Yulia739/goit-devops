variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes version for the EKS cluster"
  type        = string
  default     = "1.29"
}

variable "cluster_subnet_ids" {
  description = "Subnet IDs for the EKS control plane ENIs (public + private)"
  type        = list(string)
}

variable "node_subnet_ids" {
  description = "Subnet IDs for the worker nodes (private subnets)"
  type        = list(string)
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

variable "aws_region" {
  description = "AWS region of the cluster (used by the aws eks get-token exec plugin for the kubernetes provider)"
  type        = string
}
