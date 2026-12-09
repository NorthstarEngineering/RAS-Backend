
## RAS AWS execution readiness — 2026-12-07T12:25:28+02:00

- Agent: Codex root
- Task: Resume parallel AWS Free Tier/account, cloud configuration, and backend validation work under the current Free Tier policy.
- Action: Read current AGENTS.md, checklist, shared log, and git status; assigned three disjoint read-only validation workstreams. Root owns shared log/checklist integration.
- Result: PASS — work remains in progress; existing local and AWS work preserved.
- Problem: Account Free Tier offer rows for EC2/EBS/ECR/ELB/RDS were absent from the latest usage API response; account-specific current eligibility remains to be investigated. No deployment operation can proceed without the exact evidence and approval required by AGENTS.md.
- Next: Gather agent evidence, validate configuration, then prepare but do not execute any AWS plan unless exact resource-level approval is separately obtained.
- Files changed: docs/AI_SHARED_LOG.md, docs/PROJECT_CHECKLIST.md, this individual log.

## Cloud tag scope and cost-matrix correction — 2026-12-07T12:27:14+02:00

- Agent: Codex root
- Task: Correct isolated Terraform session-tag IAM scope and repair the AWS credits cost matrix row found during parallel review.
- Action/command: Inspected `versions.tf`, `main.tf`, `bastion-operator.tf`, and the cost table. Changed SSM resource tag conditions to match Project `RAS-Kubeadm-Temporary` and current DeploymentSession; changed obsolete `NOT-PROVEN-ZERO` CostGate tag values to `FREE-TIER-REVIEW-REQUIRED`; corrected credits row to state credits are not allowances and are not used for usage outside eligibility. Ran `terraform fmt -check -recursive infra/terraform/kubeadm`, `terraform -chdir=infra/terraform/kubeadm validate -no-color`, malformed-row/tag mismatch `rg` scan, and `git diff --check`.
- Result: PASS — Terraform format and validation pass; cost matrix row is valid; project tag conditions match provider defaults and are session-scoped; no obsolete zero-cost CostGate values or project-tag mismatch remain. No plan/apply/AWS mutation.
- Problem: Parallel reviewer found an earlier automated text replacement had corrupted the credits row. Fixed before relying on it. Git emitted pre-existing line-ending warnings for unrelated Compose/Go modifications; `git diff --check` exited successfully.
- Next: Await independent account, cloud static, and backend reports; continue without provisioning until verified eligibility and exact operation approval.
- Files changed: `infra/terraform/kubeadm/versions.tf`, `main.tf`, `bastion-operator.tf`, `docs/aws-kubeadm-cost-gate.md`, and reporting files.

## AWS/backend implementation review — 2026-12-07T12:35:42+02:00

- Agent: Codex root.
- Task: Review parallel AWS Free Tier, cloud config and backend validation; add Sales API handoff; update active AWS deployment status.
- Action/commands: Read current reports and Git status; reviewed the Sales API patch and agent log. Independent validation executed uncached Go tests in all ten service modules, Sales module tests, Terraform fmt/validate, five Helm lint/template checks, YAML/rendered-resource assertions. No AWS plan/apply, mutation, ECR push, Docker, WSL or Minikube operation.
- Result: PASS — all reported tests/static checks passed. New Sales routes are implemented and their frontend contract is now in `docs/AI_FRONTEND_BACKEND_SYNC.md`. Account review found no verified EC2 instance-hour allowance independent of credit rewards; AWS provisioning remains blocked by missing eligibility evidence.
- Error/problem: Cloud CI remains build-only; deploy values/placeholders, EBS CSI, private Ansible transport, ingress/HTTPS, app metrics, Flutter source and external secrets remain unresolved. DB runtime and API end-to-end checks are not tested.
- Resolution/next action: Preserve pre-existing AWS inventory. Continue clarifying historical checklist strict-$0 entries without rewriting the historical record; pursue remaining backend API gaps with testable, independently owned changes. No AWS deployment can be claimed.
- Files changed: shared integration, audit, cost-gate and checklist docs; individual/root shared logs; Sales sub-agent owns `services/sales-api/internal/sales/*` and its individual report.
- Verification follow-up: initial PowerShell invocation from `services/sales-api` used an invalid relative Go path and exited 1 before running tests. Corrected to the absolute portable Go path and ran `go test -count=1 ./...`; PASS for cmd/docs compile and authn/sales packages. `git diff --check` on the owned documentation and Sales implementation passed with only pre-existing LF-to-CRLF warnings.
- Timestamp: 2026-12-07T12:35:42+02:00.

