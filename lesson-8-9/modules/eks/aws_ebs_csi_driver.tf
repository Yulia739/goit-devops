# AWS EBS CSI Driver потрібен, щоб PersistentVolumeClaim'и (наприклад, для
# Jenkins та Argo CD, які вимагають persistent storage) могли динамічно
# отримувати EBS-томи в EKS. Встановлюється як EKS addon з окремою IAM-роллю
# через IRSA (без цього деякі версії EKS не мають дефолтного storage-класу
# з робочим provisioner'ом).

data "aws_iam_policy_document" "ebs_csi_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.eks.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${replace(aws_iam_openid_connect_provider.eks.url, "https://", "")}:sub"
      values   = ["system:serviceaccount:kube-system:ebs-csi-controller-sa"]
    }

    condition {
      test     = "StringEquals"
      variable = "${replace(aws_iam_openid_connect_provider.eks.url, "https://", "")}:aud"
      values   = ["sts.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ebs_csi_driver" {
  name               = "${var.cluster_name}-ebs-csi-driver"
  assume_role_policy = data.aws_iam_policy_document.ebs_csi_assume_role.json
}

resource "aws_iam_role_policy_attachment" "ebs_csi_driver" {
  role       = aws_iam_role.ebs_csi_driver.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
}

resource "aws_eks_addon" "ebs_csi_driver" {
  cluster_name             = aws_eks_cluster.this.name
  addon_name               = "aws-ebs-csi-driver"
  service_account_role_arn = aws_iam_role.ebs_csi_driver.arn

  depends_on = [aws_eks_node_group.this]
}

# Модуль eks навмисно не конфігурує kubernetes-провайдер (це вимагало б
# провайдера, залежного від ресурсу, створеного в цьому ж модулі). Тому
# StorageClass "gp3" як default не створюється тут — helm-релізи Jenkins/
# Argo CD (modules/jenkins, modules/argo_cd) використовують дефолтний
# in-tree "gp2" StorageClass, який EKS створює автоматично. За потреби
# gp3-StorageClass можна створити окремо через kubectl apply.
