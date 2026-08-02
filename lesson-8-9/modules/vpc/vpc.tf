# Це домашнє завдання вимагає розгорнути EKS у тій самій мережі (VPC),
# яку було створено в lesson-5 — тому цей модуль НЕ створює нову VPC,
# а лише "підключається" до вже існуючої через data source за тегом Name.

data "aws_vpc" "existing" {
  filter {
    name   = "tag:Name"
    values = [var.vpc_name]
  }
}

data "aws_subnets" "public" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.existing.id]
  }

  filter {
    name   = "tag:Name"
    values = ["${var.vpc_name}-public-*"]
  }
}

data "aws_subnets" "private" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.existing.id]
  }

  filter {
    name   = "tag:Name"
    values = ["${var.vpc_name}-private-*"]
  }
}
