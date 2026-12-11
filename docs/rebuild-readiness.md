# RAS development rebuild readiness

This runbook records the verified rebuild path after the explicit RAS development teardown. It does not authorize paid AWS usage or alter unrelated AWS resources.

## Current application deployment path

The currently implemented GitHub deployment workflow is the EC2 + Docker + private RDS path:

1. Run the full-deploy workflow from `main`; it tests all ten Go modules and the disposable PostgreSQL/Goose/API stack.
2. Publish immutable commit-SHA images for the ten APIs and the migration runner to the existing RAS ECR repositories.
3. Verify the RAS EC2 instance is running and SSM Online.
4. Run the migration helper once. It bootstraps the runtime DB roles, applies Goose migrations, then applies the guarded development fixture SQL.
5. Deploy all ten APIs from the same immutable commit SHA.
6. Check every public health route, log in using the configured development CEO credentials, and call the JWT-protected `/api/v1/auth/me` route.

The migration runner now packages `database/seeds/dev.sql`. The deploy helper passes `PGOPTIONS=-c app.environment=development` into the psql container, so the seed's own database-name and environment guards are enforced by PostgreSQL. The SQL fixture is idempotent. CEO provisioning is deliberately separate: Auth's `SeedCEO` startup bootstrap hashes the supplied `SEED_CEO_PASSWORD` and creates the CEO only when no CEO exists. The password is never placed in SQL or Git.

## Repair the failed termination role before retrying

The termination attempt on 2026-12-11 passed account, state-backend, RDS ownership, destroy-plan, and resource-ownership checks, but Terraform apply failed because the live `ras-backend-dev-github-terraform` inline policy did not authorize several delete operations. The role policy is managed separately by `infra/terraform/bootstrap`, not by the application Terraform state. The application destroy workflow cannot grant itself IAM permissions.

A principal with the required IAM administration rights must first apply the updated, narrowly scoped bootstrap policy. From the repository root in PowerShell, using the authorized `terraform` AWS profile:

```powershell
terraform -chdir=infra/terraform/bootstrap init -backend-config="bucket=ras-backend-tfstate-109573999710-eu-west-3" -backend-config="region=eu-west-3" -backend-config="profile=terraform"
terraform -chdir=infra/terraform/bootstrap plan -var="aws_region=eu-west-3"
# Review the plan: it must update only the RAS GitHub Terraform role policy.
terraform -chdir=infra/terraform/bootstrap apply -var="aws_region=eu-west-3"
```

Do not apply if the plan changes the shared OIDC provider or Terraform state bucket. The updated termination workflow reads the live inline policy and checks required delete action names before it changes RDS deletion protection or starts a destroy. After the bootstrap policy is updated, rerun the termination workflow on `main` with both exact confirmations. It always creates a fresh plan from the current remote state, so it can continue cleaning up resources left behind by a partially failed apply. Confirm the post-destroy state check and artifact report succeed before starting the rebuild.

## Required development secrets

The GitHub `development-publish` environment must contain the existing required secrets and variables:

- `TF_VAR_APP_SECRET_JSON`: JWT secret, ten service DB passwords, `SEED_CEO_NAME`, `SEED_CEO_EMAIL`, and `SEED_CEO_PASSWORD`.
- `TF_VAR_DATABASE_MASTER_PASSWORD`.
- `AWS_TERRAFORM_ROLE_TO_ASSUME` and `AWS_REGION=eu-west-3`.

The CEO email/password must be the intended development login pair. Do not place actual values in tracked files, issue comments, workflow logs, or artifacts. The deploy workflow's login and `/auth/me` checks are release gates, not optional smoke tests.

## EC2 SSH key handling

The Terraform example selects the existing EC2 key-pair name `depi-task`. The corresponding private key is a laptop-only file (expected local path: `C:\\Users\\myfin\\.ssh\\depi-task.pem`). It must not be committed, uploaded to this repository, copied into an artifact, or stored as a GitHub secret for this design. Terraform only needs the AWS key-pair name. For direct SSH, set `ssh_allowed_cidr` to the operator's current public IPv4 address with `/32`; otherwise use SSM Session Manager or EC2 Instance Connect. Never open SSH to `0.0.0.0/0`.

## Kubernetes / Argo CD / monitoring status

The separate `infra/terraform/kubeadm` root and `ansible/cloud` + `deploy/helm/cloud` files are still a gated cloud draft. They are not part of `.github/workflows/deploy-everything.yml`, and the draft documentation explicitly says the topology's EC2/EBS/NAT/ALB/ECR/metrics storage eligibility is not verified for this account. The draft also identifies unfinished runtime prerequisites (node Ansible connectivity, ECR credential-provider setup, EBS CSI identity/storage, TLS secrets, ingress/DNS/certificate, alert receiver, and Argo repository bootstrap). Static Helm/Terraform validation is not proof that Argo applications are Synced/Healthy.

Do not turn on the kubeadm compute, NAT, ALB, ECR, PVC, or observability resources until account-specific Free Plan eligibility and remaining aggregate allowance are verified for every enabled resource. Promotional credits are not Free Tier coverage. No EKS or ECS is used. Until those gates and prerequisites are satisfied, the only currently implemented automated deployment is the EC2/Docker/RDS pipeline above; do not report Kubernetes/Argo/Grafana/Prometheus/Loki as deployed.

## Post-rebuild acceptance criteria

- All ten API containers run from one immutable commit SHA.
- Goose status is current and the guarded development fixtures are present.
- Auth CEO login succeeds with the configured development credentials.
- The returned JWT can access `/api/v1/auth/me`.
- Every API Gateway health route returns HTTP 200.
- The EC2 instance is SSM Online; SSH is limited to the configured operator /32 or omitted in favor of SSM.
- ECR combined image storage stays within the account's verified eligible allowance.
- If/when the separate kubeadm cloud path is approved, additionally require every Argo child Application Synced and Healthy, every Prometheus target UP, Loki ingestion verified, and Grafana dashboards accessible only through the private SSM tunnel. These are not accepted based on static validation alone.