## Attendance history API review — 2026-12-07T12:42:06+02:00

- Agent: Codex root; sub-agent owner: `sales_history_api`.
- Task: Inspect and verify new Attendance history route; publish contract for frontend integration.
- Action/commands: Read handler, repository, history service/query/tests, API contract and sub-agent report; ran `go test -count=1 ./...` in `services/attendance-api`; `git diff --check` on Attendance source and API contract.
- Result: PASS — all Attendance module tests pass; API contract is appended to `docs/AI_FRONTEND_BACKEND_SYNC.md`.
- Error/problem: Two source-inspection commands failed because PowerShell does not support the used `Get-Content -Pattern` parameter or Bash brace expansion. Corrected by direct file reads. No application command was affected. Database runtime and Swagger generation remain untested.
- Resolution/next action: Keep runtime/database/E2E status NOT TESTED; regenerate Swagger and test SQL when a database environment is available.
- Files changed: `docs/AI_FRONTEND_BACKEND_SYNC.md`, `docs/PROJECT_CHECKLIST.md`, `docs/AI_SHARED_LOG.md`, this log. Attendance source and service contract are sub-agent-owned and reported in `docs/agent-logs/codex-attendance-history-api.md`.

## All service and frontend tests — 2026-12-07T12:47:22+02:00

- Agent: Codex root.
- Task: Run fresh Go tests for all ten backend modules and Flutter tests/analyzer on the integration branch without changing frontend-owned code.
- Action/commands: PowerShell loop ran portable `go test -count=1 ./...` in all ten service modules; read-only checked frontend branch/status; ran `flutter analyze` and `flutter test` from `C:\Users\myfin\OneDrive\Desktop\RAS-Mobile-Frontend-ui-ux`.
- Result: PASS — all ten Go module suites passed; Flutter test suite passed 45/45.
- Error/problem: `flutter analyze` exited 1 with three info findings: missing declared `web` dependency for an import, plus two deprecated `value` usages. Existing frontend worktree has uncommitted Antigravity changes; no frontend source was edited.
- Resolution/next action: Report findings in shared logs/checklist; leave remediation to frontend owner. Full DB/runtime/E2E still NOT TESTED.
- Files changed: `docs/PROJECT_CHECKLIST.md`, `docs/AI_SHARED_LOG.md`, this individual log only.

## AWS review and frontend web build — 2026-12-07T12:50:05+02:00

- Agent: Codex root; parallel owners: `aws_eligibility`, `cloud_delivery_review`, `backend_api_review`.
- Task: Consolidate current account eligibility, deployment blockers, Sales UUID query fix, and Flutter web build status.
- Action/commands: Read sub-agent findings; reviewed SQL change and focused unit test; reran `go test -count=1 ./...` across all ten services; completed the already-running `flutter build web` via session poll. Read-only AWS eligibility recheck completed by agent.
- Result: PASS — ten Go services pass; Flutter Web compiles to ignored local `build/web`; no EC2 allowance independent of credits is verified. Terraform/Helm static review passes but does not imply deployability.
- Error/problem: Flutter web build emitted wasm and font warnings; analyzer still has three info diagnostics. Cloud deployment has unresolved ALB ownership, EBS CSI/OIDC, remote state, private Ansible transport, Flutter artifact/chart, placeholders/secrets, and non-build CI gaps. No database runtime or E2E tests.
- Resolution/next action: Preserve all audited AWS resources; do not plan/apply/publish/deploy while EC2 eligibility and exact approval are missing. Keep Cost/pricing endpoints gated until owners define their contracts. Report backend/runtime limitations accurately.
- Files changed: AWS audit/cost report, integration handoff, checklist, shared and individual logs. Sales source/test edits belong to backend reviewer; no Flutter source changed.

