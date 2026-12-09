terraform {
  required_version = ">= 1.10.0"

  # Deliberately no backend block. This isolated draft must never reuse the
  # legacy S3 state configured under infra/terraform/dev.
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.80.0, < 7.0.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project           = "RAS-Kubeadm-Temporary"
      DeploymentSession = var.deployment_session_id
      Owner             = var.deployment_owner
      Environment       = "temporary"
      CostGate          = "FREE-TIER-REVIEW-REQUIRED"
      ManagedBy         = "Terraform"
    }
  }
}
