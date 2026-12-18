# Провайдер kubernetes конфігурується тут (а не успадковується з root),
# бо посилається на атрибути кластера, створеного в ЦЬОМУ Ж модулі
# (aws_eks_cluster.this) — потрібен лише для явного StorageClass
# (aws_ebs_csi_driver.tf), який більше не покладається на дефолтний
# StorageClass, що EKS може не створювати автоматично.

terraform {
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.31"
    }
  }
}

provider "kubernetes" {
  host                   = aws_eks_cluster.this.endpoint
  cluster_ca_certificate = base64decode(aws_eks_cluster.this.certificate_authority[0].data)

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", var.cluster_name, "--region", var.aws_region]
  }
}
