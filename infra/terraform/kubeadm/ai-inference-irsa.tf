data "aws_iam_policy_document" "ai_inference_assume_role" {
  count = var.enable_ai_inference_irsa ? 1 : 0

  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [var.ebs_csi_oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${trimprefix(trimsuffix(var.ebs_csi_oidc_issuer_url, "/"), "https://")}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${trimprefix(trimsuffix(var.ebs_csi_oidc_issuer_url, "/"), "https://")}:sub"
      values   = ["system:serviceaccount:ras:ai-inference"]
    }
  }
}

resource "aws_iam_role" "ai_inference" {
  count              = var.enable_ai_inference_irsa ? 1 : 0
  name               = "${var.name_prefix}-ai-inference"
  assume_role_policy = data.aws_iam_policy_document.ai_inference_assume_role[0].json
  tags               = { Name = "${var.name_prefix}-ai-inference", Component = "ai-inference" }
}

resource "aws_iam_role_policy" "ai_inference_model_read" {
  count = var.enable_ai_inference_irsa ? 1 : 0
  name  = "${var.name_prefix}-ai-model-read"
  role  = aws_iam_role.ai_inference[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:GetObject"]
      Resource = "arn:aws:s3:::${var.ai_inference_s3_bucket}/${var.ai_inference_model_prefix}*"
    }]
  })
}

resource "aws_iam_role_policy" "github_publish_ai_inference" {
  count = var.enable_ecr ? 1 : 0
  name  = "${var.name_prefix}-ai-inference-ecr-publish"
  role  = aws_iam_role.github_publish[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["ecr:BatchCheckLayerAvailability", "ecr:CompleteLayerUpload", "ecr:InitiateLayerUpload", "ecr:PutImage", "ecr:UploadLayerPart"]
      Resource = aws_ecr_repository.service["ras-ai-inference"].arn
    }]
  })
}

output "ai_inference_irsa_role_arn" {
  value       = var.enable_ai_inference_irsa ? aws_iam_role.ai_inference[0].arn : "DISABLED — configure kubeadm OIDC/IRSA before enabling AI inference"
  description = "Dedicated least-privilege S3 model-read role for the ras/ai-inference Kubernetes ServiceAccount."
}
