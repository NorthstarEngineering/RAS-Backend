variable "free_tier_allowance_verified" {
  description = "Local interlock: set true only after every planned resource is verified within this account's regional and aggregate Free Tier allowances. This variable is not evidence or authorization."
  type        = bool
  default     = false

  validation {
    condition     = var.free_tier_allowance_verified
    error_message = "FREE TIER GATE: verify account, region, remaining and aggregate allowances for every planned resource before planning or applying."
  }
}

variable "aws_region" {
  description = "AWS region to evaluate only after the cost gate is resolved."
  type        = string
  default     = "eu-west-3"
}

variable "deployment_session_id" {
  description = "Unique ID for one temporary RAS deployment; used to identify and safely clean up only resources from this session."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9._-]{7,127}$", var.deployment_session_id))
    error_message = "deployment_session_id must be 8-128 characters, start with a letter or digit, and contain only letters, digits, dots, underscores, or hyphens."
  }
}

variable "deployment_owner" {
  description = "Human or team accountable for the temporary deployment."
  type        = string

  validation {
    condition     = length(trimspace(var.deployment_owner)) >= 2 && length(var.deployment_owner) <= 64
    error_message = "deployment_owner must be 2-64 characters."
  }
}

variable "enable_cluster_compute" {
  description = "Optional EC2 compute. Disabled by default; enable only when account-specific Free Tier allowance and aggregate usage are verified."
  type        = bool
  default     = false
  validation {
    condition     = !var.enable_cluster_compute || (var.enable_nat_gateway && var.enable_ecr)
    error_message = "Cluster compute requires NAT egress and ECR repositories; verify their account-specific Free Tier coverage and aggregate usage first."
  }
}

variable "enable_nat_gateway" {
  description = "Optional metered NAT Gateway and public IPv4 for private egress. Disabled by default; private nodes then cannot download packages or reach ECR/SSM unless another verified egress path exists."
  type        = bool
  default     = false
}

variable "enable_application_alb" {
  description = "Optional metered public ALB and public IPv4 for HTTPS application ingress. Disabled by default; no public app endpoint is created."
  type        = bool
  default     = false
  validation {
    condition     = !var.enable_application_alb || (var.enable_cluster_compute && length(var.application_cidr_allowlist) > 0)
    error_message = "Application ALB requires approved cluster compute and a non-empty HTTPS client CIDR allowlist."
  }
}

variable "enable_ecr" {
  description = "Optional ECR repositories. Disabled by default; image storage/transfer can incur charges."
  type        = bool
  default     = false
}

variable "enable_ebs_csi_irsa" {
  description = "Optional EBS CSI controller IRSA role. Requires an independently configured public kubeadm OIDC issuer, IAM OIDC provider, and in-cluster IRSA webhook; disabled by default."
  type        = bool
  default     = false
  validation {
    condition     = !var.enable_ebs_csi_irsa || (length(var.ebs_csi_oidc_provider_arn) > 0 && startswith(var.ebs_csi_oidc_issuer_url, "https://"))
    error_message = "EBS CSI IRSA requires the existing IAM OIDC provider ARN and public HTTPS kubeadm OIDC issuer URL."
  }
}

variable "ebs_csi_oidc_provider_arn" {
  description = "Existing IAM OIDC provider ARN for the kubeadm cluster's public service-account issuer. Never use the GitHub Actions OIDC provider here."
  type        = string
  default     = ""
}

variable "ebs_csi_oidc_issuer_url" {
  description = "Public HTTPS kubeadm service-account issuer URL corresponding exactly to ebs_csi_oidc_provider_arn; this root does not host discovery/JWKS documents or create a provider."
  type        = string
  default     = ""
}

variable "enable_bastion_operator_policy" {
  description = "Optional, unattached client IAM policy allowing SSM sessions/port-forward to this private Bastion only. Disabled by default; an account administrator must review and attach it separately."
  type        = bool
  default     = false
  validation {
    condition     = !var.enable_bastion_operator_policy || var.enable_cluster_compute
    error_message = "The Bastion operator policy requires the optional Bastion instance to be enabled."
  }
}

variable "name_prefix" {
  description = "Unique prefix for this isolated draft. Do not reuse legacy resource names."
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
  description = "Two AZs required by the public ALB. Confirm regional SKU/AZ availability before any future review."
  type        = list(string)
  default     = ["eu-west-3a", "eu-west-3b"]
}

variable "ami_id" {
  description = "Pinned Ubuntu 24.04 amd64 AMI ID, manually verified in the selected region before a future approved deployment."
  type        = string
}

variable "instance_types" {
  description = "Compute choices are not Free Tier claims; check current regional pricing and workload sizing."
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
  description = "Two workers are configured for a minimal HA-capable ingress target set; this is not control-plane HA."
  default     = 2
  validation {
    condition     = var.worker_count >= 2 && var.worker_count <= 4
    error_message = "Use between two and four workers; review cost and capacity before deployment."
  }
}

variable "root_volume_gib" {
  description = "Encrypted gp3 root volume size per EC2 instance; storage is billable outside verified allowance."
  type        = number
  default     = 30
}

variable "application_cidr_allowlist" {
  description = "Approved client CIDRs for the HTTPS application endpoint. Public access requires an explicit product/security decision."
  type        = list(string)
  default     = []
}

variable "tls_certificate_arn" {
  description = "Existing ACM certificate ARN for the public application hostname. Certificate/domain ownership and costs must be checked separately."
  type        = string
  default     = ""
  validation {
    condition     = !var.enable_application_alb || length(var.tls_certificate_arn) > 0
    error_message = "An existing ACM certificate ARN is required when the metered application ALB is enabled."
  }
}

variable "github_oidc_provider_arn" {
  description = "Existing GitHub OIDC provider ARN. This root will not create a global OIDC provider that could collide with another stack."
  type        = string
}

variable "github_repository" {
  description = "GitHub repository in owner/name form, restricted to main for publication."
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes minor version, aligned with ansible/cloud/site.yml; verify official support at deployment time."
  type        = string
  default     = "v1.37"
}


variable "enable_ai_inference_irsa" {
  description = "Create a dedicated IRSA role for the AI inference pod. Requires the existing kubeadm OIDC provider and IRSA webhook; disabled by default."
  type        = bool
  default     = false
  validation {
    condition     = !var.enable_ai_inference_irsa || (length(var.ebs_csi_oidc_provider_arn) > 0 && startswith(var.ebs_csi_oidc_issuer_url, "https://"))
    error_message = "AI inference IRSA requires the existing kubeadm OIDC provider ARN and public HTTPS service-account issuer URL."
  }
}

variable "ai_inference_s3_bucket" {
  description = "S3 bucket containing the trained RAS AI model artifacts."
  type        = string
  default     = "pochinki-restaurant-109573999710-eu-west-3"
}

variable "ai_inference_model_prefix" {
  description = "S3 key prefix containing AI model artifacts; access is restricted to this prefix."
  type        = string
  default     = "ras-ai/outputs/models/"
}
