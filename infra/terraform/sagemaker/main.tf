locals {
  common_tags = {
    Project   = "RAS"
    Component = "ai-inference"
    ManagedBy = "terraform"
  }
}

resource "aws_ecr_repository" "ai_inference" {
  name                 = var.ecr_repository_name
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = local.common_tags
}

resource "aws_ecr_repository_policy" "ai_inference" {
  repository = aws_ecr_repository.ai_inference.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowGitHubTerraformRolePushPull"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::109573999710:role/ras-backend-dev-github-terraform"
        }
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:BatchGetImage",
          "ecr:CompleteLayerUpload",
          "ecr:GetDownloadUrlForLayer",
          "ecr:InitiateLayerUpload",
          "ecr:PutImage",
          "ecr:UploadLayerPart"
        ]
      }
    ]
  })
}

data "aws_iam_policy_document" "sagemaker_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["sagemaker.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "sagemaker_execution" {
  name               = "${var.project_name}-sagemaker-execution-role"
  assume_role_policy = data.aws_iam_policy_document.sagemaker_assume_role.json
  tags               = local.common_tags
}

data "aws_iam_policy_document" "sagemaker_execution" {
  statement {
    sid    = "ReadModelArtifacts"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:ListBucket",
    ]
    resources = [
      "arn:aws:s3:::${var.model_s3_bucket}",
      "arn:aws:s3:::${var.model_s3_bucket}/${var.model_s3_prefix}*",
    ]
  }

  statement {
    sid    = "PullInferenceImage"
    effect = "Allow"
    actions = [
      "ecr:GetDownloadUrlForLayer",
      "ecr:BatchGetImage",
      "ecr:BatchCheckLayerAvailability",
    ]
    resources = [aws_ecr_repository.ai_inference.arn]
  }

  statement {
    sid       = "EcrAuthToken"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid    = "CloudWatchLogs"
    effect = "Allow"
    actions = [
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutLogEvents",
      "logs:DescribeLogStreams",
    ]
    resources = [
      "arn:aws:logs:${var.aws_region}:*:log-group:/aws/sagemaker/Endpoints/${var.project_name}-inference*",
    ]
  }
}

resource "aws_iam_role_policy" "sagemaker_execution" {
  name   = "${var.project_name}-sagemaker-execution-policy"
  role   = aws_iam_role.sagemaker_execution.id
  policy = data.aws_iam_policy_document.sagemaker_execution.json
}

resource "aws_sagemaker_model" "ras_ai" {
  count              = var.deploy_endpoint ? 1 : 0
  name               = "${var.project_name}-inference-${substr(var.image_tag, 0, 12)}"
  execution_role_arn = aws_iam_role.sagemaker_execution.arn

  primary_container {
    image = "${aws_ecr_repository.ai_inference.repository_url}:${var.image_tag}"
    environment = {
      AWS_REGION          = var.aws_region
      RAS_AI_S3_BUCKET    = var.model_s3_bucket
      RAS_AI_MODEL_PREFIX = var.model_s3_prefix
    }
  }

  tags = local.common_tags
}

resource "aws_sagemaker_endpoint_configuration" "ras_ai" {
  count = var.deploy_endpoint ? 1 : 0
  name  = "${var.project_name}-inference-cfg-${substr(var.image_tag, 0, 12)}"

  production_variants {
    variant_name = "AllTraffic"
    model_name   = aws_sagemaker_model.ras_ai[0].name

    serverless_config {
      memory_size_in_mb = var.serverless_memory_size_mb
      max_concurrency   = var.serverless_max_concurrency
    }
  }

  tags = local.common_tags
}

resource "aws_sagemaker_endpoint" "ras_ai" {
  count                = var.deploy_endpoint ? 1 : 0
  name                 = "${var.project_name}-inference"
  endpoint_config_name = aws_sagemaker_endpoint_configuration.ras_ai[0].name

  tags = local.common_tags
}
