variable "aws_region" {
  type    = string
  default = "eu-west-3"
}

variable "github_repository" {
  type    = string
  default = "NorthstarEngineering/RAS-Backend"
}

variable "github_environment" {
  type    = string
  default = "development-publish"
}

variable "state_bucket_name" {
  type    = string
  default = "ras-backend-tfstate-109573999710-eu-west-3"
}
