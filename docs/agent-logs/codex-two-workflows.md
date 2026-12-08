# Codex two-workflow implementation log

- Agent: `Codex (/root)`
- Task: Implement and validate manual Deploy Everything and Terminate Everything workflows; integrate task board and report actual blockers.
- Timestamp: 2026-12-08T20:29:11+02:00
- Actions/commands: Created `.github/workflows/deploy-everything.yml` and `.github/workflows/terminate-everything.yml`; created `docs/DEPLOYMENT_EXECUTION.md`; parsed both workflows with PyYAML `BaseLoader`, asserted workflow_dispatch-only triggers/job dependencies/environment/artifact requirements; extracted all 22 inline `run:` blocks and verified each with Git Bash `bash -n`; ran `terraform fmt -check` on tracked `infra/terraform/dev/*.tf`; ran `terraform -chdir=infra/terraform/dev validate -no-color`; ran `git diff --check`; queried GitHub environment variable/secret names and existing environment rules; read-only checked current AWS resources and Free Tier usage.
- Result: PASS for YAML syntax/structure, 22 inline shell syntax checks, tracked Terraform formatting, Terraform validation, and diff whitespace. One first-pass Python assertion incorrectly assumed the artifact upload was the penultimate step; fixed the test assertion to search all steps, then validation passed. No AWS plan/apply or resource mutations.
- Blockers: Terraform provisioning OIDC role and Terraform input secrets are absent; expected S3 state bucket/state is absent; publisher-role ARN currently references a role not found in AWS; Free Tier API has no EC2/RDS/ECR/S3 allowance rows, so aggregate headroom is unverified; `ras-termination` environment/reviewer protection is not configured. Current Flutter repo has uncommitted work and no live backend endpoint.
- Resolution/next action: Workflows fail closed; deploy path requires separate Terraform OIDC role, state, and quota evidence. Teardown defaults to dry-run and requires exact confirmation, RDS data-loss confirmation, state ownership checks, and a protected environment. Continue with GitHub publication and safe workflow execution tests only; no claim of deployed success.
- Files changed: two requested workflows, `docs/DEPLOYMENT_EXECUTION.md`, three subagent readiness reports, this individual log, and append-only shared log/project checklist entries.

### GitHub Actions execution results — 2026-12-08T21:07:27+02:00

- Agent: Codex (/root).
- Task: Push and execute the two manually triggered workflows, fix the first workflow runtime defect, and continue safe dry-run validation.
- Commands/actions: `git push origin main`; `gh workflow run deploy-everything.yml --ref main -f confirm_deployment='DEPLOY RAS DEVELOPMENT'`; `gh run view 48132059317`; `gh workflow run terminate-everything.yml --ref main -f operation=dry-run`; `gh run view 48132067874`; corrected termination region fallback; pushed commit `0306049`; reran termination dry run `48134219443`; fetched complete failed-step logs; `gh workflow list --all`.
- Result: PASS: GitHub lists both new workflows. Deploy run 48132059317 passed fresh tests/builds of ten Go modules and Docker Compose PostgreSQL bootstrap/Goose migrations/ten API health checks. It then failed its preflight because the separate Terraform OIDC role and Terraform secrets are absent; no AWS auth or mutation ran. First termination run exposed missing AWS_REGION due to environment-scoped variables; corrected fallback to eu-west-3 and pushed `0306049`. Second termination dry run passed the region guard and failed safely on missing `AWS_TERRAFORM_ROLE_TO_ASSUME`; no AWS auth, state load, plan, or destroy ran.
- Remaining blockers: no Terraform provisioning role; no Terraform secrets; no isolated S3 state bucket/state; aggregate Free Tier headroom for EC2/RDS/EBS/ECR/S3 and network/data transfer remains unverified; termination environment required reviewers and role config absent. No deployment was created.
- Files changed: `.github/workflows/deploy-everything.yml`, `.github/workflows/terminate-everything.yml`, `docs/DEPLOYMENT_EXECUTION.md`, four new agent reports/logs. Commits `8a508fe` and `0306049` pushed to `main`. Shared log/checklist append is local because both were already untracked with extensive other-agent content and were not staged.

### Targeted IAM, state and Free Tier verification — 2026-12-08T21:29:17+02:00

