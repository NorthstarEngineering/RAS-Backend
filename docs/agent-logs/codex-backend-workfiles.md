# Codex backend workfile and Free Tier log

## Entry — 2026-12-07T23:54:09+02:00

- Agent name: Codex (`/root`)
- Task: Finish safe backend deployment workfiles and report whether the Terraform AWS resources are Free Tier covered.
- Exact timestamp: 2026-12-07T23:54:09+02:00
- Actions/commands executed: Read current `AGENTS.md`, project checklist/shared log and deployment files; edited Terraform interlock/descriptions, Ansible gates and Argo public repo bootstrap, Helm documentation and Terraform Free Tier matrix; added Linux Ansible `--syntax-check` step to the GitHub validation workflow. Ran Terraform fmt/validate, Helm lint/template for five charts, Python YAML parse for Ansible/workflows/plain manifests, grep for obsolete approval strings, and `git status`.
- Result: PASS — Terraform formatting and validation, five Helm lint/template checks, plain YAML parse, stale exact-approval wording scan. FAIL — Windows Ansible syntax command fails before playbook parsing with Python 3.14 `OSError: [WinError 87] The parameter is incorrect`; Linux check in workflow has not run.
- Free Tier result: **NO, not all Terraform-backed deployment services/resources are verified Free Tier covered for this account.** Base VPC/IAM metadata has no direct hourly charge; required EC2/EBS runtime and NAT/EIP/ECR plus optional ALB/public IP have no verified account allowance. PostgreSQL is currently an in-cluster StatefulSet using an EBS PVC, not Terraform RDS, and EBS coverage is unverified. See Terraform README matrix.
- Error/problem: Current CI only tests/builds and validates; it does not provision, publish or deploy. Terraform runtime toggles are disabled by default; image registry/tag placeholders remain. The new deployment files are locally untracked and not in GitHub yet. No runtime AWS deployment is possible to claim.
- Resolution/next action: Preserve existing resources. Do not enable/provision unverified AWS resources. A fully runnable deployment pipeline remains blocked by missing verified Free Tier coverage and deployment publishing/host configuration. No AWS plan/apply, GitHub push, image publish, or resource mutation occurred.
- Files changed: `.github/workflows/aws-cloud-build-manual.yml`; `ansible/cloud/site.yml`, `ansible/cloud/bastion-access.yml`, `ansible/cloud/README.md`; `infra/terraform/kubeadm/variables.tf`, `terraform.tfvars.example`, `README.md`, `outputs.tf`; `deploy/helm/cloud/argocd/application.yaml`, `argocd/applications/values.yaml`, `argocd/README.md`, `README.md`; `docs/aws-kubeadm-cost-gate.md`, `docs/AI_SHARED_LOG.md`, `docs/PROJECT_CHECKLIST.md`, and this individual log.

### Follow-up validation — 2026-12-07T23:54:48+02:00

- Agent: Codex (`/root`); action: re-parse the final edited deployment YAML after adding Linux Ansible syntax-check commands.
- Command: Python/PyYAML `safe_load_all` over `.github/workflows/aws-cloud-build-manual.yml`, both cloud Ansible playbooks, and both Argo root repository YAML files; repeated stale approval/placeholder scan.
- Result: PASS. All five YAML files parse, and the targeted obsolete-approval scan is clean.
- Problem/resolution: None. This is static validation only; no AWS plan, apply, or deployment.
- Files changed: none by the validation command.

## Manual GitHub backend deployment workfiles — 2026-12-08T18:43:50+02:00

