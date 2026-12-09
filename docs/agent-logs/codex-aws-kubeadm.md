# AWS kubeadm and Bastion Agent Log

> **Policy history notice (2026-12-07):** Early entries below discuss strict `$0`/no-credit feasibility under an earlier incorrect instruction. That requirement is superseded by the AWS Free Tier eligibility and usage-limit policy in `AGENTS.md`; retain the original findings as historical reports, not current deployment criteria.

### Entry 22 — cloud architecture and strict zero-cost gate

- Agent name: codex-aws-kubeadm
- Task description: Independently assess AWS kubeadm/Bastion deployment readiness and safe cloud-preparation scope under the strict $0/no-credit restriction.
- Exact timestamp: 2026-12-06T21:01:59+02:00
- Action or command executed: Read `AGENTS.md`, the current checklist/shared log, `docs/aws-zero-cost-bastion-review.md`, and Terraform source inventory; ran `terraform version`, `terraform fmt -check -recursive infra/terraform`, and corrected a PowerShell-quoted `rg` architecture search. Reviewed official AWS Free account plan, public IPv4 pricing, and EBS pricing pages. No AWS CLI or Terraform plan/init/apply was run.
- Result: PASS for read-only architecture and cost assessment. Confirmed existing Terraform implements an EC2/Docker/RDS/API Gateway architecture; current cloud code contains no kubeadm, Bastion, Argo CD, Prometheus, or Grafana, and only local Ansible/Helm files exist. FAIL: Terraform formatting check reports existing `infra/terraform/dev/auto-eu-west-1.tfvars`, `main.tf`, and `terraform.tfvars`; these were not changed. BLOCKED: no-credit $0 AWS kubeadm/Bastion feasibility cannot be verified from account evidence; no AWS plan or operation occurred.
- Error or problem encountered: First `rg` expression hit PowerShell quoting and returned a regex parse error; corrected search passed. `terraform fmt -check` found existing formatting issues. Current account-specific resource allowances and costs are not complete/verified; finite credits are prohibited.
- Resolution or next action: No Terraform/Bastion resource code was added because any real topology requires metered compute, storage, networking/egress, and potentially public IPs; writing isolated default-disabled fragments would not satisfy or verify the $0 deployment requirement. Reopen cloud implementation if the user supplies verified no-credit entitlements or relaxes the restriction; then add isolated cloud paths, static validation, and a detailed plan for review only (never apply without exact approval).
- Files changed: `docs/PROJECT_CHECKLIST.md`, `docs/AI_SHARED_LOG.md`, `docs/agent-logs/codex-aws-kubeadm.md`.

### Entry 23 — gated cloud configuration slice and static verification

- Agent name: codex-aws-kubeadm
- Task description: Prepare isolated kubeadm/Bastion cloud configuration locally as explicitly requested, with no AWS operations and a hard no-credit warning.
- Exact timestamp: 2026-12-06T21:31:09+02:00
- Action or command executed: Added isolated cloud Terraform documentation/root draft, gated cloud Ansible, ten-service API Helm chart, Argo CD private Application template/values, Prometheus probe/rule and Grafana dashboard chart, and manual GitHub build-only workflow. Ran `terraform fmt -check -recursive infra/terraform/kubeadm`; `helm lint` and `helm template` for both new charts; PyYAML parsing for Ansible/Argo/chart/workflow YAML; parsed the rendered Grafana dashboard JSON; counted rendered API Deployments/Services. Attempted `ansible-playbook -i ansible/cloud/inventory.ini.example ansible/cloud/site.yml --syntax-check`.
- Result: PASS for Terraform formatting; both Helm chart lints; both chart renders; ten Deployment and ten ClusterIP Service render count; YAML parsing; rendered dashboard JSON. BLOCKED for Ansible CLI syntax-check because Windows Python 3.14's Ansible CLI raises `OSError: [WinError 87]` in `os.get_blocking(fd)`. Cloud deployment remains NOT TESTED.
- Error or problem encountered: Initial YAML batch included an INI file; rerun parsed only YAML and passed. Helm lint initially found Go template interpolation of Grafana `{{service}}` and Prometheus `$labels`; escaped them and reran successfully. Ansible native syntax validation is unsupported in current Windows runtime. Terraform provider validation was intentionally not run.
- Resolution or next action: Continue only after supported Linux/WSL static Ansible validation becomes available (without interfering with local recovery), and after a verified no-credit cost gate plus separate exact user approval. Resolve inherited plaintext DB connections, migrations/postgres ordering, ECR credential provider, Bastion kubeconfig/RBAC, and ingress before calling deployment configuration complete.
- Files changed: `.github/workflows/aws-cloud-build-manual.yml`; `ansible/cloud/README.md`, `inventory.ini.example`, `site.yml`; `deploy/helm/cloud/README.md`, `ras-apis/**`, `argocd/**`, `observability/**`; `infra/terraform/kubeadm/README.md`; `docs/aws-kubeadm-cost-gate.md`; `docs/PROJECT_CHECKLIST.md`; `docs/AI_SHARED_LOG.md`; `docs/agent-logs/codex-aws-kubeadm.md`.