## Final deployment-readiness review — 2026-12-07T12:51:36+02:00

- Agent: Codex root.
- Task: Integrate completed parallel reviews, report final verified tests, preserve all preexisting work, and assess AWS deployment gate.
- Action/commands: Reviewed final Git status; `git diff --check`; inspected relevant ingress/node-port resources and Sales UUID test; checked prior fresh all-ten Go test, Flutter test/build output and AWS/cloud/backend agent reports. A `Get-Content` request for a nonexistent observability README failed; corrected by reading the existing chart values/templates. `rg` returned no ingress-nginx/NodePort controller wiring, consistent with reviewer findings.
- Result: PASS — ten Go module suites pass, Flutter tests 45/45, Flutter Web build passes, `git diff --check` passes, and Terraform/Helm static checks were independently validated. No AWS change/plan/publish/deploy.
- Error/problem: AWS Free Tier evidence does not verify EC2 instance-hours without promotional credits. Deployment code still has ingress ownership conflict, missing EBS CSI/OIDC, no remote state, untested private Ansible transport, no Flutter chart/source in this repo, placeholder deployment values, and incomplete CI. Live DB/cluster/app/metrics/E2E remain not tested. Cost/pricing business contracts are unspecified.
- Resolution/next action: Stop AWS provisioning under current eligibility evidence; preserve all audited resources. Reopen after a qualifying EC2 allowance is proven and exact operation approved. Continue only with safe non-AWS implementation; obtain business/API contracts for cost analytics/pricing.
- Files changed: audit/cost/integration/checklist/shared/individual docs; Sales/Attendance source work belongs to the listed backend sub-agents. No Flutter-owned source modified.

## Deployment execution continuation — 2026-12-07T12:59:50+02:00

- Agent: Codex root.
- Task: Resume deployment execution with current eligibility evidence, safe static fixes and fresh validations.
- Commands/actions: Read-only account eligibility check by sub-agent; `terraform fmt -check -recursive infra/terraform/kubeadm`; `terraform -chdir=infra/terraform/kubeadm validate -no-color`; portable Go loop `go test -count=1 ./...` in ten modules; Helm lint over all five `Chart.yaml` directories; `git diff --check`.
- Result: PASS — all ten module tests, Terraform formatting/validation, five Helm chart lints, and whitespace check passed. Cloud change adds Project/DeploymentSession/Owner tags to EC2 instance resources for SSM tag authorization. No AWS plan or mutation.
- Error/problem: Initial Go command resolved the portable tool relative to the wrong working directory; corrected. First Helm scan passed a non-chart Argo manifest folder; corrected to chart discovery. Docker Engine is unavailable and no PostgreSQL listener is present, so runtime/database tests remain blocked. Account offers still do not establish EC2 instance-hour eligibility without credits.
- Resolution/next action: Keep AWS changes blocked until qualifying allowance evidence and exact-operation authorization exist; preserve all audited resources. Finish safe static work, but do not claim deployment/runtime success.
- Files changed: Terraform file noted above by cloud implementation agent; this individual log, shared log and checklist. No Flutter source changed.

## Integration and deployment continuation — 2026-12-07T16:21:59+02:00

