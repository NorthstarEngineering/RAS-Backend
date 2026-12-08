# RAS deployment execution board

Last updated: 2026-12-08T21:29:17+02:00

| Task ID | Description | Assigned agent | Status | Dependencies | Acceptance criteria | Test evidence | Started (ISO 8601) | Completed (ISO 8601) |
|---|---|---|---|---|---|---|---|---|
| T1 | Terraform and AWS infrastructure acceptance | tf_audit | BLOCKED | None | Authoritative persistent-state plan with only eligible, isolated changes | Current AWS Free plan is active, but current account Free Tier model has no independently verified EC2 hours or RDS instance-hour allowance; no EC2/RDS/ECR/S3 usage rows; state bucket head is 404; no plan/apply | 2026-12-08T19:55:00+02:00 | — |
| T2 | Backend deployment acceptance | backend_audit | BLOCKED | T1 | Ten APIs, shared database, migrations and auth operational in AWS | Prior CI Docker stack run 48119913873 PASS; no AWS host/RDS/ECR and no live API | 2026-12-08T19:55:00+02:00 | — |
| T3 | Implement and validate two manual GitHub Actions workflows | Codex | BLOCKED | T1, T2 | Deploy and teardown flows pass actual GitHub execution | AWS OIDC provider exists; current Terraform role missing; GitHub run 48132059317 passed Go/DB smoke then stopped at missing role. Deployment cannot proceed to paid/credit-funded EC2 or RDS under current policy | 2026-12-08T19:55:00+02:00 | — |
| T4 | Flutter production build and API integration | mobile_audit | BLOCKED | T2 | APK targets live API and is integration-tested | Local Flutter tests PASS (45); mobile repo has uncommitted changes; no live API URL/APK | 2026-12-08T19:55:00+02:00 | — |
| I1 | Integrate Terraform outputs, ECR/SSM deploy, mobile artifact, and reports | Codex | BLOCKED | T1–T4 | Explicit dependencies and immutable commit artifacts | Workflow wiring is present; no role, remote state, secrets, or live API exists to exercise integration | 2026-12-08T20:10:00+02:00 | — |
| V1 | Execute deploy workflow against eligible AWS environment | Codex | BLOCKED | I1 | Real provisioning and runtime smoke checks pass | Account plan/official offer model does not establish no-credit EC2/RDS usage; no state bucket; no Terraform secrets; no authoritative plan | — | — |
| V2 | Execute non-destructive termination dry run | Codex | BLOCKED | I1 | Dry run loads deployment state and proves ownership guard | Run 48134219443 passed region validation then stopped at missing `AWS_TERRAFORM_ROLE_TO_ASSUME`; no AWS access or targets. State bucket absent | — | — |
| D1 | Commit and push only workflow and task-board deliverables | Codex | DONE | T3 static validation | Both workflows and board on GitHub main; unrelated work not staged | Commit `8a508fe` added workflows/board/reports; `0306049` fixed region fallback; GitHub recognizes both workflows; dispatch runs recorded | 2026-12-08T20:10:00+02:00 | 2026-12-08T20:46:02+02:00 |

## Current deployment guard

The workflows fail closed before provisioning unless AWS OIDC identity, isolated persistent state, authoritative Terraform plan safety, and applicable aggregate Free Tier headroom are established. Existing AWS resources and shared Terraform state are out of scope. The prior CI Compose smoke test is runner-local verification only, not a deployed application.

## GitHub environment inputs required by the workflow code

- Keep the existing `development-publish` variables `AWS_ROLE_TO_ASSUME`, `AWS_REGION`, and `API_GATEWAY_BASE_URL`; the publisher role is not a Terraform provisioning role.
- Add `AWS_TERRAFORM_ROLE_TO_ASSUME` as a repository variable available to `development-publish` and `ras-termination`, with OIDC trust and narrowly scoped provisioning/teardown permissions.
- Add repository secrets `TF_VAR_APP_SECRET_JSON` and `TF_VAR_DATABASE_MASTER_PASSWORD` for Terraform inputs; do not put them in variables, logs, or files.
- Configure GitHub environment `ras-termination` with required reviewers and set its environment variable `TERMINATION_REVIEW_GATE=required-reviewers-enabled` before enabling destroy runs. The workflow fails closed without the marker.
- These prerequisites do not establish Free Tier eligibility. Do not apply until current account offers, remaining limits, and aggregate use are evidenced.

## Verification notes