### Entry 24 — final static recheck

- Agent name: codex-aws-kubeadm
- Task description: Verify final isolated cloud draft formatting and Helm chart lint after documentation corrections.
- Exact timestamp: 2026-12-06T21:33:05+02:00
- Action or command executed: Corrected a workflow filename reference in `deploy/helm/cloud/README.md`; ran `terraform fmt -check -recursive infra/terraform/kubeadm`, `helm lint deploy/helm/cloud/ras-apis`, `helm lint deploy/helm/cloud/observability`, enumerated draft files, and reviewed scoped Git status.
- Result: PASS for Terraform formatting and both Helm lints; only newly added cloud paths and log/checklist updates are in this agent's scope. Existing source/legacy cloud Terraform was not changed.
- Error or problem encountered: Ansible syntax-check remains blocked by Windows Python 3.14's `OSError: [WinError 87]`; no supported WSL check run while local recovery agent is operating there.
- Resolution or next action: Cloud deployment remains blocked by $0/no-credit eligibility and unresolved ingress, DB TLS/bootstrap ordering, ECR credential provider, and Bastion RBAC/kubeconfig. Continue static Ansible validation after local recovery, without any AWS operation.
- Files changed: `deploy/helm/cloud/README.md`, `docs/PROJECT_CHECKLIST.md`, `docs/AI_SHARED_LOG.md`, `docs/agent-logs/codex-aws-kubeadm.md`.

### Entry 25 — resumed cloud configuration expansion

- Agent name: codex-aws-kubeadm
- Task description: Resume independent cloud static work, review incomplete bootstrapping/access, and expand gated deployment templates while local AWS and local cluster operations remain prohibited for this agent.
- Exact timestamp: 2026-12-06T22:04:53+02:00
- Action or command executed: Re-read cloud Ansible/README, Terraform, cost doc, API chart and Argo config; requested WSL availability from local agent, who reported active Ansible/Docker image build/deploy. Added kubeadm CNI and join staging, removed unsafe admin.conf copy to Bastion, added private Argo CD install tasks, added Postgres TLS/StorageClass and database bootstrap/migration Helm charts, private Argo child apps for monitoring/exporter/observability, set API DSNs to `sslmode=require`, matched placeholder ECR paths to repo prefix, and expanded cost inventory.
- Result: PASS for coordination and static edits; Ansible syntax/Helm revalidation pending. WSL use deferred until local agent says idle. AWS has not been called, and no Terraform init/validate/plan/apply occurred.
- Error or problem encountered: Prior playbook was incomplete and the Bastion received a copy of cluster-admin kubeconfig. Corrected by adding worker/CNI stages and removing the copy; an approved short-lived least-privilege Kubernetes credential path remains unresolved.
- Resolution or next action: Run Helm lint/render, YAML parse, Terraform fmt, workflow checks; run `ansible-playbook --syntax-check` inside WSL only after local agent reports no active deployment. Keep draft marked non-deployable until EBS CSI IAM, ECR auth, Bastion RBAC/tunnels, HTTPS ingress, PostgreSQL certificate verification, Argo repo auth, and zero-cost eligibility are addressed.
- Files changed: `ansible/cloud/site.yml`, `ansible/cloud/README.md`, `deploy/helm/cloud/postgres/**`, `deploy/helm/cloud/database-jobs/**`, `deploy/helm/cloud/ras-apis/values.yaml`, `deploy/helm/cloud/argocd/**`, `.github/workflows/aws-cloud-build-manual.yml`, `deploy/helm/cloud/README.md`, `docs/aws-kubeadm-cost-gate.md`, `docs/PROJECT_CHECKLIST.md`, `docs/AI_SHARED_LOG.md`, `docs/agent-logs/codex-aws-kubeadm.md`.

