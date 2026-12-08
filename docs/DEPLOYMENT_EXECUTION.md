# RAS deployment execution board

Last updated: 2026-12-08T21:07:27+02:00

| Task ID | Description | Assigned agent | Status | Dependencies | Acceptance criteria | Test evidence | Started (ISO 8601) | Completed (ISO 8601) |
|---|---|---|---|---|---|---|---|---|
| T1 | Terraform and AWS infrastructure acceptance | tf_audit | BLOCKED | None | Authoritative persistent-state plan with only eligible, isolated changes | `terraform validate` PASS; eu-west-3 state bucket absent; EC2/RDS/ECR/S3 remaining allowance not verified; no plan/apply | 2026-12-08T19:55:00+02:00 | — |
| T2 | Backend deployment acceptance | backend_audit | BLOCKED | T1 | Ten APIs, shared database, migrations and auth operational in AWS | Prior CI Docker stack run 48119913873 PASS; no AWS host/RDS/ECR and no live API | 2026-12-08T19:55:00+02:00 | — |
| T3 | Implement and validate two manual GitHub Actions workflows | Codex | BLOCKED | T1, T2 | Deploy and teardown flows pass actual GitHub execution | YAML and 22 inline Bash scripts PASS; deploy run 48132059317 passed Go + PostgreSQL smoke and stopped at absent Terraform role; teardown run 48134219443 passed region guard and stopped at absent Terraform role | 2026-12-08T19:55:00+02:00 | — |
| T4 | Flutter production build and API integration | mobile_audit | BLOCKED | T2 | APK targets live API and is integration-tested | Local Flutter tests PASS (45); mobile repo has uncommitted changes; no live API URL/APK | 2026-12-08T19:55:00+02:00 | — |
| I1 | Integrate Terraform outputs, ECR/SSM deploy, mobile artifact, and reports | Codex | BLOCKED | T1–T4 | Explicit dependencies and immutable commit artifacts | Workflow wiring is present; no role, remote state, secrets, or live API exists to exercise integration | 2026-12-08T20:10:00+02:00 | — |
| V1 | Execute deploy workflow against eligible AWS environment | Codex | BLOCKED | I1 | Real provisioning and runtime smoke checks pass | Missing Terraform OIDC role, persistent state bucket, required Terraform secrets; account aggregate Free Tier headroom unverified | — | — |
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
