terraform {
  backend "s3" {
    bucket         = "yulia-lesson7-tfstate-678780124631"
    key            = "lesson-7/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-locks-lesson7"
    encrypt        = true
  }
}