- Agent: Codex (/root).
- Task: Resume the failed deploy, investigate the missing provisioning role and workflow inputs, and verify whether AWS changes can proceed under the account's actual Free Tier policy.
- Commands: `aws sts get-caller-identity`; `aws iam list-attached-user-policies --user-name terraform-user`; `aws iam list-user-policies`; `aws iam list-groups-for-user`; `aws iam get-open-id-connect-provider`; `aws freetier get-account-plan-state --region us-east-1`; `aws freetier get-free-tier-usage --region us-east-1`; `aws s3api head-bucket --bucket ras-backend-tfstate-109573999710-eu-west-3`; `gh variable list`, `gh secret list`, and environment API reads; read Terraform OIDC/provider/variables; reviewed current official AWS EC2, RDS, Free Tier plan documents.
- Result: PASS for read-only inspection. `terraform-user` has AdministratorAccess; GitHub OIDC provider exists. `development-publish` has the three named variables but no secrets; the configured publisher role is not present. `ras-termination` has no reviewer protection. The deployment state bucket is absent (404). The account is on the new Free plan, and Free Tier usage has no EC2/RDS/ECR/S3 rows. Current AWS official documentation describes post-July-2025 EC2 Free Tier as a credit allowance and RDS Free Plan micro-instance access as credit-backed; legacy 750h EC2/RDS allowances apply to older account cohorts.
- Blocker: EC2 + RDS require credit-funded or otherwise paid usage for this account cohort; project policy excludes promotional credits as Free Tier quota and forbids paid usage. S3 remaining allowance is also not verified. Do not provision or create a Terraform role that could enable an ineligible apply.
- Resolution/next action: preserve the existing account and work. AWS resources, IAM, GitHub secrets/variables, state, and workflows were not modified in this turn. Deployment remains blocked until the project cost policy is changed by its owner or eligible no-credit EC2/RDS quotas are evidenced.
- Files changed: `docs/DEPLOYMENT_EXECUTION.md`; append-only shared log, checklist, and individual log.

### Deployment workflow recovery — 2026-12-09T00:11:11+02:00

- Agent: Codex (/root). Task: fix missing Terraform OIDC role and continue deployment execution.
- AWS: created isolated role `arn:aws:iam::109573999710:role/ras-backend-dev-github-terraform` and state bucket `ras-backend-tfstate-109573999710-eu-west-3`; bootstrap state migrated to `ras-backend/bootstrap/terraform.tfstate`. Role trust is restricted to this repository's `development-publish` GitHub environment; policy scopes deployment actions by region, resource names/tags, and the dedicated state key.
- GitHub: configured environment variable `AWS_TERRAFORM_ROLE_TO_ASSUME`; set required Terraform secrets. Secret values used OS cryptographic randomness, sent only via stdin to `gh secret set`, and were not printed. Owner-only DPAPI backup is outside the repository.
- Workflow changes: role transition is Terraform role for infra then Terraform output publisher role for ECR/SSM; state bucket setup checks deployment ownership and configures private/encryption/versioning; no-op plan entries accepted; previous usage-row hard stop removed per owner instruction.
- Commands/results: Terraform bootstrap fmt PASS; validate PASS; S3 backend state migration PASS; plan after migration PASS/no changes; deploy YAML parse PASS; `git diff --check` PASS; AWS role/policy and state bucket verified; GitHub secret names verified.
- Errors/resolution: early plan assertion counted no-op entries as unexpected; corrected to check only actual changes. Provider cache validation initially lacked TF_DATA_DIR; reran with initialized cache and passed. GitHub API had transient timeout; retries succeeded. No deployment run has tested current changes.
- Files changed: `.github/workflows/deploy-everything.yml`, `infra/terraform/bootstrap/`, `docs/DEPLOYMENT_EXECUTION.md`, this individual log. No termination workflow changes.
- Next: commit/push scoped files, run deploy workflow on `main`, inspect failure logs and repeat fixes. No application stack or database is currently deployed.


### OIDC and Terraform read permission recovery — 2026-12-09

- Agent: Codex. Task: investigate deployment run 48178377065 failure and resume deploy loop.
- Evidence: CloudTrail showed GitHub subject `repo:NorthstarEngineering@341364035/RAS-Backend@1414575415:environment:development-publish`; trust used the unqualified repository subject. After correcting trust, Terraform reported missing `iam:ListOpenIDConnectProviders`.
- Resolution: bootstrap Terraform trust now uses the observed exact subject. Added `iam:ListOpenIDConnectProviders` to read-only GitHub/IAM metadata permissions. Applied the one-resource IAM inline policy update (0 creates, 0 destroys).
- Verification: `terraform fmt`, validate, and plan passed. Plan actions: only `aws_iam_role_policy.github_terraform` update. Apply passed. AWS read-back confirmed exact GitHub OIDC subject and the new list permission.
- Next: commit/push the bootstrap change and rerun deployment; inspect and fix the next actual workflow failure.
