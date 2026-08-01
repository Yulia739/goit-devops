terraform {
  backend "s3" {
    bucket         = "yulia-lesson5-tfstate-678780124631"
    key            = "lesson-5/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}
