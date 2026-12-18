output "endpoint" {
  description = "Endpoint для підключення до БД (writer endpoint для Aurora, endpoint для звичайної RDS)"
  value       = var.use_aurora ? aws_rds_cluster.this[0].endpoint : aws_db_instance.this[0].endpoint
}

output "host" {
  description = "Hostname бази даних без порту (для POSTGRES_HOST у Django / Helm chart)"
  value       = var.use_aurora ? aws_rds_cluster.this[0].endpoint : aws_db_instance.this[0].address
}

output "db_name" {
  description = "Назва бази даних (для POSTGRES_DB)"
  value       = var.db_name
}

output "reader_endpoint" {
  description = "Reader endpoint Aurora кластера (null для звичайної RDS instance)"
  value       = var.use_aurora ? aws_rds_cluster.this[0].reader_endpoint : null
}

output "port" {
  description = "Порт бази даних"
  value       = var.port
}

output "db_subnet_group_name" {
  description = "Назва DB Subnet Group"
  value       = aws_db_subnet_group.this.name
}

output "security_group_id" {
  description = "ID security group бази даних"
  value       = aws_security_group.this.id
}

output "parameter_group_name" {
  description = "Назва parameter group (db або cluster - залежно від use_aurora)"
  value       = var.use_aurora ? aws_rds_cluster_parameter_group.this[0].name : aws_db_parameter_group.this[0].name
}

output "arn" {
  description = "ARN створеної БД (кластера або instance)"
  value       = var.use_aurora ? aws_rds_cluster.this[0].arn : aws_db_instance.this[0].arn
}

output "identifier" {
  description = "Ідентифікатор створеної БД (кластера або instance)"
  value       = var.use_aurora ? aws_rds_cluster.this[0].cluster_identifier : aws_db_instance.this[0].identifier
}
