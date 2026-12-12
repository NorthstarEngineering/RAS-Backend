variable "aws_region" {
  description = "AWS region for the isolated RAS kubeadm environment."
  type        = string
  default     = "eu-west-3"
}
variable "deployment_session_id" {
  description = "Unique deployment ID used for resource ownership and scoped cleanup."
  type        = string
  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9._-]{7,127}$", var.deployment_session_id))
    error_message = "deployment_session_id must be 8-128 safe characters."
  }
}
variable "deployment_owner" {
  description = "Human or team accountable for this temporary deployment."
  type        = string
  validation {
    condition     = length(trimspace(var.deployment_owner)) >= 2 && length(var.deployment_owner) <= 64
    error_message = "deployment_owner must be 2-64 characters."
  }
}
variable "enable_cluster_compute" {
  description = "EC2 compute for the RAS kubeadm cluster."
  type        = bool
  default     = true
  validation {
    condition     = !var.enable_cluster_compute || (var.enable_nat_gateway && var.enable_ecr)
    error_message = "Cluster compute requires NAT egress and ECR repositories."
  }
}
variable "enable_nat_gateway" {
  description = "NAT Gateway and public IPv4 for private node package, ECR, and SSM egress."
  type        = bool
  default     = true
}
variable "enable_application_alb" {
  description = "Optional public HTTPS ALB. Disabled until a real domain and matching ACM certificate are supplied."
  type        = bool
  default     = false
  validation {
    condition     = !var.enable_application_alb || (var.enable_cluster_compute && length(var.application_cidr_allowlist) > 0)
    error_message = "Application ALB requires cluster compute and a non-empty HTTPS client CIDR allowlist."
  }
}
variable "enable_ecr" {
  description = "ECR repositories for immutable RAS service images."
  type        = bool
  default     = true
}
variable "enable_ebs_csi_irsa" {
  description = "Optional EBS CSI controller IRSA role; requires a separately configured kubeadm OIDC issuer and provider."
  type        = bool
  default     = false
  validation {
    condition     = !var.enable_ebs_csi_irsa || (length(var.ebs_csi_oidc_provider_arn) > 0 && startswith(var.ebs_csi_oidc_issuer_url, "https://"))
    error_message = "EBS CSI IRSA requires the IAM OIDC provider ARN and public HTTPS issuer URL."
  }
}
variable "ebs_csi_oidc_provider_arn" {
  description = "Existing IAM OIDC provider ARN for the kubeadm service-account issuer, never the GitHub Actions provider."
  type        = string
  default     = ""
}
variable "ebs_csi_oidc_issuer_url" {
  description = "Public HTTPS kubeadm service-account issuer URL matching the existing provider."
  type        = string
  default     = ""
}
variable "enable_bastion_operator_policy" {
  description = "Optional unattached client policy for SSM sessions to this Bastion; disabled pending separate IAM review."
  type        = bool
  default     = false
  validation {
    condition     = !var.enable_bastion_operator_policy || var.enable_cluster_compute
    error_message = "The Bastion operator policy requires the Bastion instance."
  }
}
variable "name_prefix" {
  description = "Unique prefix for this isolated kubeadm environment."
  type        = string
  default     = "ras-kubeadm-draft"
}
variable "vpc_cidr" {
  type    = string
  default = "10.60.0.0/16"
}
variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.60.0.0/24", "10.60.1.0/24"]
}
variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.60.10.0/24", "10.60.11.0/24"]
}
variable "availability_zones" {
  description = "Two availability zones used by the public subnets."
  type        = list(string)
  default     = ["eu-west-3a", "eu-west-3b"]
}
variable "ami_id" {
  description = "Optional pinned Ubuntu 24.04 amd64 AMI ID. Empty resolves Canonical official regional SSM parameter."
  type        = string
  default     = ""
}
variable "key_pair_name" {
  description = "Existing EC2 key-pair name. Matching private PEM remains on the laptop and is used through an SSM tunnel."
  type        = string
  default     = "depi-task"
}
variable "instance_types" {
  description = "EC2 instance types for Bastion, control plane, and workers."
  type = object({
    bastion       = string
    control_plane = string
    worker        = string
  })
  default = {
    bastion       = "t3.small"
    control_plane = "t3.large"
    worker        = "t3.large"
  }
}
variable "worker_count" {
  type        = number
  description = "Number of kubeadm worker nodes."
  default     = 2
  validation {
    condition     = var.worker_count >= 2 && var.worker_count <= 4
    error_message = "Use between two and four workers."
  }
}
variable "root_volume_gib" {
  description = "Encrypted gp3 root volume size per EC2 instance."
  type        = number
  default     = 30
}
variable "application_cidr_allowlist" {
  description = "Approved client CIDRs for the optional public HTTPS application endpoint."
  type        = list(string)
  default     = []
}
variable "tls_certificate_arn" {
  description = "Existing ACM certificate ARN matching the public hostname; required only when ALB is enabled."
  type        = string
  default     = ""
  validation {
    condition     = !var.enable_application_alb || length(var.tls_certificate_arn) > 0
    error_message = "An ACM certificate ARN is required when the application ALB is enabled."
  }
}
variable "github_oidc_provider_arn" {
  description = "Existing GitHub OIDC provider ARN; this root will not create a shared provider."
  type        = string
}
variable "github_repository" {
  description = "GitHub repository in owner/name form."
  type        = string
}
variable "kubernetes_version" {
  description = "Kubernetes minor version aligned with the Ansible playbook."
  type        = string
  default     = "v1.37"
}