- Agent: Codex (/root)
- Task: Harden the existing Terraform and manual GitHub Actions workflow for the ten-service backend; classify Terraform resources against current Free Tier offers.
- Commands/actions: Read AGENTS.md, Terraform dev root/modules, workflow, existing reports and Git state; fixed the duplicate OIDC StringEquals object, changed ECR orce_delete to false, added required resource tags, and added uncached Go test/build steps for all ten services before AWS authentication/image publishing. Documented the workflow's manual trigger and required GitHub environment variables in the dev Terraform README.
- Result: Terraform dev and kubeadm alidate PASS before final log-only changes; the workflow remains a backend publish/deploy job and does not provision Terraform. A separate local-state simulation previously produced a fresh plan with 78 creates and no changes/deletes, but the configured S3 state bucket is absent, so it is not a remote-state deployment plan.
- Free Tier result: 	3.micro is marked eligible in u-west-3; PostgreSQL db.t4g.micro is included in the current Free Plan RDS offer. These are time/credit-limited Free Plan offers, not an indefinite no-charge guarantee. The instance also needs EBS and a public IPv4; RDS needs storage; ECR private storage is limited and the account already stores about 120.95 MiB across its existing repository. Current account-specific aggregate remaining allowances for the whole set are not confirmed; do not describe the whole Terraform stack as guaranteed Free Tier covered. VPC/IAM/SSM Standard and security-group metadata do not add hourly service fees. API Gateway/Lambda are Free Plan eligible within the active offer limits.
- Problems/blockers: Terraform S3 backend bucket is absent; the GitHub OIDC publisher role is absent; GitHub environment variables are not configured. The current account already has an active ALB that must be preserved, so its usage also consumes aggregate Free Plan capacity. ECR offer period/headroom versus the actual new image sizes is not proven. No remote Terraform plan, AWS mutation, deployment, image publish, commit or push was performed.
- Next action: After the user publishes these workfiles, ensure the Terraform state bucket and GitHub OIDC environment/role are provisioned and configured through the reviewed setup; then trigger the manual workflow on main.
- Files changed this turn: .github/workflows/deploy-development.yml, infra/terraform/dev/github-oidc.tf, infra/terraform/dev/main.tf, infra/terraform/dev/README.md, and this log plus the shared log/checklist/Free Tier audit.

### Final Terraform/workflow verification — 2026-12-08T18:43:50+02:00

- Agent: Codex (/root); task: validate the finished backend deployment files and inspect the proposed development stack.
- Commands: 	erraform fmt on the changed Terraform sources; 	erraform -chdir=infra/terraform/dev validate -no-color; 	erraform -chdir=infra/terraform/kubeadm validate -no-color; isolated temp-copy 	erraform init -backend=false -reconfigure, alidate, plan -refresh=false, and show -json; PyYAML workflow parse/trigger/order check; git diff --check; PowerShell AST parse for scripts/aws-dev.ps1.
- Result: PASS — Terraform source validation, isolated plan, workflow parse/trigger and step ordering, script parse, and whitespace check. Isolated plan: 78 creates, 0 updates, 0 deletes, 0 replacements. Plan used an empty temporary local state with generated placeholder secrets; it is not safe to apply or a substitute for the missing remote-state plan.
- Remote state: FAIL — direct init used stale cached u-west-1 bucket and received NoSuchBucket. scripts/aws-dev.ps1 calculates the deployment bucket for selected region; both backend init calls now use -reconfigure so stale local backend metadata cannot override it. The u-west-3 bucket must still be created by the lifecycle bootstrap.
- Workflow status: manual-only backend publish/deploy workflow; Go test/build runs before AWS auth, then ECR push, SSM migration/deployment and health checks. It does not provision Terraform. Required GitHub environment variables are documented in infra/terraform/dev/README.md.
- Files changed this turn: .github/workflows/deploy-development.yml; infra/terraform/dev/github-oidc.tf; infra/terraform/dev/main.tf; infra/terraform/dev/README.md; infra/terraform/modules/application/main.tf; scripts/aws-dev.ps1; this log and shared status documents.
- No AWS resources were created/changed; no Git commit or push occurred.

### Timestamped final verification — 2026-12-08T19:09:46+02:00

- Agent: Codex (/root)
- Task: Verify final Terraform/workflow/source formatting and record the actual backend-state limitation.
- Commands: PowerShell AST parser for scripts/aws-dev.ps1; Terraform mt -check on the three changed .tf files; Terraform alidate for infra/terraform/dev and infra/terraform/kubeadm; PyYAML BaseLoader assertion that the workflow trigger is only workflow_dispatch and that all-ten Go tests/build are before AWS credential configuration; git diff --check.
- Result: PASS for each check. Only existing Git line-ending warnings were emitted by diff check.
- Blocker: No remote Terraform plan was possible. 	erraform init -input=false -lockfile=readonly fails with NoSuchBucket for cached as-backend-tfstate-109573999710-eu-west-1; source lifecycle script now reconfigures to its target-region bucket, but that bucket is not yet present. The isolated plan (78 creates, no updates/deletes/replacements) was temporary/local-state diagnostic only.
- Files affected by this final validation: none; prior implementation changes remain as recorded above. No AWS changes, commit, or push.

