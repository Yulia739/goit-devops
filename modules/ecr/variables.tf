variable "ecr_name" {
  description = "Name of the ECR repository"
  type        = string
}

variable "scan_on_push" {
  description = "Enable automatic image scanning on push"
  type        = bool
  default     = true
}

variable "image_tag_mutability" {
  description = "Whether image tags can be overwritten (MUTABLE or IMMUTABLE)"
  type        = string
  default     = "MUTABLE"
}

variable "untagged_image_expiry_days" {
  description = "Days after which untagged images are expired by the lifecycle policy"
  type        = number
  default     = 14
}

variable "max_tagged_image_count" {
  description = "Maximum number of images (any tag) to retain before the oldest are expired by the lifecycle policy"
  type        = number
  default     = 20
}
