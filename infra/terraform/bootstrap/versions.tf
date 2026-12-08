terraform {
  required_version = ">= 1.10.0"
  backend "s3" {
    key          = "ras-backend/bootstrap/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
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
      Project           = "RAS-backend"
      DeploymentSession = "ras-dev"
      Owner             = "RAS-project-owner"
      ManagedBy         = "Terraform-bootstrap"
    }
  }
}
