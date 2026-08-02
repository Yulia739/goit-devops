# IAM OIDC-провайдер для кластера потрібен для IRSA (IAM Roles for Service
# Accounts) — саме через нього AWS EBS CSI Driver (aws_ebs_csi_driver.tf)
# та Jenkins-агенти (modules/jenkins) отримують тимчасові AWS-креденшели
# без статичних access key/secret key.

data "tls_certificate" "eks" {
  url = aws_eks_cluster.this.identity[0].oidc[0].issuer
}

resource "aws_iam_openid_connect_provider" "eks" {
  url             = aws_eks_cluster.this.identity[0].oidc[0].issuer
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.eks.certificates[0].sha1_fingerprint]
}
