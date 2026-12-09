# Cloud delivery static review — 2026-12-07T12:47:57+02:00

- Agent: `cloud_delivery_review`.
- Task: Review isolated kubeadm Terraform, cloud Ansible, cloud Helm/Argo/monitoring, and GitHub workflows for safe readiness improvements without permitting AWS operations.
- Inspected: `AGENTS.md`, project checklist/shared log, Git status, `infra/terraform/kubeadm/*`, `ansible/cloud/*`, `deploy/helm/cloud/*`, `.github/workflows/aws-cloud-build-manual.yml`.
- Commands: `git status --short --branch`; `terraform fmt -check -recursive infra/terraform/kubeadm`; `terraform -chdir=infra/terraform/kubeadm validate -no-color`; Helm lint for `postgres`, `database-jobs`, `ras-apis`, `observability`, and `argocd/applications`; `rg` searches across Terraform/Helm/Ansible for ingress, storage, kubeadm, metrics, and placeholder wiring.
- Result: PASS — Terraform format and validate succeeded. All five cloud Helm charts linted (only the optional Chart.yaml icon recommendation). No plan, init, AWS CLI, provider write, image publish, workflow dispatch, Docker, WSL, or Kubernetes command was run. No AWS or application configuration was changed.
- Errors: None in executed validations. Existing worktree has extensive unrelated and prior agent changes; preserved them.

## Material blockers / recommendations

1. **High — load-balancer ownership/configuration conflict.** `infra/terraform/kubeadm/main.tf` optionally creates an ALB, instance target group on NodePort 30080, and direct target attachments. The API chart separately emits an `Ingress` with `ingressClassName: alb` and `alb.ingress.kubernetes.io/target-type: ip`, which requires AWS Load Balancer Controller and would create/manage a second ALB. The controller is not installed/configured; the Services are ClusterIP and no NodePort 30080 ingress-nginx Service exists. Select one ALB/controller ownership model, align target mode and Service shape, and only enable after allowance review. Do not enable either path now.
2. **High — persistent PVCs cannot be provisioned yet.** PostgreSQL uses `gp3-encrypted-retain`; Prometheus/Grafana request 25 GiB additional PVCs. EBS CSI is not installed, and its IAM integration depends on an external kubeadm OIDC issuer/provider plus in-cluster webhook, all documented as missing. Without an approved storage driver path, database and monitoring StatefulSets will remain Pending.
3. **High — Terraform state is not remotely isolated.** The kubeadm root intentionally has no backend and therefore defaults to local state. That is not suitable for a GitHub Actions provisioning workflow and risks losing state between ephemeral runners. A remote backend/locking choice must be separately reviewed for resource ownership, cost/allowance, and exact approval; do not reuse the legacy `infra/terraform/dev` state or commit local state.
4. **High — CI currently cannot provision or deploy.** `.github/workflows/aws-cloud-build-manual.yml` only tests/builds locally with `push: false` and `contents: read`; there is no OIDC role use, ECR push, Terraform, Ansible, cluster bootstrap, Argo bootstrap, deployment, or health verification. This is intentionally safe pending account eligibility and exact-operation approval. Keep it build-only until those gates are met, then add protected/manual stages and narrowly scoped identity.
5. **High — private host transport is incomplete.** Ansible inventory is an example with commented IPs and user values. The README states SSM plugin/SSH ProxyCommand/controller-to-host path is untested. EC2 bastion has no public address and nodes allow SSH only from bastion, so the current GitHub-hosted workflow has no tested means to run Ansible against private hosts. Design/validate the transport before claiming CI can configure nodes.
6. **High — no Flutter artifacts are present.** No frontend chart or Flutter source/build workflow exists in this checkout. The RAS chart tree only includes backend/database/monitoring/Argo. Coordinate with the frontend repository/owner; do not invent or replace Flutter source.
7. **Medium — monitoring provides probes, not API metrics.** The observability chart scrapes Blackbox health probes; Go APIs do not expose `/metrics`/ServiceMonitor endpoints. The Alertmanager receiver reads an external Secret that is not provided. Thus app metric dashboards and alert delivery are not yet functional. Decide whether to add metrics to services or keep only availability probes, and supply a verified notification receiver through secret management.
8. **High — required values are placeholders.** API image registry/tag and Argo Git repository URL remain `REPLACE_*`; DB/TLS/repo/webhook Secrets are external and absent. No images are published. A real repo URL, immutable image coordinates, secret provisioning, certificate SAN and CI trust setup must be provided through approved channels before sync.

## Safe next work

- Keep AWS resources untouched and build-only CI unchanged until account-specific EC2/aggregate Free Tier evidence and exact operation approval are available.
- Resolve the one-ALB ownership choice, storage/IAM/issuer design, isolated state backend, and private Ansible transport in code review first.
- Obtain the Flutter source/repository from its owner; then add a chart/workflow that consumes that source without modifying frontend-owned code.
- Runtime acceptance remains NOT TESTED: no Terraform plan/apply, Ansible host execution, cluster, storage, DB/migrations, API deployment, Argo sync, Prometheus target, Grafana dashboard, or app URL exists from this review.

- Files changed: this individual report only.