- Agent: Codex root with parallel owners `frontend_contract_audit`, `backend_integration`, `backend_api_review`, `cloud_impl_audit`, `cicd_static`, and `aws_free_tier`.
- Task: Continue actual project implementation, safely close chart/workflow and supported API integration gaps, and rerun fresh verifications.
- Actions/commands: Compared current Antigravity Flutter Sales/Transfer/Supply clients with Go handlers and shared schema; added verified gaps to sync doc. Applied a small API DTO correction to remove a fabricated Central Kitchen source UUID. Ran portable Go `test -count=1 ./...` and `build ./...` across all ten modules; `terraform fmt -check -recursive infra/terraform/kubeadm`; `terraform -chdir=infra/terraform/kubeadm validate -no-color`; Helm lint/template on all five actual cloud charts; `git diff --check`.
- Result: PASS — all ten module tests and builds passed; Terraform format/validate passed; five cloud charts linted and rendered; whitespace check passed (existing line-ending warnings only). Supported Transfer routes and Supply list/detail/receive/reject aliases were implemented by agents with focused tests. The ingress chart now consistently uses Argo-managed Traefik on NodePort 30080 with the existing gated ALB target model; automated workflow now runs static Terraform/Helm/YAML validation without AWS access.
- Error/problem: First relative Go test command and first Helm discovery command used wrong path categories; corrected runs passed. One code-inspection command used unsupported PowerShell brace expansion and was corrected. No effect on project code. The Flutter client still expects unsupported/mismatched Sales write flows, Transfer multi-item create/send/receive payloads, Supply create/execute/rejection reason behavior, seven Cost analytics routes, and mock Pricing. Docker Engine is unreachable and no PostgreSQL listener exists; database/runtime integration cannot be exercised here.
- AWS gate: Fresh account evidence is Free plan ACTIVE until 2027-02-02; EC2 offer/eligible-type metadata does not show a standalone account instance-hour allowance independent of finite promotional credits. No AWS change, Terraform plan, ECR publication, or deployment was run. Repository instructions require exact-operation approval for AWS mutations.
- Resolution/next action: Continue only safe backend/cloud static fixes. No deployed service or working public endpoint is claimed. AWS deployment still requires verified eligible compute usage without promotional credits; full app integration needs explicit business/API contract alignment for the listed workflows.
- Files changed: `.github/workflows/aws-cloud-build-manual.yml`; `deploy/helm/cloud/README.md`, `deploy/helm/cloud/argocd/applications/templates/ingress-controller.yaml`, `deploy/helm/cloud/ras-apis/values.yaml` and ingress template; `infra/terraform/kubeadm/main.tf`; `ansible/cloud/README.md`; `services/transfer-api/internal/transfer/*`; `services/central-kitchen-supply/internal/inventory/{handler.go,dto.go,model.go,repository.go,supply_flutter_compat_test.go}`; `docs/AI_FRONTEND_BACKEND_SYNC.md`, `docs/PROJECT_CHECKLIST.md`, `docs/AI_SHARED_LOG.md`, relevant individual agent reports, and this root report. No Flutter source or pre-existing AWS resource changed.

## EC2 Free Tier replacement search — 2026-12-07T16:33:46+02:00

- Agent: Codex root.
- Task: Find and apply an AWS Free Tier eligible compute replacement for the required kubeadm cluster, without using promotional credits or modifying AWS.
- Actions: Queried `aws freetier get-account-plan-state --region us-east-1` and `aws freetier get-free-tier-usage --region us-east-1`; queried Paris instance types with `aws ec2 describe-instance-types --region eu-west-3 --filters Name=free-tier-eligible,Values=true`; read-only queried current EC2 instances, EBS volumes and Elastic IPs in `eu-west-3`; reviewed current AWS Free Tier, EC2 and Lightsail official documentation.
- Result: No compliant replacement found. Account is FREE/ACTIVE through 2027-02-02. Account Free Tier usage has no EC2 instance-hours row. EC2 types marked free-tier-eligible are metadata, while AWS EC2 offer documentation says the post-2025 offer is $100 signup plus up to $100 activity credits, lasts six months or until credits are exhausted; it does not provide verified instance-hours independent of credits. AWS documentation states Free plan accounts have only Always Free offers active. The available Always Free account rows are Glue, SQS, CloudWatch, SNS and KMS; none provide persistent EC2 compute for a kubeadm cluster. Lightsail is not a replacement: AWS states new-customer trial offers were replaced by the Free Tier/credits and its normal instance plans are billed hourly. Serverless/free request allowances cannot host the required persistent kubeadm-on-EC2 architecture.
- Evidence: AWS CLI Free Tier account/usage queries; Paris instance-type query lists `c7i-flex.large`, `m7i-flex.large`, `t3.micro`, `t3.small`, `t4g.micro`, `t4g.small`, `t8i.micro`, `t8i.small` as type metadata only; no existing EC2 instances or EBS volumes returned in the target region; one existing attached EIP `13.39.249.165` preserved. Official docs: https://docs.aws.amazon.com/awsaccountbilling/latest/aboutv2/free-tier.html ; https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/ec2-free-tier-usage.html ; https://docs.aws.amazon.com/lightsail/latest/userguide/amazon-lightsail-frequently-asked-questions-faq-billing-and-account-management.html .
- Error/problem: AWS full system requires EC2 compute, but no account Free Tier compute allowance independent of promotional credits is verified. Creating EC2 would rely on credits or permit chargeable usage, both prohibited. Exact AWS create/apply would additionally require owner approval under AGENTS.md.
- Resolution/next action: No AWS resource was created or modified, and no Terraform plan was generated. Keep cloud deployment blocked. A genuinely eligible persistent EC2-hours allowance or an explicit change to the fundamental policy/architecture would be required to unblock; do not substitute a non-kubeadm/paid service silently.
- Files changed: this individual log, `docs/AI_SHARED_LOG.md`, `docs/PROJECT_CHECKLIST.md`, and `docs/aws-kubeadm-cost-gate.md`.

