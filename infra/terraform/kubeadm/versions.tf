terraform {
  required_version = ">= 1.10.0"

  # Dedicated remote state; workflows supply the unique kubeadm key at init.
  # This can never reuse the legacy infra/terraform/dev state key.
  backend "s3" {}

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
      ManagedBy         = "Terraform"
    }
  }
}
