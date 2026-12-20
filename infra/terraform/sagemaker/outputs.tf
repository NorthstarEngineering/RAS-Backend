output "ecr_repository_url" {
  description = "ECR repository URL for the SageMaker inference container."
  value       = aws_ecr_repository.ai_inference.repository_url
}

output "sagemaker_execution_role_arn" {
  description = "IAM execution role ARN for SageMaker AI."
  value       = aws_iam_role.sagemaker_execution.arn
}

output "sagemaker_endpoint_name" {
  description = "SageMaker endpoint name when deployed."
  value       = var.deploy_endpoint ? aws_sagemaker_endpoint.ras_ai[0].name : null
}

output "sagemaker_endpoint_arn" {
  description = "SageMaker endpoint ARN when deployed."
  value       = var.deploy_endpoint ? aws_sagemaker_endpoint.ras_ai[0].arn : null
}
