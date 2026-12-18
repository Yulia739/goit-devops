terraform {
  backend "s3" {
    bucket         = "yulia-lesson8-9-tfstate-678780124631"
    key            = "lesson-8-9/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-locks-lesson8-9"
    encrypt        = true
  }
}
