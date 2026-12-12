# RAS kubeadm full build workflow

This document describes the manual full build and the exact preflight configuration for `.github/workflows/deploy-everything.yml`. The paired teardown is in `.github/workflows/terminate-everything.yml`.

## What the full build creates

- Isolated VPC, two public and two private subnets, Internet Gateway, NAT Gateway, private SSM-managed Bastion, one kubeadm control plane, and two workers.
- Encrypted 80 GiB gp3 root volumes on EC2 nodes.
- Private ECR repositories for the ten Go APIs, Goose migration image, and Flutter web frontend.
- A dedicated encrypted, public-access-blocked, non-versioned S3 bucket for temporary Ansible-over-SSM file transfers. It is not the Terraform state bucket.
- kubeadm Kubernetes 1.36, Cilium 1.20.5, Helm 3.22.2, Argo CD, and the official Kubernetes ECR credential-provider binary on every node.
- Rancher local-path provisioner for PostgreSQL, Prometheus, Grafana, and Loki PVCs.
- PostgreSQL, database bootstrap/migration Jobs, all ten Go APIs, Traefik, Prometheus, Grafana, blackbox exporter, Loki, Grafana Alloy log collection, and the Flutter frontend through Argo CD.
- A CloudFront default-domain HTTPS endpoint. The ALB origin accepts HTTP only from CloudFront's origin-facing managed prefix list; the origin hop is HTTP inside the AWS edge-to-origin path. A custom domain/ACM certificate can be added later for TLS all the way to the origin.
- Runtime checks for PostgreSQL, all ten API health endpoints, frontend HTTP, CEO login, and a JWT-protected Auth API route.
- Android release APK artifact built with the same CloudFront API base URL.

## Required one-time AWS bootstrap

The deployment role needs the new policy `ras-kubeadm-isolated-lifecycle`. It is defined in `infra/terraform/bootstrap/main.tf`; it is deliberately separate from the kubeadm stack and is not destroyed by the termination workflow.

Apply the bootstrap Terraform update using an AWS identity authorized to update the existing GitHub Actions role. On Windows PowerShell:

```powershell
$env:AWS_PROFILE = "terraform"
aws sso login --profile terraform
terraform -chdir=infra/terraform/bootstrap init -reconfigure `
  -backend-config="bucket=ras-backend-tfstate-109573999710-eu-west-3" `
  -backend-config="region=eu-west-3"
terraform -chdir=infra/terraform/bootstrap plan
terraform -chdir=infra/terraform/bootstrap apply
aws iam get-role-policy --profile terraform `
  --role-name ras-backend-dev-github-terraform `
  --policy-name ras-kubeadm-isolated-lifecycle
```

Review the plan before applying. This changes the GitHub Terraform role policy; it does not create the kubeadm cluster.

## GitHub environment configuration

Configure these in the repository's `development-publish` environment:

### Variables

- `AWS_TERRAFORM_ROLE_TO_ASSUME`: ARN of the existing `ras-backend-dev-github-terraform` role.
- `FRONTEND_REPO_REF` (optional): defaults to `codex/ras-k8s-lab-web-ci`, the frontend integration branch that includes the Dockerfile and Nginx configuration. After the frontend PR chain is merged to `main`, this can be changed to `main`.

### Secrets

- `TF_VAR_APP_SECRET_JSON`: one-line JSON object containing `JWT_SECRET` (at least 32 characters), `GRAFANA_ADMIN_PASSWORD` (at least 20 characters), and all ten database passwords:
  `MIGRATION_DB_PASSWORD`, `AUTH_DB_PASSWORD`, `BRANCH_DB_PASSWORD`, `ATTENDANCE_DB_PASSWORD`, `MENU_DB_PASSWORD`, `INVENTORY_DB_PASSWORD`, `CENTRAL_KITCHEN_DB_PASSWORD`, `COST_DB_PASSWORD`, `SALES_DB_PASSWORD`, `TRANSFER_DB_PASSWORD`, and `REPORTS_DB_PASSWORD`. Each database password must be at least 20 characters.
- `RAS_CEO_INITIAL_PASSWORD`: the initial CEO password selected for this deployment. It is injected at runtime only and is never stored in Terraform, SQL, or workflow source.
- `FRONTEND_REPO_READ_TOKEN`: fine-grained token with read-only Contents permission for `NorthstarEngineering/RAS-Mobile-Frontend`.