## Deployment attempt gate — RDS requirement — 2026-12-07T16:55:15+02:00

- Agent: Codex root; parallel RDS eligibility review: `rds_free_tier_verify`.
- Task: Begin deployment with mandatory RDS PostgreSQL while respecting actual account Free Tier limits and repository authorization policy.
- Read-only actions: Queried Free Tier account plan and usage, RDS instances/snapshots in `eu-west-3`, EC2 instances in `eu-west-3`; reviewed `AGENTS.md`, existing Terraform/cost gate and current AWS RDS/EC2 offer documentation. Parallel reviewer independently checked RDS offer and account usage.
- Result: Account plan remains FREE/ACTIVE until 2027-02-02; finite promotional credits exist but are excluded by project policy. No EC2 or RDS usage allowance independent of credits is verified. AWS official RDS Free Tier page explicitly says current db.t3.micro/db.t4g.micro RDS access uses credits; legacy 750-hour/20GB storage allowance applies only to accounts activated before July 15, 2025. Current EC2 offer for this account cohort is likewise credit-based. The exact required two compute/data services therefore cannot be certified within permitted allowance. Existing RDS/EC2 inventory query returned no resources in eu-west-3; no resource was created/changed.
- Error/problem: AWS mutation is blocked by verified Free Tier evidence; also AGENTS.md requires reviewing a full Terraform plan and exact-operation authorization before AWS create/modify operations. No Terraform plan was generated because required EC2/RDS usage is not eligible under policy.
- Resolution/next action: Do not apply Terraform, configure GitHub OIDC/deploy run, create RDS/EC2, or publish images. Preserve existing AWS inventory. Deployment remains blocked until account supplies qualifying non-credit EC2 and RDS allowance. This does not claim that the application is deployed.
- Files changed: shared log, project checklist, AWS kubeadm cost gate, root individual execution report; parallel reviewer appended `docs/agent-logs/rds_free_tier_verify-rds-account-eligibility.md`.
- Evidence sources: https://aws.amazon.com/rds/free/ ; https://aws.amazon.com/rds/faqs/ ; https://docs.aws.amazon.com/awsaccountbilling/latest/aboutv2/free-tier.html ; https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/ec2-free-tier-usage.html .

## Owner EC2 screenshot and RDS deployment gate — 2026-12-07T17:01:51+02:00

