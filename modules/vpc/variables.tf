variable "vpc_cidr_block" {
  description = "CIDR block for the VPC"
  type        = string
}

variable "public_subnets" {
  description = "List of CIDR blocks for public subnets"
  type        = list(string)
}

variable "private_subnets" {
  description = "List of CIDR blocks for private subnets"
  type        = list(string)
}

variable "availability_zones" {
  description = "List of availability zones to spread subnets across"
  type        = list(string)
}

variable "vpc_name" {
  description = "Name tag for the VPC and its resources"
  type        = string
}

variable "cluster_name" {
  description = "Name of the EKS cluster that will use this VPC - used to tag subnets for AWS LoadBalancer auto-discovery (kubernetes.io/cluster/<name>, kubernetes.io/role/elb, kubernetes.io/role/internal-elb)"
  type        = string
}
