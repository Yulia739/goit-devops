resource "kubernetes_namespace" "jenkins" {
  metadata {
    name = var.namespace
  }
}

# IRSA: дозволяє подам Jenkins-агента (Kaniko) пушити образи в ECR, отримуючи
# тимчасові AWS-креденшели через service account token — без docker
# config secret і без статичних AWS access key/secret key в Jenkins.
data "aws_iam_policy_document" "jenkins_agent_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [var.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${var.oidc_provider_url}:sub"
      values   = ["system:serviceaccount:${var.namespace}:${var.service_account_name}"]
    }

    condition {
      test     = "StringEquals"
      variable = "${var.oidc_provider_url}:aud"
      values   = ["sts.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "jenkins_agent" {
  name               = "${var.cluster_name}-jenkins-agent"
  assume_role_policy = data.aws_iam_policy_document.jenkins_agent_assume_role.json
}

data "aws_iam_policy_document" "jenkins_agent_ecr_push" {
  statement {
    sid       = "EcrAuthToken"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid    = "EcrPush"
    effect = "Allow"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:GetDownloadUrlForLayer",
      "ecr:BatchGetImage",
      "ecr:PutImage",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
    ]
    resources = [var.ecr_repository_arn]
  }
}

resource "aws_iam_role_policy" "jenkins_agent_ecr_push" {
  name   = "${var.cluster_name}-jenkins-agent-ecr-push"
  role   = aws_iam_role.jenkins_agent.id
  policy = data.aws_iam_policy_document.jenkins_agent_ecr_push.json
}

resource "kubernetes_service_account" "jenkins_agent" {
  metadata {
    name      = var.service_account_name
    namespace = var.namespace
    annotations = {
      "eks.amazonaws.com/role-arn" = aws_iam_role.jenkins_agent.arn
    }
  }

  depends_on = [kubernetes_namespace.jenkins]
}

resource "helm_release" "jenkins" {
  name             = var.release_name
  repository       = var.chart_repository
  chart            = "jenkins"
  version          = var.chart_version
  namespace        = var.namespace
  create_namespace = false
  # Jenkins' chart legitimately takes longer than 10m under real conditions
  # (gp3 EBS volume attach for JENKINS_HOME + JCasC plugin resolution from
  # the Update Center on first boot) - 600s timed out in practice.
  timeout = 1200

  values = [
    templatefile("${path.module}/values.yaml", {
      admin_password       = var.admin_password
      persistence_size     = var.persistence_size
      service_account_name = var.service_account_name
      ecr_repository_url   = var.ecr_repository_url
    })
  ]

  depends_on = [
    kubernetes_namespace.jenkins,
    kubernetes_service_account.jenkins_agent,
  ]
}