- Agent: Codex root; parallel reviews: ds_free_tier_verify and deploy_workflow_static.
- Task: Apply the owner's latest clarification and screenshot to the AWS compute eligibility gate and verify the mandatory RDS change.
- Actions: Read-only AWS Free Tier/account usage and EC2/RDS inventory queries; official AWS RDS Free Tier, EC2 and billing offer references; inspected cloud Terraform/Helm/workflow configuration and reports.
- Result: Screenshot shows EC2 types labeled Free tier eligible and prices; owner states account has EC2 hours. It does not itself display account-specific remaining hours or aggregate quota; account usage API has no EC2 usage row. RDS offer for post-2025 account is credit-backed and legacy instance-hour offer does not apply. No account-specific RDS allowance excluding credits is verified. Existing app deployment points at in-cluster PostgreSQL, Terraform has no RDS provisioner, and GitHub workflow does not deploy.
- Problem: EC2 remaining-account allowance cannot be reconciled with the screenshot/API evidence; RDS specifically requires credits for this account cohort. The mandatory no-outside-allowance constraint and repository pre-provisioning gate prevent applying unverified resources. Current workflow is not a deployment pipeline.
- Resolution/next action: No Terraform plan, AWS create/update, or publish was run. Preserve existing resources. Keep deployment blocked unless verified eligible EC2 hours and non-credit RDS allowance exist, and exact plan/operation authorization is satisfied.
- Files changed: docs/aws-kubeadm-cost-gate.md, docs/AI_SHARED_LOG.md, docs/PROJECT_CHECKLIST.md, and docs/agent-logs/codex-aws-execution.md; parallel reports are individual logs.

## 2026-12-09T00:03:34Z — Deployment retry and workflow mode implementation
- Agent: Codex root.
- Task: Fix AWS provisioning-role denies, add independent GitHub workflow modes and exact-commit test proof, continue deployment retries.
- Actions: parsed failed run `48182005514`; added narrowly scoped API Gateway tag, SSM tag-list, and deployment-VPC network-create permissions; bootstrap Terraform plan/apply updated exactly one role policy, then fresh plan reported no changes. Added workflow modes and safe tainted-parameter reconciliation. Pushed `80dfc71`, `d3038c0`, `1048dc2`.
- Verification: Go tests/builds for all ten services and PostgreSQL/Goose/API smoke passed in `48190041109` at exact SHA `1048dc2419960306cf16698ce762da61b26a60a6`; uploaded proof artifact verified locally. `deploy-only` mode proof passed in `48191601988`; intentional invalid confirmation prevented all AWS actions. Prior full run `48186458379` stopped at the plan guard on two tainted SSM parameters.
- Error/problem: tainted state recovery has been implemented but not exercised by a deployment run. AWS application infrastructure has not been provisioned. Actual account Free Tier capacity for EC2/RDS is not established by existing evidence.
- Resolution/next action: keep all partial state/resources intact. Do not apply while the account-level Free Tier requirement is unresolved; after verified eligible allowance, dispatch deploy-only and rerun failed deployment jobs only. Build termination only after successful live deployment verification.
- Files changed: `infra/terraform/bootstrap/main.tf`, `.github/workflows/deploy-everything.yml`, `docs/DEPLOYMENT_EXECUTION.md`; append-only reporting files also updated locally. No unrelated files staged.

## 2026-12-09T06:46:10+02:00
- Agent: Codex. Task: resume deploy workflow from commit 1048dc2 and correct taint recovery. Action: verified run 48191601988 passed exact-commit proof but halted on intentionally incorrect confirmation; fixed workflow command to 	erraform untaint; committed/pushed as 680293fd1b65d46cd98f9ca380943a83cd08024. Result: PASS.
- Verification: GitHub backend run 48230504636 on the new exact SHA has all ten Go test/build modules passing; database/bootstrap/Goose/API smoke remains in progress. No live deployment claimed.
- AWS account check: Free plan ACTIVE with USD 97.381124 remaining, expires 2027-02-02T15:16:41Z; EC2 t3.micro eligible and RDS PostgreSQL db.t4g.micro (16.15, gp2) orderable in eu-west-3. No AWS resources changed in this check.
- Problem/resolution: Terraform 1.16 does not support 	erraform state untaint; corrected to supported top-level 	erraform untaint. Next: wait for exact-SHA test proof, run deploy-only with exact required confirmation, and fix deployment failures based on logs.
- Files: .github/workflows/deploy-everything.yml; reporting append to docs/DEPLOYMENT_EXECUTION.md, docs/AI_SHARED_LOG.md, docs/agent-logs/codex-aws-execution.md.