The workflow adds `SEED_CEO_NAME=CEO` and `SEED_CEO_EMAIL=omar@gmail.com` to the runtime secret object and reads the password from `RAS_CEO_INITIAL_PASSWORD`. The Auth service creates the CEO only when no CEO account exists; it does not reset an existing CEO password. Keep the same `RAS_CEO_INITIAL_PASSWORD` value when retrying a partially completed deployment. The Auth API remains in production mode and runs its guarded, idempotent CEO bootstrap only because `SEED_CEO_ENABLED=true` is explicitly configured. The account is marked to change its password at first login.

Do not paste secrets into repository files or workflow inputs.

## EC2 key and terminal access

The EC2 key-pair name is `depi-task` in `eu-west-3`. The private key must remain on the operator's Windows machine at:

```powershell
$Pem = "$HOME\.ssh\depi-task.pem"
```

The workflow checks that the AWS key pair exists before provisioning. It never uploads or commits the PEM. Install the AWS Session Manager plugin locally.

After a successful deploy, use the Bastion instance ID and control-plane private IP from the workflow summary. In the first PowerShell terminal, open the SSM tunnel:

```powershell
$Parameters = @{
  host            = @("<CONTROL_PLANE_PRIVATE_IP>")
  portNumber      = @("22")
  localPortNumber = @("2222")
} | ConvertTo-Json -Compress

aws ssm start-session --region eu-west-3 --target <BASTION_INSTANCE_ID> `
  --document-name AWS-StartPortForwardingSessionToRemoteHost `
  --parameters $Parameters
```

In a second PowerShell terminal:

```powershell
ssh -i "$HOME\.ssh\depi-task.pem" -p 2222 -o IdentitiesOnly=yes ubuntu@127.0.0.1
```

The SSM role must be attached to the authorized human principal for this local tunnel; the GitHub runner's Terraform role is not automatically your laptop's IAM identity.

## Deploy

Run the workflow from the `main` branch:

- `kubeadm-full-deploy`: runs backend/database tests, builds the Flutter web and APK, creates infrastructure, publishes immutable images, bootstraps kubeadm over SSM, syncs Argo CD, and performs health/login checks.
- `kubeadm-deploy-only`: skips the backend test job only when a successful test run exists for the exact same commit SHA.
- Type `DEPLOY RAS KUBEADM` in the confirmation input.
- Use deployment session ID `ras-kubeadm-20261212-run-01` unless deliberately creating a different uniquely identified stack. Use the exact same value in the termination workflow.

The ECR kubelet credential provider uses the node instance profile and refreshes ECR credentials through kubelet's credential-provider cache. The workflow does not create a 12-hour static image-pull Secret.

## Storage and data retention

The cluster uses the upstream local-path provisioner instead of EBS CSI. PostgreSQL and monitoring PVCs are retained while the cluster exists, and use the node's encrypted root EBS volume. This is suitable for the requested self-managed temporary stack, but it is not a highly available database or an independent backup. A worker failure or stack teardown can make the local database data unavailable. The destroy workflow therefore requires the explicit confirmation `DELETE RAS KUBEADM DATABASE DATA`.

For durable production data, replace local-path with a separately designed EBS CSI identity/storage path and add automated backups plus a tested restore procedure.

## Terminate

First run `kubeadm-dry-run` and inspect the uploaded destroy plan. To actually terminate:

- Select `kubeadm-destroy`.
- Type `DESTROY RAS KUBEADM`.
- Type `DELETE RAS KUBEADM DATABASE DATA`.

The workflow initializes the exact `ras-kubeadm/terraform.tfstate` key, checks the deployment ownership tags, rejects unexpected resource types, deletes only resources in that isolated state, and verifies EC2/VPC/ECR/CloudFront/temporary SSM resources are gone. It preserves the shared Terraform state bucket, the bootstrap GitHub OIDC provider, and the legacy `infra/terraform/dev` state.

## Validation boundary

The workflow files and source manifests are versioned here. Static CI must pass before merge. AWS provisioning, kubeadm initialization, Argo synchronization, public endpoint health, CEO login, and teardown are only runtime-verified when the operator runs the manual workflows. The assistant has not dispatched either workflow or changed AWS resources.
