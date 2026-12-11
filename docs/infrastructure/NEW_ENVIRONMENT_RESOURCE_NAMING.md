# New Environment Resource Naming Convention (`ras-k8s-lab`)

**Prefix:** `ras-k8s-lab`  
**Region:** `eu-west-3`  
**Terraform Root:** `infra/terraform/kubeadm`  
**Intended isolated state key:** `kubeadm/ras-k8s-lab/terraform.tfstate`  
**State status:** Not configured. The kubeadm Terraform root intentionally has no backend block. Do not initialize it against the existing development state or provision resources until a separately reviewed remote-state backend and account-specific cost evidence are available.

| Resource | Proposed Name / Configuration | Notes |
|---|---|---|
| VPC | `ras-k8s-lab-vpc`, `10.60.0.0/16` | Terraform default; separate from inventoried `10.40.0.0/16` and `10.0.0.0/16` networks |
| Public subnets | `10.60.0.0/24`, `10.60.1.0/24` | Two AZs: `eu-west-3a`, `eu-west-3b` |
| Private subnets | `10.60.10.0/24`, `10.60.11.0/24` | Two AZs: `eu-west-3a`, `eu-west-3b` |
| Bastion EC2 | `ras-k8s-lab-bastion` | Optional; compute disabled by default |
| Kubernetes EC2 | `ras-k8s-lab-*` | Control plane and workers; compute disabled by default; instance types are not Free Tier claims |
| Security Groups | `ras-k8s-lab-*` | Isolated names; no existing security groups modified |
| IAM Roles / Profiles | `ras-k8s-lab-*` | Isolated names; no global OIDC provider creation |
| ECR repositories | `ras-k8s-lab-*` | Disabled by default; storage/transfer cost must be verified |
| Public ingress | Disabled by default | ALB and public IPv4 are not assumed free |
| CloudWatch | No new log group by default | Usage and aggregate account allowance must be checked |

## Preservation and deployment gates

- Existing `ras-dev` and `ras-backend-dev` infrastructure, Terraform state, RDS database, API Gateway, Lambdas, VPC, IAM, ECR repositories, load balancer, and data must remain untouched.
- The Terraform root retains `free_tier_allowance_verified = false` and all compute/network/image-publishing flags disabled by default.
- Setting the boolean gate is not proof of eligibility. Verify the current account's remaining and aggregate Free Tier allowances for every resource before any plan/apply.
- No AWS plan/apply/destroy, image publication, deployment, database migration, or seeding is authorized by this naming document.
