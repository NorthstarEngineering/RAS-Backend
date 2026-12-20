variable "aws_region" {
  description = "AWS region for SageMaker AI and ECR."
  type        = string
  default     = "eu-west-3"
}

variable "project_name" {
  description = "Project prefix for resource naming and tagging."
  type        = string
  default     = "ras-ai"
}

variable "ecr_repository_name" {
  description = "ECR repository name for the SageMaker inference container."
  type        = string
  default     = "ras-ai-inference"
}

variable "image_tag" {
  description = "Immutable container image tag (e.g., Git commit SHA)."
  type        = string
  default     = "bootstrap"
}

variable "model_s3_bucket" {
  description = "S3 bucket containing trained RAS AI model artifacts."
  type        = string
  default     = "pochinki-restaurant-109573999710-eu-west-3"
}

variable "model_s3_prefix" {
  description = "S3 key prefix for trained RAS AI model artifacts."
  type        = string
  default     = "ras-ai/outputs/models/"
}

variable "serverless_memory_size_mb" {
  description = "Memory size in MB for SageMaker Serverless Inference (1024, 2048, 3072, 4096, 5120, or 6144)."
  type        = number
  default     = 2048
}

variable "serverless_max_concurrency" {
  description = "Maximum concurrent invocations for SageMaker Serverless Inference."
  type        = number
  default     = 2
}

variable "deploy_endpoint" {
  description = "Set to true only after cost/Free Tier approval to deploy the SageMaker model, endpoint config, and endpoint."
  type        = bool
  default     = false
}
