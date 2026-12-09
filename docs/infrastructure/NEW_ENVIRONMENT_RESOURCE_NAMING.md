# New Environment Resource Naming Convention (`ras-k8s-lab`)

**Prefix:** `ras-k8s-lab`  
**Region:** `eu-west-3`  
**Terraform Root:** `infra/terraform/kubeadm`  
**Isolated State Key:** `kubeadm/ras-k8s-lab/terraform.tfstate` (separate from `dev/terraform.tfstate`)

| Resource | Proposed Name | Collision Check vs Inventory |
|---|---|---|
| VPC | `ras-k8s-lab-vpc` (`10.50.0.0/16`) | No collision (`10.40.0.0/16`, `10.0.0.0/16` in use) |
| Public Subnet | `ras-k8s-lab-public-a` (`10.50.0.0/24`) | Unique |
| Private Subnet | `ras-k8s-lab-private-a` (`10.50.10.0/24`) | Unique |
| Bastion EC2 | `ras-k8s-lab-bastion` | Unique |
| Kubernetes EC2 | `ras-k8s-lab-k8s-node` (`m7i-flex.large`, key `depi-task`) | Unique |
| Security Groups | `ras-k8s-lab-bastion-sg`, `ras-k8s-lab-k8s-sg` | Unique |
| IAM Roles / Profiles | `ras-k8s-lab-bastion-role`, `ras-k8s-lab-k8s-role` | Unique |
| S3 Frontend Bucket | `ras-k8s-lab-web-109573999710-eu-west-3` | Globally unique |
| CloudWatch Log Group | `/aws/ras-k8s-lab/cluster` | Unique |