## 2026-12-09T06:53:30+02:00 — verified backend proof; deployment in progress
- Action/command: gh run watch 48230504636 --exit-status; Result: PASS. Run 48230504636 passed all ten Go tests/builds and the PostgreSQL/roles/Goose/all-API health smoke. Exact SHA 680293fd1b65d46cd98f9ca380943a83cd08024; proof artifact uploaded.
- Action: gh workflow run deploy-everything.yml --ref main -f run_mode=deploy-only -f confirm_deployment='DEPLOY RAS DEVELOPMENT'. Result: IN PROGRESS, run 48231789253. Exact commit proof, deployment confirmation, OIDC, account 109573999710, region u-west-3, and isolated state bucket checks passed. Terraform formatting/init/validation/plan and taint recovery are underway.
- Problem/resolution: taint command corrected in commit 680293fd1b65d46cd98f9ca380943a83cd08024; no new error yet.
- Next: monitor Terraform plan/apply, ECR publish, migrations, SSM deployments, public API health/JWT, and APK; then terminate deployment-owned resources only after the entire deployment is proven.
- Files: report additions in board/shared/individual logs. No application code or unrelated AWS resource changed in this milestone.

## 2026-12-09T07:11:55+02:00 — recovered Terraform apply permissions
- Run 48231789253 failed at Terraform apply with four exact missing actions: lambda:ListVersionsByFunction; pigateway:TagResource on the HTTP API stage; ds:ListTagsForResource on subnet group as-backend-private-db; c2:RevokeSecurityGroupEgress on application SG sg-068fe5898cc710251.
- Root cause/fix: missing scoped permissions on deployment-owned Terraform role. Updated infra/terraform/bootstrap/main.tf, reviewed a remote-state plan with only one role-policy in-place update, applied it. Bootstrap fmt/validate PASS; post-apply plan no changes; IAM simulator showed all four actions allowed with region/resource context.
- Partial recovery: did not discard state or delete resources. No EC2 or RDS instance created. State has three tainted resources due provider create/read failures. Guarded verification was added to the workflow for only the authorizer Lambda, database subnet group and application SG. It compares state ownership tags and live config before untainting. Lambda code SHA/tags, subnet IDs and SG identity/tags were independently inspected.
- Local verification: git diff --check; PyYAML workflow parse; Git Bash ash -n; four embedded Python blocks compile. Result PASS.
- Next action: commit/push the two implementation files, run backend tests for the new exact SHA, then deploy-only. Deployment is still NOT DONE.

## 2026-12-09T07:13:49+02:00 — IAM/recovery changes pushed
- Commit 6b774f841c73ff1c27d7b228acdea169f6206ca pushed to main, touching only deploy workflow and bootstrap Terraform policy.
- Local verification: Terraform bootstrap fmt/validate pass; remote plan exactly one IAM role policy in-place update, applied 0 add/1 change/0 destroy; follow-up plan no changes. IAM simulation allowed lambda:ListVersionsByFunction, pigateway:TagResource, ds:ListTagsForResource, and tagged-resource c2:RevokeSecurityGroupEgress.
- Workflow recovery validates the known tainted deployment Lambda, subnet group and application SG before clearing state taints. YAML/Bash/Python syntax validation pass. Current exact commit backend test run 48234356451 in progress.
- Next: wait for tests, then deploy-only; do not repeat tests for deployment-only retries on this SHA.

### 2026-12-09T06:13:30Z — codex / RunInstances IAM retry
- Agent: Codex. Task: fix actual Terraform apply denial in run 48241388979.
- Action: retrieved job 148089051382 logs; decoded AWS denial. Root cause was an IAM condition (`ec2:InstanceType`) unavailable for the `network-interface` resource authorization context, despite the attached policy.
- Result: PASS for targeted IAM fix. Removed only that condition from the network-interface statement; `aws:RequestedRegion=eu-west-3` and RAS VPC ARN scope remain. Bootstrap Terraform fmt/init/validate passed; remote plan was one in-place change and no create/delete; applied successfully. IAM policy simulator decision is `allowed` for RunInstances on network-interface within RAS VPC.
- Files changed: `infra/terraform/bootstrap/main.tf`; `docs/DEPLOYMENT_EXECUTION.md`, `docs/AI_SHARED_LOG.md`, and this log appended.
- Next: commit/push fix and run deploy-only for a SHA with successful backend test proof. Current deployment remains incomplete.