### Entry 26 — final resumed static validation and WSL blocker

- Agent name: codex-aws-kubeadm
- Task description: Complete static review of cloud templates, verify network/security defaults, and attempt native Ansible syntax validation only during the coordinated safe window.
- Exact timestamp: 2026-12-06T22:16:07+02:00
- Action or command executed: Ran `terraform fmt -check -recursive infra/terraform/kubeadm`; `helm lint` and `helm template` for four charts; PyYAML parsing of Ansible/Argo/workflow and Helm-rendered resources; parsed Grafana JSON; checked rendered environment variables and resource counts. Inspected network policy/Terraform IAM/secret defaults. Attempted Windows Ansible syntax-check (pipe and PTY), coordinated WSL `ansible-playbook --version` after local agent confirmation, and a second WSL version-only attempt.
- Result: PASS for Terraform formatting, four Helm lints/renders, YAML/dashboard JSON validation, unique env keys, network policy static inspection, and expected 10 API Deployments, 11 Services, 1 Postgres StatefulSet, 1 StorageClass, 1 NetworkPolicy, 2 DB Jobs, 10 Probes, 1 PrometheusRule, 2 ConfigMaps. BLOCKED native Ansible syntax validation; this is not a deployment/runtime test.
- Error or problem encountered: Windows Python 3.14 Ansible calls `os.get_blocking(fd)` and raises WinError 87 on pipes/WinError 1 with PTY. WSL returned `Wsl/Service/E_FAIL`; one retry hung without output >10s and was interrupted (exit 1). Local agent and coordinator were notified; no further WSL attempt will be made.
- Resolution or next action: Keep cloud code marked draft/not deployable until native Ansible validation can run safely, and resolve the separately listed IAM, Bastion access, ECR, ingress, DB TLS/backup, Argo auth, alert routing, and $0/no-credit blockers.
- Files changed: `infra/terraform/kubeadm/main.tf`, `ansible/cloud/site.yml`, `ansible/cloud/README.md`, `deploy/helm/cloud/postgres/**`, `deploy/helm/cloud/database-jobs/**`, `deploy/helm/cloud/ras-apis/values.yaml`, `deploy/helm/cloud/README.md`, `deploy/helm/cloud/argocd/README.md`, `docs/aws-kubeadm-cost-gate.md`, `docs/PROJECT_CHECKLIST.md`, `docs/AI_SHARED_LOG.md`, `docs/agent-logs/codex-aws-kubeadm.md`.

### Entry 27 — final worktree and whitespace review

- Agent name: codex-aws-kubeadm
- Task description: Finalize cloud work and confirm no overlap with local/backend agent work.
- Exact timestamp: 2026-12-06T22:17:28+02:00
- Action or command executed: Ran `git status --short`; `git diff --check` over cloud/docs paths; and `terraform fmt -check -recursive infra/terraform/kubeadm`.
- Result: PASS — no whitespace/format errors. Cloud artifacts are newly added in isolated directories/workflow; existing local/backend source edits and generated build artifacts visible in Git status are outside this agent's ownership and were preserved.
- Error or problem encountered: Native Ansible parser remains blocked by Windows Python 3.14 and WSL service failure/hang. Account cost eligibility and deployment architecture blockers remain as recorded.
- Resolution or next action: Hand off the cloud draft as NOT DEPLOYMENT-READY and NOT PROVEN $0. Do not run cloud stages without a verified no-credit cost review, exact AWS approval, and resolved security/access prerequisites.
- Files changed: `docs/PROJECT_CHECKLIST.md`, `docs/AI_SHARED_LOG.md`, `docs/agent-logs/codex-aws-kubeadm.md`.
### Entry 28 — regional cost lower-bound for isolated kubeadm draft

