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

## Latest execution state — 2026-12-09T00:03:34Z

| Task ID | Current status | Latest evidence | Next action / blocker |
|---|---|---|---|
| T1 | BLOCKED | IAM permissions corrected in commit `80dfc71`; bootstrap Terraform fmt/validate/plan passed and policy apply changed one IAM policy only. Deployment run `48186458379` reached the authoritative plan and failed closed because two SSM parameters were tainted. Remote dev state currently contains VPC, internet gateway, 12 empty ECR repositories/lifecycle policies, deployment IAM roles, and two SSM parameters; no EC2 instance or RDS database appears in the state. | Cost policy requires actual eligible usage/remaining quota. Prior account evidence did not verify EC2/RDS usage allowance. Do not run the apply until the allowance is established. |
| T2 | BLOCKED | `backend-tests-only` run `48190041109` passed all ten Go tests/builds and PostgreSQL bootstrap, Goose migrations, and API health smoke for exact commit `1048dc2419960306cf16698ce762da61b26a60a6`. Its backend proof artifact was downloaded and verified. | No live AWS APIs, database, or frontend integration until eligible compute/database can be provisioned. |
| T3 | IN_PROGRESS | Commit `d3038c0` added `backend-tests-only`, `deploy-only`, and `full-deploy`, conditional jobs, exact-SHA GitHub job-result verification, and a proof artifact. Commit `1048dc2` added guarded taint reconciliation. `deploy-only` run `48191601988` verified the exact-SHA test proof and skipped tests, then stopped at the expected invalid confirmation before AWS access. | Run deploy-only only after the cost gate permits the planned resources; then fix deploy failures using failed-job reruns. |
| T4 | BLOCKED | No deployed endpoint; no Android APK built against a live API. | Depends on successful deployment. |
| V1 | BLOCKED | Full-deploy run `48186458379` passed Go and database smoke, then the plan guard rejected two tainted SSM replacements. The recovery code is pushed but has not run in deployment mode. | No Terraform apply until actual Free Tier capacity is established. |
| V2 | NOT_STARTED | No deployment has passed live verification. | Do not create or run termination workflow before V1 passes. |


## Deployment resumption — 2026-12-09T06:46:10+02:00
- Task ID: V1-WF-TAINT-CMD | Owner: Codex | Status: DONE | Dependency: none | Start: 2026-12-09T06:35:00+02:00 | Complete: 2026-12-09T06:46:10+02:00
  - Fixed Terraform 1.16 recovery command from 	erraform state untaint to 	erraform untaint in .github/workflows/deploy-everything.yml.
  - Validation: git diff --cached --check PASS; commit 680293fd1b65d46cd98f9ca380943a83cd08024 pushed to main.
- Task ID: V1-TEST-PROOF | Owner: Codex | Status: IN_PROGRESS | Dependency: workflow fix | Start: 2026-12-09T06:42:32+02:00
  - GitHub run 48230504636 for exact SHA 680293fd1b65d46cd98f9ca380943a83cd08024: Go tests/builds for ten modules PASS; PostgreSQL/bootstrap/Goose/API smoke step IN_PROGRESS.
  - Run URL: https://github.com/NorthstarEngineering/RAS-Backend/actions/runs/48230504636
- Free Tier evidence refreshed for this next deployment operation: account 109573999710, plan FREE/ACTIVE, remaining account plan credits USD 97.381124, expiry 2027-02-02T15:16:41Z; EC2 	3.micro is marked FreeTierEligible in u-west-3; PostgreSQL db.t4g.micro engine 16.15/Gp2 option is available in Paris. AWS Free Tier service catalog includes EC2, EBS, ECR, RDS, VPC, S3, Lambda, API Gateway, and SSM. This deploy/terminate session will not upgrade the plan; terminate only after full deployment verification.
- Next: finish the exact-SHA backend proof; dispatch deploy-only with required confirmation; inspect run logs, fix and rerun failed deployment jobs. Do not start termination until all runtime acceptance checks and Android artifact pass.

## Backend proof complete; AWS deployment running — 2026-12-09T06:53:30+02:00
- Task ID: V1-TEST-PROOF | Status: DONE | Completion: 2026-12-09T06:53:30+02:00. Run 48230504636 succeeded for SHA 680293fd1b65d46cd98f9ca380943a83cd08024; all ten Go modules tested/built and disposable PostgreSQL bootstrap, Goose migrations, and API health smoke passed. Proof artifact ackend-test-proof-f680293fd1b65d46cd98f9ca380943a83cd08024 uploaded.
- Task ID: V1-DEPLOY | Status: IN_PROGRESS | Start: 2026-12-09T06:52:00+02:00 | Dependency: V1-TEST-PROOF. Deploy-only run 48231789253 is in progress on the same SHA. Exact commit proof, deploy confirmation, OIDC, account/region, and persistent state bucket steps passed. Terraform format/init/validate/authoritative plan and guarded SSM recovery are in progress.
- Run URL: https://github.com/NorthstarEngineering/RAS-Backend/actions/runs/48231789253
- Free Plan state remains verified: active account plan, USD 97.381124 balance at last query, expiry 2027-02-02; only Free Tier-listed AWS services are in this deployment root; EC2 t3.micro marked eligible in eu-west-3; RDS PostgreSQL db.t4g.micro, 16.15, gp2 is orderable in eu-west-3. The workflow has not yet reached apply.
- Next: inspect authoritative plan/apply and continue until the actual public health and JWT checks complete; then APK job; termination only after those succeed.