### 2026-12-09T06:25:03Z — codex / exact proof and deployment retry
- Backend proof run 48242205596 PASS at SHA 457b1efb1d16259eafe025c26de7d5423f943f04: ten Go tests/builds; PostgreSQL bootstrap, Goose migrations, API health smoke; proof artifact uploaded.
- Deploy-only run 48243308373 started for that SHA; backend test job skipped as designed. Proof, confirmation, OIDC, account/region/state, Terraform formatting/init/validate, and guarded partial-state recovery passed; plan was underway at last successful GitHub API poll.
- GitHub API polling temporarily failed on TCP connection timeouts. Retry rather than interpret as a workflow result.
- Files: appended `docs/DEPLOYMENT_EXECUTION.md`, `docs/AI_SHARED_LOG.md`, and this individual log. Deployment is not yet verified.

### 2026-12-09T06:29:32Z — codex / resource-specific EC2 policy fix
- Agent: Codex; task: correct RunInstances SG authorization failure from run 48243308373.
- Evidence: decoded AWS message showed `ec2:InstanceType` unavailable for the security-group resource. Moved the type restriction to the instance resource statement; kept ownership and region scopes; split the volume grant and limited it to RAS-tagged gp3 <=8 GiB. Terraform now explicitly sets encrypted 8 GiB gp3 root volume and volume tags.
- Verification: bootstrap Terraform fmt/validate PASS, remote plan one in-place IAM policy change and zero creates/deletes, apply PASS, follow-up plan No changes. Commit 8ee5e27067c8956bfc0b9f6bdb80163aa5a1e23d pushed to main.
- Backend tests for exact new SHA will be run, then retry deploy-only. Deployment is incomplete; no termination attempted.

### 2026-12-09T06:40:48Z — codex / test proof run and Terraform validation
- Run 48244226025 PASS on SHA 8ee5e27067c8956bfc0b9f6bdb80163aa5a1e23d; backend and database tests passed, exact proof artifact uploaded.
- Dev Terraform validate exposed an accidental duplicate root volume block introduced in 8ee5e27. Removed only the duplicate (existing encrypted 8 GiB gp3 block retained), revalidated, pushed `ee04c01`.
- Dispatched exact-SHA test run 48245580719 for ee04c017f6cc558f45c0e7db41b7ff2e9ad3fd25; GitHub API listing failed transiently after dispatch.
- A local read-only plan initially loaded ignored eu-west-1 tfvars; reran with explicit region override, inspected action summary (24 creates, one Lambda source hash update, no deletes/replacements), did not apply and removed temporary artifacts. Local sensitive tfvars preserved.

## 2026-12-09T06:53:27Z — AMI launch authorization correction
- Run 48246899820 failed in Terraform apply at EC2 creation: IAM denied c2:RunInstances against AMI mi-0f068e5185999b441. Decoded AWS context showed c2:Owner=amazon, while the deployment policy expected numeric owner  99720109477; no resource was created by that apply.
- Updated only the deployment EC2 launch policy's AMI-owner condition to the actual authorization context alias mazon. Local bootstrap Terraform format and validate passed. Remote bootstrap plan: 0 add, 1 in-place change, 0 destroy; applied only that scoped IAM policy change; follow-up plan reports no changes.
- Exact-SHA backend proof for e04c017f6cc558f45c0e7db41b7ff2e9ad3fd25 passed in run 48245580719. Deploy run 48246899820 accepted the proof, passed account/region/state checks, and reached apply before the IAM denial.
- Next: commit/push the policy fix; rerun backend proof for the new exact SHA, then deploy-only. Keep existing partial resources/state; no termination.
