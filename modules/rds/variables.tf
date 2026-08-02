variable "use_aurora" {
  description = "Якщо true - створюється Aurora Cluster (writer), якщо false - звичайна RDS instance"
  type        = bool
  default     = false
}

variable "identifier" {
  description = "Базовий ідентифікатор (назва) для всіх ресурсів RDS/Aurora"
  type        = string
}

variable "engine" {
  description = "Engine бази даних. Для RDS: mysql, postgres, mariadb і т.д. Для Aurora: aurora-mysql, aurora-postgresql"
  type        = string
  default     = "postgres"
}

variable "engine_version" {
  description = "Версія engine бази даних"
  type        = string
  default     = "15.4"
}

variable "family" {
  description = "Родина parameter group, що відповідає engine + engine_version (наприклад postgres15 або aurora-postgresql15)"
  type        = string
  default     = "postgres15"
}

variable "instance_class" {
  description = "Клас інстансу БД (наприклад db.t3.medium)"
  type        = string
  default     = "db.t3.medium"
}

variable "multi_az" {
  description = "Чи розгортати звичайну RDS instance у режимі Multi-AZ (ігнорується для Aurora)"
  type        = bool
  default     = false
}

variable "aurora_instance_count" {
  description = "Кількість інстансів у Aurora кластері (writer + readers). Використовується лише якщо use_aurora = true"
  type        = number
  default     = 1
}

variable "vpc_id" {
  description = "ID VPC, у якій створюються security group та subnet group"
  type        = string
}

variable "subnet_ids" {
  description = "Список ID підмереж для DB Subnet Group"
  type        = list(string)
}

variable "allowed_cidr_blocks" {
  description = "Список CIDR блоків, яким дозволено підключення до БД"
  type        = list(string)
  default     = []
}

variable "allowed_security_group_ids" {
  description = "Список ID security groups, яким дозволено підключення до БД"
  type        = list(string)
  default     = []
}

variable "port" {
  description = "Порт бази даних"
  type        = number
  default     = 5432
}

variable "db_name" {
  description = "Назва бази даних, що створюється при ініціалізації"
  type        = string
}

variable "username" {
  description = "Ім'я master-користувача бази даних"
  type        = string
  sensitive   = true
}

variable "password" {
  description = "Пароль master-користувача бази даних"
  type        = string
  sensitive   = true
}

variable "allocated_storage" {
  description = "Розмір диска у GiB (тільки для звичайної RDS instance, ігнорується для Aurora)"
  type        = number
  default     = 20
}

variable "storage_type" {
  description = "Тип диска (тільки для звичайної RDS instance, ігнорується для Aurora)"
  type        = string
  default     = "gp3"
}

variable "backup_retention_period" {
  description = "Кількість днів зберігання бекапів"
  type        = number
  default     = 7
}

variable "publicly_accessible" {
  description = "Чи повинна БД бути доступна з публічного інтернету"
  type        = bool
  default     = false
}

variable "skip_final_snapshot" {
  description = "Чи пропускати створення фінального снапшоту при видаленні БД"
  type        = bool
  default     = true
}

variable "storage_encrypted" {
  description = "Чи шифрувати сховище БД"
  type        = bool
  default     = true
}

variable "deletion_protection" {
  description = "Чи вмикати захист від видалення БД"
  type        = bool
  default     = false
}

variable "max_connections" {
  description = "Значення параметра max_connections для parameter group"
  type        = string
  default     = "100"
}

variable "log_statement" {
  description = "Значення параметра log_statement для parameter group (наприклад none, ddl, mod, all)"
  type        = string
  default     = "none"
}

variable "work_mem" {
  description = "Значення параметра work_mem для parameter group (у КБ)"
  type        = string
  default     = "4096"
}

variable "tags" {
  description = "Мапа тегів, що застосовуються до всіх ресурсів модуля"
  type        = map(string)
  default     = {}
}
