# Static RDS Deployment Compatibility Review — 2026-12-07T16:54:53+02:00

- Agent: `/root/deploy_workflow_static`
- Task: Inspect current deployment workflow and cloud Helm/Terraform files for compatibility with the user's new requirement that shared PostgreSQL must run on Amazon RDS. Static/read-only only; no AWS or Terraform plan operations.
- Files inspected: `AGENTS.md`, tail of `docs/PROJECT_CHECKLIST.md`, `docs/AI_SHARED_LOG.md`, `docs/AI_FRONTEND_BACKEND_SYNC.md`, `.github/workflows/aws-cloud-build-manual.yml`, `infra/terraform/kubeadm/*.tf`, `deploy/helm/cloud/README.md`, `deploy/helm/cloud/postgres/`, `deploy/helm/cloud/database-jobs/`, `deploy/helm/cloud/ras-apis/`.
- Commands: `rg -n -g '*.tf' 'aws_db_instance|aws_rds|postgres|enable_cluster_compute|enable_nat_gateway|enable_ecr|enable_application_alb' infra/terraform/kubeadm`; searched cloud chart and workflow for database hosts, service values, Terraform/Ansible/Helm/Argo/AWS deploy and publish signals; `git diff --check -- .github/workflows/aws-cloud-build-manual.yml deploy/helm/cloud/ras-apis/values.yaml`.
- Result: PASS (inspection). Existing implementation does not satisfy RDS requirement and is not deploy-capable as CI/CD.

## Exact findings

1. **No RDS Terraform resource:** isolated Terraform root contains no `aws_db_instance`/RDS resource. It only has gated VPC/EC2/NAT/ALB/ECR optional infrastructure. `enable_cluster_compute`, `enable_nat_gateway`, `enable_application_alb`, and `enable_ecr` default false; `cost_gate_approved` defaults false and blocks planning until verified/approved.
2. **PostgreSQL is currently in-cluster:** `deploy/helm/cloud/postgres` defines a StatefulSet/Service with PVC, TLS, gp3 StorageClass. Argo child app `ras-cloud-postgres` sync wave 0 installs it in namespace `ras`.
3. **Apps and Goose point to Kubernetes DNS:** `ras-apis/values.yaml` has `databaseHost: postgres`; service-specific connection strings use `postgres.ras.svc.cluster.local:5432/restaurant_db?sslmode=verify-full`. `database-jobs/values.yaml` uses `postgres.ras.svc.cluster.local`; bootstrap and migration Jobs depend on in-cluster PostgreSQL chart. Current PostgreSQL network policy only models pod selectors and API/migration pod ingress.
4. **Switching the hostname alone is insufficient:** RDS requires a separate Terraform subnet group/DB security group/instance and credential/configuration. The existing Postgres chart, TLS SAN requirements, NetworkPolicy, Argo app, bootstrap Job behavior, and service-specific DB connection fields are tailored to in-cluster Postgres. RDS DNS CA and TLS configuration and security groups are not configured here.
5. **CI workflow is non-deploying:** workflow triggers on push-to-main, pull request, manual dispatch; tests each Go service, builds images with `push: false`, and validates Terraform using `init -backend=false`/validate, Helm lint/template, and YAML parse. It grants `contents: read` only. No AWS credentials/OIDC, Terraform provisioning, Ansible invocation, ECR push, Helm installation, Argo bootstrap/sync, or deployment health check. It is build/static validation only.
6. **No code/config edits made.** No plan, AWS calls, image publication, or deployment performed. `git diff --check` on inspected workflow/API values passed.

## Blockers to RDS deployment

- First, account-specific RDS Free Tier eligibility/remaining quota must be verified (separate reviewer assigned this). RDS availability/pricing or a generic Free Tier label is not proof.
- The repository authorization gate requires the exact AWS operation, verified eligibility/usage/dependencies, and owner approval; the broad deployment instruction does not waive that repository rule.
- Once eligibility and approval are met, the RDS-backed stack needs implementation to replace—not coexist accidentally with—the current PostgreSQL StatefulSet wiring, plus safe migration/ownership of schema/data (there is no deployed data to migrate verified in this inspection).
- The CI workflow cannot currently perform any provisioning/deployment; adding it must be gated and must not trigger AWS mutation on every push before approval.

- Files changed: `docs/agent-logs/deploy_workflow_static-rds-compatibility.md` only.