- Agent name: codex-aws-kubeadm
- Task description: Quantify the full draft's regional on-demand lower bound and make the strict no-credit cost blocker concrete without touching AWS.
- Exact timestamp: 2026-12-06T22:39:01+02:00
- Action or command executed: Read repository instructions, latest checklist/shared log and cloud cost documentation; reviewed `infra/terraform/kubeadm/variables.tf` and `main.tf` resource counts; searched official AWS public pricing pages and regional public AWS Price List renderings. Updated the cost-gate matrix and added line-item monthly calculation. Ran `terraform fmt -check -recursive infra/terraform/kubeadm` and `git diff --check -- docs/aws-kubeadm-cost-gate.md infra/terraform/kubeadm ansible/cloud`.
- Result: PASS — full-draft minimum always-on shape estimates at approximately $305.43 / 730-hour month in `eu-west-3`, before variable charges; the initial regional rates were provisional public AWS Price List renderings. Both static checks exit 0. The draft cannot meet a strict $0 actual-cost/no-credit gate at list rates.
- Error or problem encountered: AWS's direct T3 comparison pricing page is for `us-east-1`, not Paris; exact account discounts/allowances are not available and no account read was performed. The estimate is a lower bound, not an account-specific bill quote. No credits are permitted.
- Resolution or next action: Keep Terraform disabled and cloud resources unprovisioned; if cost requirement stays strict, use local Minikube or an already funded environment with independently proven zero marginal cost. No plan or AWS operation was run.
- Files changed: `docs/aws-kubeadm-cost-gate.md`, `docs/PROJECT_CHECKLIST.md`, `docs/AI_SHARED_LOG.md`, `docs/agent-logs/codex-aws-kubeadm.md`.

### Entry 30 — correct regional rates from public AWS Price List API

- Agent name: codex-aws-kubeadm
- Task description: Reconcile the regional estimate using current exact eu-west-3 public catalog rates, record query outcomes, and clarify that no-credit account allowance remains unverified.
- Exact timestamp: 2026-12-06T22:44:11+02:00
- Action or command executed: Used only read-only `aws pricing get-products` / `aws pricing describe-services` calls against the public catalog in `us-east-1` API endpoint, filtering product location `EU (Paris)`; queried EC2 `t3.small`/`t3.large`, gp3, and `AWSELB` Application Load Balancer. Also queried AmazonVPC for the Paris NAT product. Recomputed 730-hour/30-day lower bound and updated `docs/aws-kubeadm-cost-gate.md`; ran `terraform fmt -check -recursive infra/terraform/kubeadm` and `git diff --check` on owned paths.
- Result: PASS — Price List returned `t3.small` $0.0236000000/Hr, `t3.large` $0.0944000000/Hr, gp3 $0.0928/GB-month, Paris ALB $0.02646/Hr and LCU $0.0084/LCU-Hr. The modeled always-on floor is $306.9698, rounded to $306.97/month: 1 small + 3 large EC2 ($223.964), 175 GiB gp3 ($16.24), one NAT hour rate ($36.50), 3 public IPv4 addresses ($10.95), and one ALB ($19.3158); assumes 0 NAT bytes and 0 ALB LCU. Static Terraform format and whitespace checks pass. No account resources, billing, or eligibility were queried; no plan/apply/provisioning.
- Error or problem encountered: The first shorthand AWS CLI filter with spaces failed `ParamValidation` (`Expected: '<singled quoted>'`); it was corrected to JSON filters and the product query passed. Public AmazonVPC Paris catalog query returned no NAT Gateway product, so NAT rates remain a provisional third-party rendering from AWS Price List data. The AWS account review already in the repository documents finite promotional credits (~$99.54) and no verified continuous no-credit allowance for this resource count; credits remain prohibited.
- Resolution or next action: Keep all cloud provisioning/planning blocked. The existing draft cannot meet strict $0 at list rates even before unmodeled variable charges; do not apply or spend credits. Continue only static work under the assigned cloud ownership.
- Files changed: `docs/aws-kubeadm-cost-gate.md`, `docs/PROJECT_CHECKLIST.md`, `docs/AI_SHARED_LOG.md`, `docs/agent-logs/codex-aws-kubeadm.md`.

