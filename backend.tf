# Terraform backend blocks cannot reference variables, so these values are
# literal copies of variables.tf's state_bucket_name / state_lock_table_name
# defaults. See README.md "Bootstrap" section for the first-apply sequence
# (the bucket/table referenced here must exist before this block is active).
terraform {
  backend "s3" {
    bucket         = "yulia-final-project-tfstate-678780124631"
    key            = "final-project/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "final-project-terraform-locks"
    encrypt        = true
  }
}
