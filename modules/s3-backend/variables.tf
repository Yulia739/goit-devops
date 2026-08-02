variable "bucket_name" {
  description = "Name of the S3 bucket used to store Terraform state"
  type        = string
}

variable "table_name" {
  description = "Name of the DynamoDB table used for Terraform state locking"
  type        = string
}

variable "noncurrent_version_expiration_days" {
  description = "Days after which noncurrent (overwritten) object versions are permanently expired from the state bucket"
  type        = number
  default     = 90
}