### Entry 31 — gated Bastion access, EBS CSI identity, and Argo bootstrap

- Agent name: codex-aws-kubeadm
- Task description: Close safe infrastructure-owned AWS draft gaps with opt-in IAM, restricted short-lived Bastion access, Windows SSM connection helpers, and fail-closed Argo root sync; perform static-only checks.
- Exact timestamp: 2026-12-06T23:04:59+02:00
- Action or command executed: Read AGENTS/checklist/shared log and current cloud files; coordinated chart interfaces with codex-local-deployment. Added optional Terraform EBS CSI IRSA role with exact `system:serviceaccount:kube-system:ebs-csi-controller-sa` trust and AWS tag-scoped `AmazonEBSCSIDriverPolicyV2`; added optional unattached Bastion caller IAM policy, narrowed Bastion node-session targets by role tags, updated output/example defaults. Added `ansible/cloud/bastion-access.yml` with 1-hour token, namespaced observer/port-forward RBAC, no Secret reads, no workload writes, `no_log`, and root-only 0600 Bastion kubeconfig. Added PowerShell SSM shell/tunnel scripts. Wired `site.yml` root Application sync behind false-by-default enable/approval variables, external repo Secret field/URL checks, and source/revision placeholder substitution. Updated cloud docs/cost row. Ran `terraform fmt -recursive` plus `terraform fmt -check -recursive infra/terraform/kubeadm`; PyYAML parse/gate/RBAC checks; PowerShell AST parse for both scripts; scoped `git status`.
- Result: PASS — Terraform format check; cloud site/access YAML parsed; Argo bootstrap defaults were false and every repo/root task conditional on explicit opt-in, Secret validation tasks `no_log`; embedded RBAC parsed into 9 Kubernetes objects and contains no Secret permissions; both PowerShell scripts parse; scoped status shows only new cloud/docs paths. No playbook, AWS plan, provisioning, account read, or resource operation ran.
- Error or problem encountered: Initial PyYAML static harness used `safe_load_all` for a single list document, then a filter searched a non-matching RBAC filename; corrected harness passed. A later YAML parse found invalid quote boundaries in the URL assertion (`'REPLACE_WITH' not in ...`); quoted the full expression and reran successfully. These were validation-harness/config-syntax issues, not application/runtime evidence. Native Ansible syntax/runtime is still unverified due prior Windows Python 3.14 WinError 87/1 and WSL `E_FAIL`; no further WSL attempt.
- Resolution or next action: Keep every Terraform option disabled and all cloud stages blocked until the $306.97/month lower-bound / no-credit gate is resolved and the exact AWS operation approved. External kubeadm public OIDC issuer/provider + IRSA webhook, EBS CSI chart install, AWS caller policy attachment, SSM controller-to-host path, chart-side certificate/backup/ingress/Alertmanager configuration, and runtime checks remain external blockers. `AmazonEBSCSIDriverPolicyV2` filters to CSI-tagged volumes/snapshots but is not unique-cluster isolation when accounts share those tags; review account topology before use.
- Files changed: `infra/terraform/kubeadm/variables.tf`, `main.tf`, `outputs.tf`, `terraform.tfvars.example`, `ebs-csi-irsa.tf`, `bastion-operator.tf`; `ansible/cloud/site.yml`, `bastion-access.yml`, `README.md`, `scripts/Connect-RasBastion.ps1`, `scripts/Start-RasSsmPortForward.ps1`; `infra/terraform/kubeadm/README.md`; `docs/aws-kubeadm-cost-gate.md`, `docs/PROJECT_CHECKLIST.md`, `docs/AI_SHARED_LOG.md`, `docs/agent-logs/codex-aws-kubeadm.md`.


## Policy correction — 2026-12-07T11:36:48+02:00

The strict $0 actual-cost/no-credit-usage gate recorded in earlier entries was an incorrect instruction, superseded by the mandatory AWS Free Tier policy. Those entries remain as a historical record of the instructions and actions at that time; do not treat their strict-zero conclusions as current guidance. Covered Free Tier usage with nonzero public list price is permitted. Verify actual account/region eligibility, remaining allowance, and aggregate usage. Promotional credits are not Free Tier allowances.
