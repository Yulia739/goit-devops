output "vpc_id" {
  description = "ID of the existing VPC"
  value       = data.aws_vpc.existing.id
}

output "public_subnet_ids" {
  description = "IDs of the existing public subnets"
  value       = data.aws_subnets.public.ids
}

output "private_subnet_ids" {
  description = "IDs of the existing private subnets"
  value       = data.aws_subnets.private.ids
}