## Apply retry: RunInstances authorization fix — 2026-12-09T06:13:30Z

- Task ID: V1-DEPLOY-IAM-4 | Owner: Codex | Status: IN_PROGRESS | Dependency: deploy-only run 48241388979.
- Latest failed run: `48241388979`, commit `e6156b7e093e8146591d4d6aea66444767c65e9e`; apply denied `ec2:RunInstances` on the network-interface resource. Decoded authorization context had VPC and region but no `ec2:InstanceType`, so the network-interface policy statement never matched.
- Fix: removed the unavailable `ec2:InstanceType` condition from only that statement. Region and VPC ARN restrictions remain. Bootstrap Terraform fmt/validate passed; remote plan showed one in-place update to the deployment EC2 policy and zero creates/deletes. Applied that plan; AWS IAM simulator now returns `allowed` for RunInstances on a network-interface ARN in the RAS VPC.
- Next: commit/push the IAM correction, then rerun `deploy-only` for the new SHA after its exact-SHA backend proof exists. Do not terminate or replace partial state.

- Task ID: V1-TEST-PROOF-457B1EF | Status: DONE | Completed: 2026-12-09T06:22:37Z. GitHub run `48242205596` passed all ten Go test/builds and PostgreSQL bootstrap, Goose migrations, and API health smoke for exact SHA `457b1efb1d16259eafe025c26de7d5423f943f04`; proof artifact uploaded.
- Task ID: V1-DEPLOY-457B1EF | Status: IN_PROGRESS | Started: 2026-12-09T06:23:01Z. Deploy-only run `48243308373` accepted the matching proof and skipped backend tests. OIDC/account/region/state checks and Terraform format/init/validate/taint-recovery passed; authoritative plan is running. GitHub API log polling is temporarily timing out; retrying.
- Task ID: V1-DEPLOY-457B1EF | Status: FAILED | Completed: 2026-12-09T06:23:55Z. Run `48243308373` failed at EC2 apply because `ec2:InstanceType` was missing for the security-group authorization resource, as it is not an available condition for that resource type.
- Task ID: V1-DEPLOY-IAM-5 | Status: DONE | Completed: 2026-12-09T06:29:32Z. Split RunInstances permission by resource type: instance type restriction stays on instance ARN; subnet/SG use deployment tags; volume is restricted to tagged gp3 at 8 GiB; image remains canonical Ubuntu owner. Application root volume and tags are explicitly set to match. Bootstrap Terraform fmt/validate/plan passed, plan updated one deployment IAM policy only, apply changed 1/no create/delete, and a fresh plan returned no changes. Commit `8ee5e27067c8956bfc0b9f6bdb80163aa5a1e23d` pushed.
- Task ID: V1-TEST-PROOF-8EE5E27 | Status: IN_PROGRESS | Start: 2026-12-09T06:29:32Z. Run backend-tests-only for the exact new SHA before deploy-only retry.
- Task ID: V1-TEST-PROOF-8EE5E27 | Status: DONE | Completed: 2026-12-09T06:39:52Z. Run `48244226025` passed ten Go tests/builds and disposable PostgreSQL/bootstrap/Goose/API smoke for exact SHA `8ee5e27067c8956bfc0b9f6bdb80163aa5a1e23d`; artifact uploaded.
- Task ID: V1-TEST-PROOF-EE04C01 | Status: IN_PROGRESS | Start: 2026-12-09T06:40:48Z. Run `48245580719` was dispatched for exact SHA `ee04c017f6cc558f45c0e7db41b7ff2e9ad3fd25`. Follow-up GitHub listing request timed out; retry run status before deploy-only.
- Local plan note: ignored `infra/terraform/dev/terraform.tfvars` sets `eu-west-1`; this local file was not modified. With explicit `-var aws_region=eu-west-3`, local plan reported 24 creates and one Lambda archive hash update, zero deletes/replacements. Nothing was applied; temporary plan was removed. The hosted workflow uses clean checkout and explicit `TF_VAR_aws_region`; its previous authoritative plan passed the create/no-op guard.

