# RAS kubeadm infrastructure

This Terraform root defines an isolated self-managed Kubernetes environment in `eu-west-3`. It is separate from the legacy `infra/terraform/dev` stack and uses a dedicated S3 backend key supplied by the deployment workflow.

## Included infrastructure

- VPC with two public and two private subnets.
- Internet Gateway and optional NAT Gateway for private node egress.
- Private SSM-managed Bastion, one kubeadm control plane, and two workers by default.
- Encrypted gp3 EC2 root volumes and IMDSv2.
- ECR repositories for the ten Go APIs and the Goose migration image.
- Existing EC2 key-pair name `depi-task` attached to nodes; the PEM is never stored in Git.
- Ubuntu 24.04 AMI resolved from Canonical's regional AWS SSM parameter unless `ami_id` is explicitly set.

## Cluster and application status

The Ansible playbook contains kubeadm, Cilium, Helm, and Argo CD tasks. It has not yet been run against cloud instances. The Kubernetes default is pinned to 1.36 to align with the stable Cilium 1.20 compatibility range. The playbook still needs a tested private-node connection path and pinned checksum/compatibility values passed by an executable deployment workflow.

The Helm/Argo source describes PostgreSQL, migration jobs, ten APIs, Traefik, Prometheus, and Grafana. The following are not complete or runtime-verified:

- EBS CSI controller identity/driver and the `gp3-encrypted-retain` StorageClass required by PostgreSQL and monitoring PVCs.
- Alertmanager webhook secret/delivery.
- Loki deployment and persistence.
- Flutter frontend image/chart, ingress, and browser endpoint.
- Cloud secret creation, migrations, CEO seed login, and ten live API health checks.
- Full kubeadm deploy and matching destroy workflows.

See [KUBEADM_COMPLETION_MATRIX.md](../../docs/deployment/KUBEADM_COMPLETION_MATRIX.md) for the authoritative requirement-by-requirement status.

## Terraform usage

The workflow must initialize this root with a unique isolated S3 key, for example:

```bash
terraform init -reconfigure \
  -backend-config="bucket=ras-backend-tfstate-109573999710-eu-west-3" \
  -backend-config="key=ras-kubeadm/terraform.tfstate" \
  -backend-config="region=eu-west-3" \
  -backend-config="encrypt=true" \
  -backend-config="use_lockfile=true"
```

Do not reuse `ras-backend/dev/terraform.tfstate`. Do not delete the shared state bucket or shared GitHub OIDC provider during teardown.

The default key-pair name is `depi-task`. On Windows, keep the private key at `C:\\Users\\myfin\\.ssh\\depi-task.pem`. The SSM tunnel and SSH commands are documented in [KUBEADM_TERMINAL_ACCESS.md](../../docs/deployment/KUBEADM_TERMINAL_ACCESS.md).

## Verification boundary

Terraform source configuration is not proof of deployed infrastructure. No AWS apply/destroy, kubeadm bootstrap, Argo sync, cloud migration, or live application health check has been performed by this PR. Do not run the stack until the deploy/destroy workflows, IAM permissions, storage, application secrets, and runtime health checks are completed and reviewed.