## GitHub CI smoke recovery and Free Tier handoff — 2026-12-08T19:41:00+02:00

- Agent: Codex (/root)
- Task: Publish backend/deployment workfiles, verify the triggered CI, fix the observed runtime integration defect, and classify Terraform resources.
- Actions: Pushed commits e6a018 (backend API/deployment workflow) and 895466 (compose JWT environment fix) to main. Read-only inspected CI job logs. The first Docker stack smoke failed because Cost, Sales, Transfer and Reports did not receive JWT_SECRET; added it to each Compose service. Re-ran the main-branch smoke.
- Results: PASS — GitHub Docker stack validation run 48119913873 built all ten API containers, ran Goose migration and role bootstrap against disposable PostgreSQL, and all ten API health endpoints returned successfully. go test/build/vet/format jobs and API contract, migration, Terraform/authorizer validation workflows also passed on the first pushed commit. The first Docker smoke (48116911373) failed due to missing JWT env; the fix is committed and second smoke passed. On push, ECR publish/deploy jobs were skipped by their manual-dispatch condition. No AWS resources, ECR images or remote database were changed.
- Terraform validation: 	erraform fmt -check on edited Terraform, 	erraform validate dev and kubeadm roots, manual-only workflow YAML/order assertion, PowerShell AST parse, and git diff --check passed. Temporary local-state plan: 78 creates, zero updates/deletes/replacements; not the configured remote-state plan. Real backend init still fails because stale cached state refers to missing u-west-1 bucket; selected-region S3 bucket for u-west-3 is not present.
- Free Tier answer: EC2 	3.micro and PostgreSQL RDS db.t4g.micro are listed in applicable AWS Free Plan offers. This does not certify the aggregate stack: account remaining allowances, ECR offer period/image footprint, storage, IPv4 and usage across existing resources are not fully confirmed. ECR has a 500 MB/month new-customer offer and the account already uses about 120.95 MiB. Do not report the full Terraform deployment as guaranteed Free Tier-covered.
- GitHub deployment workflow: Deploy AWS development stack is visible at https://github.com/NorthstarEngineering/RAS-Backend/actions/workflows/deploy-development.yml and is manual-only. It performs Go tests/builds, image publish, SSM migration/deployment and public health checks; it does not provision Terraform. Requires infrastructure/host/role and development-publish variables before a run.
- Files changed/pushed: .gitignore, AGENTS.md, .github/workflows/deploy-development.yml, docs/AI_FRONTEND_BACKEND_SYNC.md, infra/terraform/dev/{README.md,github-oidc.tf,main.tf}, infra/terraform/modules/application/main.tf, scripts/aws-dev.ps1, backend service source/test/API contract files (55 service files), and deploy/docker-compose.yml.
- Remaining: No Terraform apply, AWS deployment, ECR publish, GitHub manual deploy, or live AWS API test. Existing dirty kubeadm/Ansible/Helm work remains uncommitted and preserved.

### Read-only GitHub/AWS handoff check — 2026-12-08T19:44:41+02:00

- Agent: Codex (/root)
- Task: Check the actual prerequisites for the manual GitHub backend workflow without provisioning.
- Actions: gh variable list --env development-publish; read-only ws sts get-caller-identity, EC2 instance query, RDS DB query, IAM role query, ECR repository query, and S3 state bucket head-bucket in u-west-3.
- Result: GitHub environment variables exist (AWS_REGION, API_GATEWAY_BASE_URL, AWS_ROLE_TO_ASSUME) but are stale: AWS read-only queries return no as-backend-dev-app-host, no as-backend-dev RDS instance, no as-* ECR repositories, no as-backend-dev-github-ecr-publish IAM role, and no expected eu-west-3 state bucket. Therefore the manual workflow is visible but cannot run successfully until infrastructure is provisioned and the environment values are refreshed. No AWS resources were changed.