## Apply failure diagnosed; IAM recovery applied — 2026-12-09T07:11:55+02:00
- Task ID: V1-DEPLOY-APPLY | Owner: Codex | Status: FAILED (recovery in progress) | Run: 48231789253 | Commit: 680293fd1b65d46cd98f9ca380943a83cd08024.
  - Exact failure: apply denied lambda:ListVersionsByFunction, pigateway:TagResource for HTTP API stages, ds:ListTagsForResource for the RDS subnet group, and c2:RevokeSecurityGroupEgress for the deployment SG.
  - Partial state preserved. The deployment state has the API, ECR repositories, VPC/subnets, subnet group, SGs and Lambda authorizer; no EC2 instance or RDS DB exists yet. Three failed resources are tainted: authorizer Lambda, RDS subnet group, app SG. No cleanup/destroy performed.
- Task ID: V1-IAM-RECOVERY | Owner: Codex | Status: DONE | Dependency: apply error log | Completed: 2026-12-09T07:11:55+02:00.
  - Updated infra/terraform/bootstrap/main.tf with narrowly scoped resource/region actions; applied one in-place change to the new deployment Terraform role policy using reviewed remote-state plan. Bootstrap 	erraform validate passed; post-apply plan reported no changes. IAM simulator returned llowed for all four previously denied actions (Lambda tested with eu-west-3 context, API stage tag, RDS subnet-group tag read, project-tagged SG egress revoke).
- Task ID: V1-TAINT-RECOVERY | Owner: Codex | Status: IN_PROGRESS | Dependency: V1-IAM-RECOVERY.
  - Added guarded recovery for only the three exact tainted deployment resources. It checks Terraform state ownership tags plus live Lambda code/config/tags, RDS subnet-group VPC/subnets/tags, and SG ID/name/VPC/ingress/egress/tags before 	erraform untaint. Lambda code SHA and tags were independently verified live; subnet IDs and SG name/tag values were also checked. YAML, Bash syntax, and four embedded Python blocks passed local parsing/compilation checks.
- Next: commit/push the two owned implementation files; rerun ackend-tests-only once for the new exact SHA; after proof succeeds, rerun deploy-only with the same confirmation and keep resolving the next actual failure.

## IAM/recovery fix pushed; exact-SHA retest running — 2026-12-09T07:13:49+02:00
- Task ID: V1-IAM-RECOVERY | Status: DONE. Commit 6b774f841c73ff1c27d7b228acdea169f6206ca pushed to main; contains .github/workflows/deploy-everything.yml guarded recovery and infra/terraform/bootstrap/main.tf scoped IAM additions.
- Validation before push: bootstrap Terraform fmt/validate PASS; remote bootstrap plan showed one deployment-role policy update only, apply changed one policy and destroyed nothing, subsequent bootstrap plan no changes; IAM simulator allowed all four denied operations. Deployment workflow YAML parse/Bash syntax/four embedded Python parse PASS.
- Task ID: V1-TEST-PROOF | Status: IN_PROGRESS | Run 48234356451 on exact SHA 6b774f841c73ff1c27d7b228acdea169f6206ca. Run URL: https://github.com/NorthstarEngineering/RAS-Backend/actions/runs/48234356451. All backend/database tests must pass before a deploy-only attempt for this SHA.
- Next: complete test run, rerun deploy-only, inspect fresh plan and taint checks. The previous apply partially created only deployment-tagged network/API/ECR/Lambda support; no DB or EC2 instance yet. State is retained.

| T1-DEPLOY-IAM-2 | Grant scoped Lambda code-signing config read required by Terraform plan | codex | DONE | Deploy run 48235615602 | Bootstrap plan applied 0 add/1 change/0 destroy; next plan no-op; commit 9d46504. Exact-SHA backend proof run 48235958360 in progress. | 2026-12-09T05:27:00Z | Pending deploy-only retry |


| T1-DEPLOY-IAM-3 | Grant minimal deployment-scoped ingress and EC2 launch permissions | codex | DONE | Deploy run 48237197743 | Root cause: apply denied SG ingress and EC2 network interface launch. IAM policy updated and applied, bootstrap validates, follow-up plan no-op; commit 957d804. Exact-SHA tests run 48238625604 pending. | 2026-12-09T05:48:09Z | Pending deploy-only retry |


## 2026-12-09T06:53:27Z — AMI launch authorization correction
- Run 48246899820 failed in Terraform apply at EC2 creation: IAM denied c2:RunInstances against AMI mi-0f068e5185999b441. Decoded AWS context showed c2:Owner=amazon, while the deployment policy expected numeric owner  99720109477; no resource was created by that apply.
- Updated only the deployment EC2 launch policy's AMI-owner condition to the actual authorization context alias mazon. Local bootstrap Terraform format and validate passed. Remote bootstrap plan: 0 add, 1 in-place change, 0 destroy; applied only that scoped IAM policy change; follow-up plan reports no changes.
- Exact-SHA backend proof for e04c017f6cc558f45c0e7db41b7ff2e9ad3fd25 passed in run 48245580719. Deploy run 48246899820 accepted the proof, passed account/region/state checks, and reached apply before the IAM denial.
- Next: commit/push the policy fix; rerun backend proof for the new exact SHA, then deploy-only. Keep existing partial resources/state; no termination.
