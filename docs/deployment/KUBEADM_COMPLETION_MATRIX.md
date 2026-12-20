# Kubeadm deployment completion matrix

**Updated:** 2026-12-12  
**Pull request:** #45 — RAS kubeadm full build and teardown workflows

## Current result

The missing implementation has now been added to the PR source. **Do not merge until the GitHub validation checks pass and the one-time bootstrap IAM policy is applied.** AWS runtime behavior cannot be marked verified without the operator dispatching the manual workflow.

## Requirement matrix

| Requirement | Source status | Verification boundary |
|---|---|---|
| Remove Free Tier validation | Implemented | No Free Tier eligibility gate remains in kubeadm Terraform/Ansible; AWS costs still apply. |
| Isolated Terraform state | Implemented | Dedicated S3 key `ras-kubeadm/terraform.tfstate`; CI and first remote init must pass. Shared bucket is not destroyed. |
| Ubuntu 24.04 AMI | Implemented | Canonical regional SSM parameter resolves AMI when no override is supplied. Live AMI lookup occurs during Terraform plan. |
| EC2 key pair `depi-task` | Implemented | Workflow preflight checks the key pair in eu-west-3; PEM stays on the laptop. |
| SSH terminal access | Implemented/documented | SSM tunnel + local PEM instructions; requires operator IAM SSM permissions and a real SSH handshake. |
| EC2 VPC, NAT, Bastion, control plane, workers | Implemented | Terraform plan/apply and SSM Online checks are in the workflow; AWS provisioning is runtime-only. |
| kubeadm Kubernetes 1.36 | Implemented | Ansible bootstrap and worker join are automated; runtime cluster validation remains. |
| Cilium 1.20.5 | Implemented | Version and compatibility assertion are passed to Ansible; runtime CNI health remains. |
| Helm 3.22.2 | Implemented | Workflow computes archive checksum and Ansible verifies installation. |
| Argo CD | Implemented | Private install, root Application bootstrap, child Application sync/health wait included. Runtime reconciliation remains. |
| Dedicated SSM transfer bucket | Implemented | Encrypted, public-access-blocked, non-versioned bucket is separate from Terraform state and removed by teardown. |
| ECR publishing and private image pulls | Implemented | Immutable images for ten APIs, migration runner, and frontend; kubelet ECR credential provider uses node role. Runtime pull test remains. |
| PostgreSQL | Implemented | StatefulSet, TLS Secrets, local-path PVC, and readiness wait included. Runtime storage binding and DB readiness remain. |
| Database migrations and seed fixtures | Implemented | Migration Application wave and health wait included. Runtime migration completion remains. |
| CEO account | Implemented | Runtime secret injects `omar@gmail.com` and password from `RAS_CEO_INITIAL_PASSWORD`; explicit production-mode guarded bootstrap. Login check included. Secret must be configured by operator. |
| All ten backend APIs | Implemented | ECR build/publish, Argo Application, and in-cluster health checks included. Runtime checks remain. |
| Prometheus | Implemented | Argo chart, local-path PVC, and monitoring config included. Runtime target checks remain. |
| Grafana | Implemented | Argo chart, local-path PVC, Loki datasource, and dedicated admin Secret sourced from `GRAFANA_ADMIN_PASSWORD` included. Runtime login/query remains. |
| Blackbox exporter | Implemented | Argo chart and Prometheus Probe resources included; runtime target checks remain. |
| Loki | Implemented | Single-binary chart and local-path PVC included. Runtime startup remains. |
| Log collection | Implemented | Grafana Alloy discovers Kubernetes pods and forwards logs to Loki. Runtime ingestion/query remains. |
| Flutter frontend | Implemented | Web build, Nginx image, Argo chart, and Android APK artifact included. Requires frontend repo read token/ref. |
| Unified ingress and HTTPS browser URL | Implemented | CloudFront HTTPS default domain, ALB restricted to CloudFront origin-facing prefix list, Traefik hostless path routes. Runtime URL check remains. |
| Application health and CEO login | Implemented | Workflow checks frontend, Traefik health, all ten APIs, CEO login, and JWT-protected Auth route. Runtime-only. |
| Complete deploy workflow | Implemented | Manual `kubeadm-full-deploy` and exact-commit `kubeadm-deploy-only` paths added. GitHub Actions validation must pass. |
| Complete termination workflow | Implemented | Separate kubeadm dry-run/destroy operations, isolated-state plan, ownership guard, explicit DB data-loss confirmation, and post-destroy checks. GitHub Actions validation must pass. |
| Full lifecycle | Not runtime-verified | No AWS resources have been created or destroyed by this PR. Run the deploy workflow, review results, then use the destroy dry-run when ready. |

## One-time operator prerequisites

1. Apply the `ras-kubeadm-isolated-lifecycle` IAM inline policy from `infra/terraform/bootstrap` using an authorized AWS identity.
2. Set GitHub environment variable `AWS_TERRAFORM_ROLE_TO_ASSUME` in `development-publish`.
3. Set GitHub environment secrets `TF_VAR_APP_SECRET_JSON`, `RAS_CEO_INITIAL_PASSWORD`, and `FRONTEND_REPO_READ_TOKEN`.
4. Verify EC2 key pair `depi-task` exists in eu-west-3 and the matching PEM is local.
5. Run GitHub CI and confirm all checks pass before merge.

See [KUBEADM_FULL_BUILD_WORKFLOW.md](KUBEADM_FULL_BUILD_WORKFLOW.md) for exact commands and workflow inputs.

## Important limitations

- Local-path storage is not HA or an independent backup. The termination workflow requires explicit confirmation that local PostgreSQL data may be removed.
- CloudFront browser traffic is HTTPS; the CloudFront-to-ALB origin hop is HTTP.
- The initial CEO password is never committed; it must be entered into the dedicated GitHub secret.
- No AWS apply, kubeadm bootstrap, Argo sync, public login, or teardown has been performed by the assistant.