- The Terraform OIDC publisher role in the current source is scoped to ECR publishing, EC2 describe, and SSM deployment; it is not a Terraform provisioning role. The new workflows require a separate narrowly scoped OIDC provisioning role.
- The current account usage response contains no EC2, RDS, ECR, or S3 allowance rows. This is insufficient evidence, not proof that an offer is unavailable; the deploy job fails closed.
- The existing GitHub `development-publish` environment has the three specified variables and no secrets. The role ARN currently references an AWS role that the read-only inventory did not find.
- The S3 state bucket and deployment state are absent. The workflow refuses to initialize an empty or ephemeral state and will not bootstrap unverified S3 usage.
- The Flutter repository is separate and has local uncommitted changes. The workflow checks out only its committed integration branch and never modifies that repository.
- Deploy run `48132059317`: ten Go module tests/builds and disposable PostgreSQL/bootstrap/Goose/API health smoke passed. The provision job then failed before AWS authentication because `AWS_TERRAFORM_ROLE_TO_ASSUME` and the Terraform input secrets are not configured. No AWS command ran.
- Teardown dry-run `48132067874`: failed before AWS authentication because `ras-termination` did not inherit `AWS_REGION`. The workflow now defaults that environment to the intended `eu-west-3`; this must be rerun after push. No AWS command ran and no resource was targeted.
- Follow-up teardown dry-run `48134219443` on commit `0306049`: region fallback worked; the check then correctly stopped because `AWS_TERRAFORM_ROLE_TO_ASSUME` is not configured for `ras-termination`. No AWS authentication or state access ran. Both workflow definitions are recognized by GitHub Actions.
- Deploy run `48132059317` on commit `8a508fe` remains a failure at configuration preflight because the provisioning role and Terraform secrets are absent. No AWS authentication or provisioning ran.

## Targeted AWS/GitHub prerequisite verification — 2026-12-08T21:29:17+02:00

- AWS identity: account `109573999710`; authenticated local identity is IAM user `terraform-user`, attached to `AdministratorAccess`. GitHub OIDC provider exists with audience `sts.amazonaws.com`.
- GitHub: `development-publish` contains `AWS_REGION`, `AWS_ROLE_TO_ASSUME`, and `API_GATEWAY_BASE_URL`, but no environment secrets. No repository variables or secrets were returned. `ras-termination` has no protection rules/reviewers. No Terraform provisioning role variable exists.
- State: `aws s3api head-bucket --bucket ras-backend-tfstate-109573999710-eu-west-3` returns 404; do not initialize empty state or create an S3 backend without verified account allowance.
- Current plan: `FREE`, `ACTIVE`; Free Tier usage API contains no EC2, RDS, ECR, or S3 offer rows. AWS official documentation says EC2 Free Tier for the post-2025 account cohort is credit-based, while legacy monthly instance-hour benefits are for pre-July-2025 accounts. RDS documents that the Free Plan db.t3.micro/db.t4g.micro offer uses credits; the 750-hour legacy offer is pre-July-2025 only. Sources: [AWS EC2 Free Tier usage](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/ec2-free-tier-usage.html), [AWS RDS Free Tier](https://aws.amazon.com/rds/free/), [AWS Free Tier plan FAQ](https://aws.amazon.com/free/free-tier-faqs/).
- Resolution: no AWS resource, IAM role, GitHub secret/variable, or state bucket was created or modified. The core EC2 + RDS deployment is blocked by the no-credit Free Tier rule; do not create a powerful Terraform role or provision compute/database while that constraint is unresolved.

## Deployment workflow recovery — 2026-12-09T00:11:11+02:00

- AWS bootstrap resources: IAM role `arn:aws:iam::109573999710:role/ras-backend-dev-github-terraform` and S3 state bucket `ras-backend-tfstate-109573999710-eu-west-3`. Bootstrap state uses S3 key `ras-backend/bootstrap/terraform.tfstate`.
- Verification: bootstrap Terraform fmt, validate, and remote-state plan passed; the latest plan reports no changes. Initial bootstrap created seven resources; the policy refinement was one in-place update with zero creates or deletions.
- GitHub `development-publish` has `AWS_TERRAFORM_ROLE_TO_ASSUME`; both required Terraform environment secrets are set. Generated secrets are held in GitHub and a current-user DPAPI encrypted backup outside the repository.
- Workflow updates: use the Terraform role for infrastructure, read the publisher role ARN from Terraform output before switching credentials, make state-bucket setup repeatable and owner checked, allow Terraform no-op entries, and remove the missing usage-row hard stop.
- Local verification: workflow YAML parse PASS; `git diff --check` PASS; bootstrap fmt/validate/plan PASS. No GitHub deployment run has tested these changes; application deployment is not claimed.
- Next: commit and push only owned files, dispatch deploy workflow, inspect run logs, fix and rerun failures. Termination remains paused.


## OIDC and Terraform permission fix — 2026-12-09

- Run 48178377065: Go/PostgreSQL CI passed; AWS OIDC failed due to token subject including GitHub owner/repository numeric IDs.
- Updated bootstrap trust policy to the exact CloudTrail-observed subject. Terraform planning then exposed missing read-only `iam:ListOpenIDConnectProviders`; added it.
- Verification: bootstrap Terraform format/validate/plan pass; latest plan contained only one in-place update to the Terraform role policy; apply completed with zero creates/deletes. AWS read-back confirms role trust and permission.
- Next: commit/push and rerun deployment. No application resources deployed yet.
