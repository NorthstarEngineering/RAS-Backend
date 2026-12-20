> **Historical planning snapshot — superseded 2026-12-12.** The owner authorized use of verified AWS credits and removed the Free Tier-only restriction. The current deployment source of truth is [KUBEADM_FULL_BUILD_WORKFLOW.md](deployment/KUBEADM_FULL_BUILD_WORKFLOW.md) and [KUBEADM_COMPLETION_MATRIX.md](deployment/KUBEADM_COMPLETION_MATRIX.md). Do not use the old Free Tier/$0 gate in this historical document as a deployment requirement.

# Kubernetes Refactor and Deployment Checklist

> **Current AWS policy/status correction (2026-12-07):** Historical checklist entries below that block work on strict `$0`, zero-cost, or blanket no-credit requirements reflect an earlier incorrect instruction and are superseded. Current policy permits usage covered by applicable AWS Free Tier allowances, but requires account/region eligibility, remaining allowance, and aggregate limits to be verified; promotional credits cannot pay for usage outside those allowances. Current evidence is in `docs/aws-free-tier-audit.md` and `docs/agent-logs/codex-aws-free-tier-review.md`. Account creation date is 2026-07-31; Free plan ACTIVE through 2027-02-02; the Free Tier API has no EC2/EBS/ECR/ELB/RDS usage rows; EC2 activity reward is credit-based. **EC2 compute allowance is not verified, so provisioning remains blocked pending evidence and exact-operation approval—not because list price is nonzero.** Preserve all existing audited AWS resources.

Status definitions: **Completed** means verified with evidence; **In progress** means work has started; **Blocked** means an external dependency prevents progress; **Pending** means not started.

## Phase 1 — Repository and architecture assessment

- [x] **Completed** Inventory tracked repository files and current Git status. Evidence: root and `infra`, `deploy`, `.github/workflows`, and `docs` files enumerated; working tree was clean at assessment start.
- [x] **Completed** Inspect existing application, Docker, Terraform, CI, and deployment definitions. Evidence: Go modules and Dockerfiles for ten APIs plus migration image; Terraform AWS dev stack; GitHub Actions publish/SSM workflows; no Kubernetes, Ansible, Helm, Argo CD, or monitoring configuration found.
- [x] **Completed** Record architecture discrepancies and existing components to preserve. Evidence: actual application is a multi-service Go monorepo; existing docs describe EC2/Docker/API Gateway/Lambda/RDS and not Spring Boot.
- [x] **Completed** Create repository AI instructions, append-only logs, phased checklist, and detailed target plan. Evidence: `AGENTS.md`, `docs/AI_SHARED_LOG.md`, `docs/agent-logs/codex-assess-kubeadm.md`, and `docs/kubernetes-implementation-plan.md`; `git diff --check` passed.

## Phase 2 — Terraform infrastructure

- [x] **Completed** Inspect current AWS Free Plan and available usage read-only. Evidence: `docs/aws-zero-cost-bastion-review.md`; plan ACTIVE with finite $99.544983 credits expiring 2027-02-02; user prohibits credit use.
- [x] **Completed** Prepare central-bastion network/access architecture and cost matrix without provisioning. Evidence: architecture diagram, resource matrix, and Windows tunnel patterns in `docs/aws-zero-cost-bastion-review.md`.
- [ ] **Blocked** AWS Terraform/bastion/cluster implementation is stopped: continuous EC2/kubeadm/EBS/IP cost and account-specific no-credit entitlements are unverified; finite credits cannot be counted. Regional inventory observed an existing public IPv4, active ALB, and ECR repo of unknown ownership/cost. No plan/apply or AWS mutation occurred.
- [x] **Completed** Add published-price examples and clearly distinguish public pricing from account-specific Free Tier eligibility. Evidence: `docs/aws-zero-cost-bastion-review.md` cites AWS Free Plan terms, public IPv4, gp3, and T3 pricing; no resources were provisioned.

## Phase 3 — Ansible configuration

- [ ] **Blocked** Bastion Ansible configuration waits for a zero-credit-feasible AWS target and approved Terraform plan.
- [ ] **Pending** Configure OS updates, containerd, kernel modules/sysctl, swap, Kubernetes packages, and kubeadm prerequisites.
- [ ] **Pending** Validate playbooks with syntax checks and idempotence where hosts are available.

## Phase 4 — kubeadm cluster initialization

- [ ] **Blocked** AWS kubeadm provisioning waits for a zero-credit-feasible AWS target and approved Terraform plan.
- [ ] **Pending** Verify node readiness and cluster recovery behavior.

## Phase 5 — Helm charts

- [x] **Completed (local-only)** Add local Helm charts for PostgreSQL, idempotent role/migration jobs, and the Auth/Branch/Central Kitchen/Inventory slice. Evidence: `deploy/helm/{postgres,database-jobs,inventory-slice}`.
- [x] **Completed (local-only)** Define ClusterIP-only services, health/readiness probes, resource bounds, local image references, persistent Postgres PVC, and Secret keyRefs. Evidence: chart server-side dry-run accepted all rendered objects.
- [x] **Completed (local-only)** Lint and render all three charts. Evidence: `helm lint` passed for each; `helm template ... | kubectl apply --dry-run=server -f -` accepted resources.

## Phase 6 — Application deployment

- [ ] **Pending** Build and publish immutable application images to ECR.
- [ ] **Pending** Deploy using Helm/Argo CD and verify API health and database connectivity.
- [ ] **Blocked** Public application access depends on a selected DNS/TLS/ingress endpoint and provisioned cluster.

## Phase 7 — ECR integration

- [ ] **Pending** Configure instance IAM permissions for kubelet image pulls and CI publishing through GitHub OIDC.
- [ ] **Pending** Verify private ECR pull without static AWS credentials in Kubernetes Secrets.

## Phase 8 — GitHub Actions CI/CD

- [ ] **Pending** Preserve existing build/test jobs and add image build/push plus declarative GitOps update flow.
- [ ] **Pending** Validate workflow permissions, immutable tags, and deployment trigger behavior.

## Phase 9 — Argo CD GitOps

- [ ] **Pending** Install Argo CD with Helm and commit application/project definitions.
- [ ] **Pending** Configure least-privilege repository access and automated sync/self-heal/prune policy.
- [ ] **Pending** Verify reconciliation and recovery from a drifted deployment.

## Phase 10 — Prometheus and Grafana

- [ ] **Pending** Install monitoring stack with Helm and persistent storage sized for the environment.
- [ ] **Pending** Configure Kubernetes/node metrics and application scrape targets.
- [ ] **Pending** Provision Grafana data source, dashboards, and alert rules from repository files.
- [ ] **Pending** Verify dashboards and alert-rule loading after deployment.

## Phase 11 — Security and validation

- [ ] **Pending** Review network exposure, IAM, secret handling, TLS, pod security, resource bounds, and database access.
- [ ] **Pending** Run Terraform, Ansible, Helm, workflow, and application checks available in the environment.
- [ ] **Pending** Inspect final infrastructure plan for unexpected creates, replacements, or destroys.

## Phase 12 — Final deployment verification

- [ ] **Pending** Verify cluster nodes, system workloads, Argo CD sync, application rollout, persistent database, ingress health, dashboards, and alerts.
- [ ] **Pending** Record endpoints, created resources, validation evidence, and outstanding blockers in the deployment docs and final report.

## Local Kubernetes handoff (current focus)

- [x] **Completed** Confirm Go API architecture; no Spring Boot or notification Lambda implementation. User directed use of Go and instructed that the absent notification component remain unchanged.
- [x] **Completed** Inspect local tools/context read-only. Evidence: Minikube, kubectl, Helm, Docker CLI present; `minikube` context selected; Docker Linux engine pipe unavailable and cluster endpoint refused connection. No start/delete/rebuild was run.
- [x] **Completed** Prepare executable local handoff plan. Evidence: `docs/plans/LOCAL_KUBERNETES_EXECUTION_PLAN.md` includes target slice, commands, verification, integration contract, issue register, recovery, owners, and first task.
- [x] **Completed** Align the Inventory API with accepted Bearer JWT verification. Evidence: final portable Go 1.27.2 `go test ./...` and `go build ./cmd/api` pass; regression tests cover valid/invalid tokens and forged headers; Compose config validation passes with `JWT_SECRET` wired; CRLF-aware diff check passes.
- [ ] **Blocked** Local deployment waits for Docker Desktop BuildKit and Kubernetes API to respond; the existing cluster was Ready before builds but became unresponsive after BuildKit returned EOF. No namespace/workloads were created by this task.
- [ ] **Blocked** Browser integration waits for frontend source/repository and dev-server URL/port; none is present in this checkout.
- [x] **Completed** Start/check local Docker and recover the existing Minikube profile without replacing it. Evidence: Docker Engine 29.8.0 responds; existing `minikube` profile is Running; node `minikube` is Ready on Kubernetes v1.37.0.
- [x] **Completed** Validate all selected Go services. Evidence: `go test ./...` and `go build ./cmd/api` passed for Auth, Branch, Central Kitchen, and Inventory before image builds.
- [ ] **Blocked** Build/load all selected images and deploy to new `ras-local` namespace. Auth, Branch, and Goose images built in Docker Desktop; Central Kitchen failed module download with `unexpected EOF`; Inventory build ended with BuildKit RPC EOF. Subsequent Docker/kubectl calls hung. No namespace/workloads were created by this task. Existing namespaces must remain untouched.
- [x] **Completed** Create Antigravity communication channel and publish the verified backend contract/security change. Evidence: `docs/AI_FRONTEND_BACKEND_SYNC.md`.
- [x] **Completed** Add verified JWT middleware to Central Kitchen's Goods/Supply API. Evidence: central-kitchen-supply `go test ./...` and `go build ./cmd/api` passed; Docker Compose now supplies shared `JWT_SECRET`.

### Local deployment evidence (2026-12-06)

- Helm v3.16.3: `helm lint` passed for all three charts. Server-side dry-run accepted the rendered StatefulSet/Service, migration/bootstrap Jobs, and four API Deployments/Services.
- Docker build: Auth, Branch, and Goose images built successfully. Central Kitchen failed due Go proxy `unexpected EOF`; Inventory build lost BuildKit connection (`rpc error: code = Unavailable ... EOF`). Docker Engine and kubectl then stopped responding; current local rollout is blocked. No Minikube resources, namespaces, PVCs, or existing workloads were changed by the deployment attempt.
- `git diff --check` passes after normalizing line endings in `deploy/docker-compose.yml` (Git still reports expected LF→CRLF conversion notices for Go files).

## Current external blockers

- Tool discovery found Minikube, kubectl, Helm, Docker CLI, and portable Go 1.27.2. Docker Desktop and the existing Minikube profile initially started and the node became Ready; later BuildKit RPC EOF caused Docker and Kubernetes CLI requests to hang. Terraform 1.16.0 is available. The installed Ansible launcher fails under Python 3.14.
- AWS profile `terraform` authentication passed. Read-only inventory returned zero EC2 and RDS instances in `eu-west-3`; no live inventory was checked in other accounts/regions.
- Existing AWS deployment documentation restricts changes to its disposable Free Tier stack and says no application stack was successfully applied. This task will use an isolated Terraform root and will not alter legacy Terraform state.
- No frontend application source is present. The requested Spring Boot service and notification Lambda source do not match this repository; user confirmed Go and requested that the absent notification component remain unchanged.
- Minikube was started using its existing Docker profile after inspection; no cluster deletion/recreation occurred.
- Baseline legacy Terraform validation was attempted without apply: recursive format check failed on the existing `infra/terraform/dev/main.tf` and local variable files; `init -backend=false` unexpectedly attempted the missing S3 backend bucket and failed. No Terraform apply or cloud mutation was performed; do not retry from the local Kubernetes task.

## Current execution status — 2026-12-06T17:53:16+02:00

Status: **In progress; local rollout blocked by Docker Desktop data-disk I/O failure.**

- [x] **Completed** Diagnose local Docker/Minikube failure without deleting/recreating the profile or workloads. Evidence: Docker Desktop VM log reports ext4 write I/O errors and the data disk is mounted emergency read-only; Docker Engine ping is non-responsive. A copy of `docker_data.vhdx` is preserved at `D:\RAS-local-recovery\docker_data.vhdx`; no repair or cleanup has been run.
- [x] **Completed** Run Go test/build across all ten service modules before the Central Kitchen response fix. Evidence: `go test ./...` and `go build ./cmd/...` reported PASS for ten modules. The build created seven root `.exe` outputs; cleanup was attempted but rejected by the command safety policy, so the generated outputs remain untracked.
- [x] **Completed** Fix Central Kitchen supply request listing to load each request's line items. Evidence: regression test `TestQASupplyRequestListResponseIncludesLineItems` and `go test ./...` in `services/central-kitchen-supply` pass.
- [x] **Completed** Verify Antigravity endpoint gaps from handlers/DTOs and append Response #2 to `docs/AI_FRONTEND_BACKEND_SYNC.md`.
- [ ] **Blocked** Resume existing Minikube and deploy to `ras-local`. Docker's ext4 disk I/O failure and hung daemon prevent safe image builds and kubectl requests; only a Docker disk backup has been copied. Stop before filesystem repair until Docker Desktop is gracefully shut down and source/backup integrity can be confirmed.
- [ ] **Pending** Agree on local gateway/CORS/auth behavior for Menu, Sales, Cost, Reports, and Transfer before exposing those APIs to Flutter. Source confirms these five services currently rely on missing or gateway-injected identity context rather than consistently validating Auth Bearer tokens. Any auth behavior change must preserve the AWS API Gateway/Lambda contract.
- [ ] **Pending** Add missing Sales list/history, attendance history, dedicated pricing endpoints, and Cost analytics only after contracts are agreed; they do not exist in current handlers.
- [ ] **Pending** Prepare repeatable WSL2 local Ansible and cloud kubeadm playbooks plus Windows PowerShell wrappers; no playbook mutation or cluster configuration has been run in this phase.
- [ ] **Blocked** AWS deployment remains unprovisioned and unplanned for apply. No AWS resource operation was performed; no credits are used.

### Latest verification evidence

- Central Kitchen module: `go test ./...` PASS after regression fix.
- Docker Desktop data disk: emergency read-only ext4 with write I/O errors in `vm/init.log`; Windows Docker CLI hangs. Existing profile, PVCs, volumes, and cluster data were not deleted or rebuilt.
- WSL Ubuntu: Ansible Core 2.20.1 is available. `kubectl.exe` is present via Windows path, but Linux kubectl/Helm resolution and usable cluster access are pending.
- Browser URLs, test credentials, API smoke tests, database connectivity, and live rollout: NOT TESTED/BLOCKED because no backend pods are reachable.

## Follow-up verification — 2026-12-06T18:05:22+02:00

- [x] **Completed** Prepare and syntax-check the WSL2-controlled local Ansible deployment. Evidence: `ansible-playbook --syntax-check /mnt/c/Users/myfin/OneDrive/Desktop/RAS-backend/ansible/local/deploy.yml`, PowerShell parser check for `scripts/local-ansible.ps1`, and final default-mode run all pass.
- [x] **Completed** Verify WSL interop for Windows Kubernetes tooling. Evidence: WSL launched Windows `kubectl.exe version --client` (v1.36.1) and `helm.exe version --short` (v3.16.3).
- [x] **Completed** Exercise the local playbook preflight after final path changes. Evidence: output reports Docker Engine false, Minikube context true, Kubernetes API false, deploy disabled; recap has `changed=0`, all image/namespace/Secret/Helm tasks skipped.
- [x] **Completed** Publish DTO-level source contracts and missing endpoint findings to Antigravity. Evidence: Response #3 in `docs/AI_FRONTEND_BACKEND_SYNC.md`; credentials are intentionally omitted.
- [ ] **Blocked** Restore Docker/Minikube and deploy. The Docker VM data filesystem reports ext4 I/O failures and emergency read-only mount; both APIs time out. Do not repair or discard the source VHDX until graceful shutdown and backup integrity confirmation.
- [ ] **Pending** Verify live API/auth/database/CORS flows, issue test credentials privately, and provide active frontend URLs after actual rollout. No live backend is currently reachable.
- [ ] **Pending** Cloud kubeadm/Bastion Ansible and production automation validation remain unexecuted. AWS was not accessed or changed; no Terraform plan/apply was run. $0/no-credit eligibility is not proven by this local work.
- [x] **Completed (source/tests)** Add shared Auth-issued JWT validation to Menu/Sales/Cost/Reports/Transfer and remove Reports/Transfer dependence on caller-supplied identity headers. Evidence: all ten Go service module test suites pass; API Gateway proxy forwards the Authorization header. Services remain private; deployment verification is still blocked.
- [ ] **Open** Sales list/history, attendance history, dedicated pricing, and Cost analytics remain absent. Flutter Cost Reports calls routes that do not exist in `cost-api`; see the verified integration note and gate those screens until contracts are implemented.
- [ ] **Open** Seven `.exe` outputs created by Go multi-package build are untracked. Exact cleanup was rejected by command safety policy; source and build results are preserved.

Verification: `git diff --check` PASS (only expected LF-to-CRLF notices); Central Kitchen `go test ./...` PASS; three Helm chart lints PASS; full ten-module tests/build PASS from earlier in this task before the Central Kitchen list fix, and the affected Central Kitchen suite PASS after it.

## All-ten rollout and Bearer JWT alignment — 2026-12-06T18:16:17+02:00

- [x] **Completed (configuration/source verified)** Extend the local Helm release and WSL2 Ansible image build/load to all ten Go APIs. Evidence: `helm lint` passes; `helm template` renders exactly 10 Deployments and 10 Services; all ten Dockerfile paths exist; the chart contains ten `JWT_SECRET` secret references.
- [x] **Completed (Go tests)** Enable Auth-compatible HS256 Bearer JWT validation in Menu, Sales, Cost, Reports, and Transfer. Evidence: `go test ./...` passed independently in all ten Go service modules. Reports and Transfer derive caller identity from verified claims; API Gateway request proxy forwards the Authorization header.
- [ ] **Blocked (deployment)** Build all ten images and deploy PostgreSQL, bootstrap, migrations, and ten APIs to the existing Minikube profile. Docker VHDX ext4 I/O failures and the unresponsive API prevent execution. Preflight safely reports false and changes zero resources.
- [ ] **Pending** Run real database migration, API login, JWT-protected endpoint, service-to-database, and Flutter Windows desktop E2E tests after deployment.
- [ ] **Pending** Prepare and validate cloud kubeadm/Bastion Ansible and AWS delivery configuration without provisioning. No AWS access/operation was performed and no Terraform plan was generated.


## Flutter local gateway follow-up — 2026-12-06T18:25:16+02:00

- [x] **Completed (unit/syntax verified)** Prepare loopback-only Node API Gateway wrapper and PowerShell launcher. Evidence: `node --check scripts/local-api-gateway.mjs`, PowerShell syntax parser, and Node unit suites pass; wrapper reuses Terraform request routing/JWT verifier, binds `127.0.0.1`, and reads JWT secret from ignored `.env` without printing it.
- [x] **Completed (coordination)** Publish one-origin Flutter Windows desktop configuration and the per-service map; notify Antigravity the gateway is prepared and not active.
- [ ] **Blocked** Start ten port-forwards and the local gateway after Minikube recovers; no services or browser URLs are active now.
- [ ] **Pending** Run Flutter Windows desktop login and real API E2E tests. Chrome needs CORS or same-origin proxy; Android access is not configured.
- [ ] **Open** Cost Reports frontend calls endpoints absent from Cost API; keep those report flows gated until contract implementation is agreed.


## Recovery and cost gate update — 2026-12-06T18:30:34+02:00

- [ ] **Blocked** Recover Docker Desktop and deploy to the existing Minikube profile. `wsl --list --verbose` reports both `Ubuntu` and `docker-desktop` stopped, but Docker Desktop/backend processes and multiple Docker CLI probes remain alive. Both Docker data VHDX files exist at 24,821,891,072 bytes. SHA-256 of the live source and `D:\RAS-local-recovery\docker_data.vhdx` differ, and Docker was still running during hashing; therefore the backup is not verified consistent. No filesystem repair, disk replacement, cluster deletion/recreation, or workload/PVC change was performed. Next action: cleanly stop Docker Desktop and all Docker CLI probes, make a fresh offline copy, compare hashes, then use a non-destructive filesystem inspection before considering repair.
- [x] **Completed** Reconfirm the no-credit AWS deployment stop. Existing review found finite credits prohibited by the user, account-specific free allowances not verified, and an always-running kubeadm+Bastion design cannot be guaranteed at $0. No AWS operation or Terraform plan was run.
- [x] **Completed** Preserve current backend integration preparation. Ten Go modules have passing tests; local charts render ten APIs and database components; local gateway tests pass 13/13; Ansible syntax and safe no-change preflight pass. These results do not establish a live deployment.
- [ ] **Pending** Prepare and validate cloud kubeadm/Bastion Terraform/Ansible only after architecture and exact zero-credit resource feasibility are evidenced; current legacy Terraform is EC2/Docker/RDS, not kubeadm, and must not be applied under current constraints.
- [ ] **Blocked** End-to-end API/database/auth smoke tests and Flutter connection remain blocked because the local Kubernetes API and service endpoints are unavailable. Do not publish prepared localhost URLs as live endpoints.

## Local recovery ownership update — 2026-12-06T21:01:57+02:00

- [ ] **In progress** Agent codex-local-deployment began Docker/Minikube recovery. `wsl.exe --shutdown` exited 0 and both distributions show Stopped. `DockerCli.exe -Shutdown` stalled. Docker Desktop/backend remain alive; probe launcher PIDs were traced to four concurrent PowerShell health-check sessions and reported to the coordinator. No VHDX, cluster, PVC, or workload changes. Next: let probes stop, stabilize Docker Desktop, copy and hash-verify the current source before any repair.

## AWS kubeadm/Bastion implementation gate — 2026-12-06T21:01:59+02:00

- [x] **Completed (read-only assessment)** Inspect current Terraform, Ansible, Helm, and workflow architecture. Evidence: `infra/terraform/dev` provisions the existing EC2/Docker/RDS/API Gateway path through reusable network/database/application modules; search finds one `aws_instance` module and no kubeadm, Bastion, Argo CD, Prometheus, or Grafana cloud implementation. Only `ansible/local` exists; existing Helm charts are local PostgreSQL/database jobs/application APIs.
- [ ] **Blocked** Build/apply AWS kubeadm + Bastion under the strict $0/no-credit condition. `docs/aws-zero-cost-bastion-review.md` records finite Free Plan credits prohibited by user, account-specific remaining entitlements unverified, and uncertain EC2/EBS/network/IP/data-transfer/monitoring charges. Official AWS pages confirm Free Plan expires after six months or credit exhaustion and eligible usage may be paid by credits; public IPv4 is $0.005/address-hour and gp3 storage is priced per provisioned GB-month. Therefore zero actual cost and zero credit consumption are unproven. No AWS operations and no Terraform plan were run.
- [ ] **Pending** Isolated cloud-specific Terraform/Ansible/Helm/GitOps code was not added. Though separate paths/default-disabled Terraform could reduce accidental apply risk, a real kubeadm+Bastion implementation necessarily encodes metered compute/storage/network dependencies and cannot meet the current acceptance gate. Unvalidated fragments would not be deployable evidence and could falsely imply zero-cost readiness. Continue only if the user relaxes the no-credit requirement or supplies verified no-credit allowances covering all required resources; then prepare isolated code and static validation for review, still without applying.
- [ ] **Pending** Argo CD, ECR publishing, Prometheus/Grafana deployment, bastion tunnels, and cloud kubeadm verification remain unimplemented and untested. Do not report AWS deployment readiness.

Verification notes: local `terraform version` reports v1.16.0. `terraform fmt -check -recursive infra/terraform` returned FAIL for existing `infra/terraform/dev/auto-eu-west-1.tfvars`, `main.tf`, and `terraform.tfvars`; no formatter was run and none of these files was changed. The two `.tfvars` files were not opened because they may hold local credentials. A first `rg` expression failed due PowerShell quoting; corrected `rg` search confirmed only the legacy `aws_instance` match and no cloud kubeadm/Bastion/observability components. No `terraform init`, `validate`, `plan`, or AWS CLI command was run.

## Isolated cloud configuration preparation — 2026-12-06T21:31:09+02:00

- [x] **Completed (static Terraform formatting only)** Prepare separate `infra/terraform/kubeadm/` root with a false cost-gate variable, optional metered resources disabled by default, and no legacy backend/state reference. `terraform fmt -check -recursive infra/terraform/kubeadm` passes. No init, validation, plan, apply, or AWS API operation was run.
- [x] **Completed (Helm render checks only)** Add `deploy/helm/cloud/ras-apis/` with 10 internal API Deployments and ClusterIP Services. `helm lint` passes; `helm template` rendered 10 Deployments and 10 Services. Images/secrets are placeholders; PostgreSQL TLS is unresolved.
- [x] **Completed (Helm render checks only)** Add cloud observability chart with 10 health probes, Prometheus alert, and a Grafana health dashboard. `helm lint` passes; template render and rendered dashboard JSON parsing pass. Depends on uninstalled Prometheus Operator and blackbox exporter; no Go `/metrics` endpoint is implemented by this chart.
- [x] **Completed (static configuration only)** Add Argo CD private ClusterIP values/application template and a manual build-only GitHub workflow. The workflow has `contents: read`, no AWS credentials, ECR push, deploy, Git write, or Argo sync.
- [ ] **Blocked** Ansible syntax-check cannot run in this Windows Python 3.14 environment: `ansible-playbook -i ansible/cloud/inventory.ini.example ansible/cloud/site.yml --syntax-check` raises `OSError: [WinError 87] The parameter is incorrect` inside `ansible.cli.check_blocking_io()` (`os.get_blocking(fd)`). YAML parsing passes, but that is not equivalent to Ansible syntax validation. Do not use WSL while local agent is recovering Docker/WSL.
- [ ] **Blocked** Cloud deployment remains prohibited/unverified under $0/no-credit gate. The cloud drafts are not deployed; no API, database TLS, bootstrap/migration execution, ECR pull auth, Bastion restricted kubeconfig, ingress, or AWS cost entitlement has been verified.

Verification notes: `helm version --short` reports v3.16.3; `terraform fmt -check -recursive infra/terraform/kubeadm` passes. Both cloud Helm charts lint successfully. `helm template` for APIs writes 10 Deployment and 10 Service resources to a temp directory; observability render produces a valid dashboard JSON ConfigMap. Python PyYAML parses the Ansible, Argo, values, and workflow YAML. A first YAML batch mistakenly included an INI inventory example and failed; rerun excluded the INI and all YAML files passed. Initial Grafana template lint errors (`service` placeholder, then Prometheus `$labels`) were escaped and now pass; raw dashboard source is templated and was validated after rendering. Initial raw JSON check likewise parsed Helm template syntax instead of rendered dashboard; the rendered ConfigMap JSON passes. No Terraform init/validate/plan/apply or AWS CLI/API command was run.

### Cloud draft final static recheck — 2026-12-06T21:33:05+02:00

- [x] **Completed (static recheck)** After fixing a workflow filename reference in cloud deployment docs, reran Terraform formatting check and Helm lint for both cloud charts; all pass. `git status` confirms changes are only new cloud/workflow/docs files alongside unrelated agent work; no existing cloud Terraform was modified.
- [ ] **Blocked** Ansible CLI syntax validation, AWS cost eligibility and all deployment/runtime checks remain blocked/unverified as documented above.

## Cloud draft resume — 2026-12-06T22:04:53+02:00

- [x] **Completed (configuration expanded; static checks pending)** Cloud Ansible now declares required inventory topology, persists swap-off, initializes kubeadm, installs Cilium with pinned chart version and required operator-verified compatibility/checksum inputs, creates 15-minute worker join tokens hidden by `no_log`, and installs Argo CD with private ClusterIP values. The unsafe copy of `admin.conf` to the Bastion was removed.
- [x] **Completed (Helm configuration added; static checks pending)** Add isolated cloud PostgreSQL StatefulSet with TLS-required server configuration, retained encrypted gp3 StorageClass/PVC, role bootstrap ConfigMap/Job, and centralized Goose migration Job. Set supported API DB connections to `sslmode=require`. Add Argo child applications for Prometheus/Grafana, blackbox exporter, ordered DB/migrations/API/observability.
- [ ] **Blocked** EBS CSI driver/controller IAM, ECR kubelet credential provider, restricted short-lived Bastion Kubernetes credentials/tunnels, HTTPS app ingress/controller IAM, PostgreSQL certificate verification, Argo repository credentials/root sync, and actual no-credit AWS allowance remain unresolved. No cloud runtime/deployment is claimed.
- [ ] **In progress** Native Ansible syntax-check pending local agent confirmation that WSL is idle; local agent reported WSL is currently building/deploying and must not be interrupted.

Cloud configuration is not deployment-ready. No AWS calls or Terraform init/validate/plan/apply have occurred.

### Cloud static review and validation — 2026-12-06T22:16:07+02:00

- [x] **Completed (static only)** `terraform fmt -check -recursive infra/terraform/kubeadm`; no provider initialization/schema validation, state, plan, or apply.
- [x] **Completed (static only)** `helm lint` and `helm template` for all four cloud charts (PostgreSQL, database jobs, ten APIs, observability); rendered YAML parsed, Grafana dashboard JSON parsed, and duplicate container environment keys checked.
- [x] **Completed (static only)** Final rendered resource counts: 10 API Deployments, 11 Services (10 APIs + PostgreSQL), 1 PostgreSQL StatefulSet, 1 retained/encrypted StorageClass, 1 PostgreSQL NetworkPolicy, 2 database Jobs, 10 health Probes, 1 PrometheusRule, 2 ConfigMaps. NetworkPolicy statically selects only Postgres ingress from the ten APIs and bootstrap/migration Jobs; no egress policy is present, so DNS is not constrained. Cluster behavior remains unverified.
- [x] **Completed (security review)** Removed cluster-admin kubeconfig copy to Bastion; scoped ECR image-pull permission to stack repositories, capped ECR tagged image retention at ten, and removed broad EBS CSI permissions from every node until controller IAM is designed.
- [ ] **Blocked (native Ansible syntax)** Windows Python 3.14 Ansible CLI fails with `OSError: [WinError 87]` on pipes and `[WinError 1]` under PTY in `os.get_blocking`. After local agent reported WSL safe, `wsl.exe -d Ubuntu -- ansible-playbook --version` returned `Wsl/Service/E_FAIL`; a later version-only launch hung >10s with no output and was interrupted (exit 1). Local agent and coordinator were informed; no further WSL attempts or shutdowns will be made. Playbook YAML parses, but this is not native Ansible validation.
- [ ] **Blocked / not tested** AWS cost eligibility and runtime deployment remain gated. EBS CSI controller IAM, ECR credential-provider on nodes, secure Ansible host connection path, restricted short-lived Bastion kubeconfig/DB tunnel, HTTPS ingress, PostgreSQL CA validation/backups, Argo repository credentials, Alertmanager receiver, and verified $0/no-credit entitlement remain unresolved. No AWS calls or Terraform init/validate/plan/apply occurred.

### Cloud worktree final check — 2026-12-06T22:17:28+02:00

- [x] **Completed (scope review)** Final `git status --short` shows the cloud artifacts only under new cloud-specific paths and no modified existing AWS/cloud files. Other agents have separate local/backend source changes and generated local build artifacts; they were not edited or removed.
- [x] **Completed (whitespace/HCL formatting)** `git diff --check` on cloud/docs paths and `terraform fmt -check -recursive infra/terraform/kubeadm` returned success with no output.
- [ ] **Blocked** Keep every cloud deployment stage pending until the blockers in the previous section are resolved and reviewed; strict $0/no-credit remains unproven.

## Docker recovery checkpoint — 2026-12-06T21:23:51+02:00

- [x] **Completed (copy verified, source preserved)** Create D: recovery copy after stopping WSL distros and Docker probes. Source-before, source-after, and copy SHA-256 matched (`B470F018...0200F8E7`).
- [x] **Completed (copy repaired and checked)** On the D: copy only, `e2fsck -p` replayed the journal and reported clean; subsequent `e2fsck -fn` exited 0 and reported filesystem state clean. Repaired image hash: `E1DB13DE...D3109D11`; original C: source hash remained unchanged.
- [x] **Completed (content inventory)** Read-only `ro,noload` mount found Docker root, 34 container metadata entries including Minikube, and existing PostgreSQL/project volumes; no volume contents or secrets were read.
- [ ] **In progress** Cut over Docker's configured C: image path to the verified repaired image. Docker Desktop and WSL are stopped. Preflight: C: free 7.36 GB; old image is 24.82 GB; available space after truncating old image is approximately 32.18 GB. D: repaired image remains untouched as rollback. Hash-check destination before starting Docker.
- [ ] **Blocked** Hyper-V Minikube fallback: driver and VM service exist, but current process lacks Hyper-V privileges; switch inspection is denied, and only 3.5 GiB RAM is free.

## Resume execution update — 2026-12-06T22:23:39+02:00

- [ ] **Blocked** Local image build and Kubernetes deployment. Docker/WSL are stopped after the Docker VHDX grew from 24,821,891,072 to 25,492,979,712 bytes and C: reached 0 bytes free; Docker VM logs report I/O errors and ext4 journal abort/remount read-only. The original Minikube profile did recover and node was Ready, but `ras-local` was not created and no application resources were applied. Do not restart Docker or build until C: has safe free space and current disk state is backed up/verified. The previous D: repaired image `D:\RAS-local-recovery\docker_data_verified_20261206_2105.vhdx` remains unchanged as rollback; current C: hash has not completed because the drive is full.
- [x] **Completed** Recover Docker filesystem on a verified copy and restart existing Minikube profile. Evidence: source-before/source-after/copy hashes matched before repair; `e2fsck -p` and subsequent `e2fsck -fn` on the D: copy completed clean; read-only inventory found the existing Minikube and project DB volumes; after cutover Docker Engine v29.8.0 and existing Minikube v1.37.0 node were Ready. This was temporary: host drive exhaustion caused the new failure.
- [x] **Completed (static only)** Prepare isolated AWS kubeadm/Bastion draft. Evidence: Terraform formatting, four Helm charts lint/render, YAML/dashboard JSON parse; ten API Deployments and Services rendered. No AWS call, Terraform init/validate/plan/apply, or provision occurred. Deployment is blocked by no-credit $0 cost proof and unresolved production controls.
- [ ] **Blocked** Live PostgreSQL, migrations, all-ten API rollout, JWT/API gateway, browser/Flutter integration and business workflow smoke tests. Image build stopped during Attendance dependencies before creating `ras-local`; no live application endpoint exists.
- [ ] **Pending** After safe disk capacity recovery, re-run preflight, warm Go dependencies with a configurable checksum-verified proxy and bounded concurrency, build images one at a time, deploy into `ras-local`, then verify every acceptance criterion. Preserve the original C: source and D: repaired rollback.
- [ ] **Blocked** AWS deployment remains prohibited by strict $0/no-credit policy; no cost guarantee or deployment access endpoint is established. Keep the cloud deployment unprovisioned.

## Local Docker disk follow-up — 2026-12-06T22:28:12+02:00

- [x] **Completed** Hash current C: Docker data disk after stopping Docker/WSL. Evidence: SHA256 `C1532213089F5155656BF30F30859077259E03896346AD6910DB5A15C842B3F6`, length 25,492,979,712 bytes; process check found only `wslservice.exe` among Docker/WSL/build processes.
- [x] **Completed** Confirm D: repaired rollback still matches its recorded hash `E1DB13DEB4C323E1FCAE22428BAA1C9E086CF592C56F30A5CFAC0C68D3109D11`.
- [ ] **Blocked** Current C: image backup/repair: C: free space readings conflict (`Get-Volume` previously 0, later `Get-PSDrive` 5,655,826,432 bytes), while D: has only 17,799,159,808 bytes free; neither can hold an additional full 25.5 GB image. Preserve both existing files and do not restart Docker or repair in place. Obtain separate storage and create/verify a backup of current C: before more filesystem operations.
- [ ] **Blocked** Local deployment remains stopped before Kubernetes apply: Attendance build failed with ext4/BuildKit read-only errors; no `ras-local` resources exist. Re-attempt only after current disk is safely backed up and recovered, and host storage capacity is sufficient.

### Status correction — 2026-12-06T22:29:31+02:00

The earlier Docker recovery checkpoint's “In progress” cutover line is superseded: cutover to the hash-verified repaired D: copy completed and the existing Minikube node was Ready. The later host-disk exhaustion then caused a new ext4 I/O/journal failure. Current status is Docker/WSL stopped, `ras-local` absent, current C: VHDX SHA256 `C1532213089F5155656BF30F30859077259E03896346AD6910DB5A15C842B3F6`, D: rollback unchanged at `E1DB13DEB4C323E1FCAE22428BAA1C9E086CF592C56F30A5CFAC0C68D3109D11`; do not restart until current C: is backed up and C: has verified safe capacity.

## Local deployment handoff — 2026-12-06T22:35:37+02:00

- [x] **Stopped by instruction** Local recovery/deployment is halted. Do not start Docker/WSL/Minikube, build images, inspect/repair/copy/hash/modify either VHDX, or deploy local Kubernetes workloads.
- [x] **Preserve data** Last recorded C: VHDX SHA256 `C1532213089F5155656BF30F30859077259E03896346AD6910DB5A15C842B3F6` (25,492,979,712 bytes); D: repaired rollback SHA256 `E1DB13DEB4C323E1FCAE22428BAA1C9E086CF592C56F30A5CFAC0C68D3109D11`. Both remain untouched since their last verified state.
- [ ] **Not deployed** `ras-local` and the RAS workloads were not created; no local PostgreSQL/API/gateway/Flutter live verification completed.
- [ ] **In progress (static cloud app prep only)** Agent ownership: local agent owns `deploy/helm/cloud/{postgres,database-jobs,ras-apis,argocd,observability}`, ECR image publishing/workflow, app smoke/integration code/docs; AWS agent owns Terraform, cloud Ansible infrastructure/bootstrap, network/IAM/Bastion/kubeadm, and cost docs. No AWS operation, plan, or provisioning is authorized.

## AWS regional cost evidence — 2026-12-06T22:39:01+02:00

- [x] **Completed (price-list estimate only)** Cost-gate report now calculates a full-draft on-demand lower bound of approximately **$306.97 per 730-hour month** in `eu-west-3`: 1 `t3.small`, 3 `t3.large`, 175 GiB gp3, one NAT Gateway plus its public IPv4, one ALB plus its minimum two public IPv4 addresses. Read-only AWS Price List Query API results confirmed regional EC2, gp3, and ALB rates; NAT rate is a third-party rendering of AWS public Price List data because the filtered public query did not return that product. It excludes variable NAT bytes, ALB LCU, egress/inter-AZ transfer, burst CPU credits, ECR image storage/transfer, backups/snapshots, logs, taxes, and account-specific treatment. This is a floor, not an account quote.
- [ ] **Blocked** Strict `$0` out-of-pocket/no-credit AWS target fails against the current always-on draft: the list-price floor is nonzero before excluded charges. No finite/promo credits may be used; account-specific no-credit quotas remain unverified. AWS deployment and plans remain prohibited. Terraform defaults remain disabled and intentionally cannot bootstrap the system.
- [x] **Completed (static checks)** `terraform fmt -check -recursive infra/terraform/kubeadm` and `git diff --check -- docs/aws-kubeadm-cost-gate.md infra/terraform/kubeadm ansible/cloud` returned exit code 0. No provider init/schema validation, plan, apply, AWS call, or WSL operation was run.

## AWS price-list correction — 2026-12-06T22:44:11+02:00

- [x] **Completed (public pricing catalog only)** Read-only `aws pricing get-products` confirmed `eu-west-3` rates for t3.small ($0.0236/hour), t3.large ($0.0944/hour), gp3 ($0.0928/GB-month), ALB ($0.02646/hour), and ALB LCU ($0.0084/LCU-hour). NAT product was not returned by the Paris AmazonVPC filter and stays labeled as third-party Price List-rendered.
- [x] **Corrected estimate** At configured deployment counts, 730-hour lower bound is $306.97/month: EC2 $223.964 + gp3 $16.24 + NAT fixed hourly $36.50 + three public IPv4 addresses $10.95 + ALB $19.3158. Excludes NAT bytes, ALB LCUs, transfer, CPU credits, images, snapshots/backups, logs, tax, and other variable charges.
- [ ] **Blocked** Existing account review documents finite promotional credits and does not verify no-credit recurring allowances for this topology. Credits remain forbidden; AWS deployment remains blocked and no plan/apply was run.

## Cloud application preparation — 2026-12-06T22:45:08+02:00

- [x] **Completed (static)** Cloud PostgreSQL, DB bootstrap/migration, ten-API and observability Helm charts linted/rendered. Evidence: `helm lint` passed all four chart directories; rendered 10 API Deployments and 10 private ClusterIP Services, one shared PostgreSQL StatefulSet/NetworkPolicy, two DB Jobs, 10 blackbox health Probes and one PrometheusRule.
- [x] **Completed (static)** Fixed bootstrap ConfigMap/roles/Goose ordering and configured Argo Application health for App-of-Apps sync waves. Evidence: render shows PreSync hook weights -1/0/10; PyYAML validation shows six Argo child Applications with expected waves; runtime Argo sync is untested.
- [x] **Completed (static)** Parameterized cloud image registry/repository/tag values and aligned ten app image names with ECR repository names; central kitchen maps to `ras-central-kitchen-api`. CI runs tests/builds for 10 services and builds Goose image on PR/main/manual dispatch. Evidence: workflow parsed; Dockerfiles/modules present; `push: false`, no AWS credentials/OIDC/ECR publish/deploy/sync.
- [ ] **Blocked** ECR image publishing, Argo sync, and cloud deployment: no AWS calls/plan/apply allowed; $0/no-credit account eligibility is unproven and exact publish/deploy operation has no approval.
- [ ] **Blocked** Go module unit tests and builds in this phase: native Go CLI unavailable on Windows; WSL prohibited while Docker recovery is stopped. No Go application source was edited by this phase.
- [ ] **Blocked** Database, runtime API health/auth/business flows, Grafana dashboard/alert delivery, and Flutter E2E remain untested; no deployment or endpoints exist. Documented frontend API gaps remain (sales list/history, attendance history, pricing, cost analytics).
- [ ] **Pending** Address TLS certificate verification, safe Bastion DB/kubeconfig path, ECR node pulls, API HTTPS ingress, Alertmanager receiver, and cost gate before any cloud deployment.

## Final application-layer handoff — 2026-12-06T22:46:56+02:00

- [x] **Verified statically** DB hook order and rerun behavior: bootstrap ConfigMap PreSync wave -1, roles Job wave 0, Goose migration Job wave 10; all use `pre-install,pre-upgrade` and `before-hook-creation`.
- [x] **Verified statically** Four cloud Helm charts lint and render; YAML/config checks pass; workflow builds/tests 10 Go services plus shared Goose migration image with ECR publish disabled.
- [ ] **NOT TESTED** Go tests/builds: `Get-Command go` returned no Go executable; WSL use is prohibited during local recovery stop.
- [ ] **Blocked** Cloud ECR publish, Argo sync and runtime deployment: no verified $0/no-credit eligibility or exact operation approval; no AWS operations were made.
- [ ] **Stopped by instruction** Local Docker/WSL/Minikube recovery remains halted; preserve the last verified C: and D: VHDX hashes recorded above without any further touch.

## Final cloud chart verification — 2026-12-06T23:01:45+02:00

- [x] **Verified statically** Cloud app charts: `helm lint` passed postgres, database-jobs, ras-apis, observability, and argocd/applications; Helm renders passed for each plus API ingress disabled/enabled with placeholder certificate ARN.
- [x] **Verified statically** PostgreSQL TLS wiring: `verify-full`, FQDN `postgres.ras.svc.cluster.local`, external server TLS Secret and client CA Secret mounts for all ten APIs and both DB Jobs. Runtime certificate/SAN validation not run.
- [x] **Verified statically** Goose ordering: bootstrap ConfigMap / roles / migration waves -1/0/10 and `before-hook-creation`. Argo child Applications use a shared repository URL/revision and restored Application health; root App bootstrap awaits Agent B's guarded Ansible task.
- [x] **Prepared, disabled** Public HTTPS ALB Ingress: default `ingress.enabled=false`; enabled template uses 8 hosts, HTTPS 443/HTTP redirect, external certificate ARN. No ALB/controller/DNS created; enabling may incur costs and remains blocked by strict $0 gate.
- [x] **Configured, external dependency** Alertmanager webhook receiver references `ras-alertmanager-webhook` Secret. Secret and egress are absent, so notification delivery is not complete.
- [x] **CI, build-only** GitHub workflow tests/builds 10 Go services plus Goose on PR/main/manual; all image builds use `push: false`; no AWS credentials/OIDC/ECR publish/Argo sync.
- [ ] **NOT TESTED** Go tests/builds: no Windows Go executable; WSL prohibited. No SQL/runtime, TLS, ECR push, Argo sync, API health/auth/business, Grafana/Alertmanager delivery, backup/restore, or Flutter integration tests.
- [ ] **Blocked** Cloud deployment: no verified no-credit $0 eligibility or exact user approval; required secrets, ECR pull identity, EBS CSI/OIDC webhook, API ingress controller/certificate/DNS, CORS, backup plan, and endpoint gaps remain.
- [x] **Stopped by instruction** Local Docker/WSL/Minikube remain stopped; preserve both previously recorded Docker VHDX images without touching.

## Guarded Argo bootstrap interface — 2026-12-06T23:03:47+02:00

- [x] **Coordinated (source inspected, not syntax/runtime tested)** Root Argo Application bootstrap uses false-by-default enable and approval flags. Requires HTTPS repo URL, cost-gate acknowledgement, external `argocd/ras-gitops-repository` Secret with the standard repo label, and exact URL match; secrets are not logged or stored in Git.
- [ ] **Blocked/NOT EXECUTED** Root app apply and Argo sync remain off until zero-cost proof, secret provisioning and exact operation approval; Agent B's Ansible syntax/runtime validation remains pending.

## Gated Bastion and storage identity preparation — 2026-12-06T23:04:59+02:00

- [x] **Completed (static configuration)** Optional EBS CSI controller IAM role now has exact service-account OIDC trust and tag-scoped AWS `AmazonEBSCSIDriverPolicyV2`; disabled by default and not attached to kubeadm node roles. Evidence: `terraform fmt -check` passes. Remaining OIDC discovery/provider/webhook and driver install are not configured; policy tag is not per-cluster isolation when multiple clusters share an AWS account.
- [x] **Completed (static configuration)** Bastion Ansible access uses a one-hour `ras-bastion-observer` token, namespaced read/log/port-forward access, cluster metadata read only, no secret reads or workload writes; token is `no_log`, kept in Ansible process memory, and kubeconfig only written root:0600. PowerShell SSM shell and local-port-forward scripts parse.
- [x] **Completed (fail-closed GitOps bootstrap)** Argo root Application application is optional and defaults off; when enabled it requires exact-operation acknowledgment, HTTPS non-placeholder URL and an external repository Secret whose type, URL, username and password fields are checked without printing credentials; secret URL must exactly equal source URL. No root Application was applied.
- [ ] **Blocked / not tested** Terraform has not initialized, provider-validated, planned or applied. Ansible native syntax/runtime blocked by Windows/WSL tool failures. No AWS resources, caller IAM, cluster, EBS volumes, ingress, database, Grafana/Argo or app deployment were provisioned. The approximate public list-price floor remains $306.97/month; no-credit allowance is not proven and finite credits are barred.
- [ ] **Pending** AWS operator-policy attachment, SSM Ansible transport, public kubeadm OIDC/JWKS/webhook, EBS CSI driver release/install, verified PostgreSQL CA/client SAN and backups, HTTPS ingress/controller IAM, external Argo/Alertmanager secrets, and runtime service acceptance.

## AWS-only resume review — 2026-12-06T23:06:19+02:00

- [x] **Completed (coordination/static review)** Both cloud agents completed isolated drafts and appended status. App charts/workflow static verification and infra Terraform-format/YAML/RBAC/PowerShell static checks are recorded in their logs.
- [ ] **Blocked** AWS deployment/plan/ECR publish: public-price floor is about .97/month before variable costs; no-credit entitlement is unverified and finite credits are prohibited. No AWS resource operation or Terraform plan was run.
- [ ] **NOT TESTED** Live application, PostgreSQL/migrations, ECR pull, kubeadm, Argo sync, monitoring delivery, Flutter integration, Go tests, and native Ansible validation.
- [x] **Stopped by instruction** Local runtime recovery/deployment remains halted; Docker/WSL/Minikube and both preserved VHDX images were not touched during this resume.

## Account-specific AWS Free Tier audit — 2026-12-06T23:43:48+02:00

- [x] **Completed (read-only)** Queried account plan state, Free Tier usage API, Cost Explorer, all 17 enabled regions for the listed EC2/EBS/EIP/NAT/ELB/ECS/EKS/RDS/EFS/ElastiCache/OpenSearch/ECR/CloudFormation/Lambda/CloudWatch/DynamoDB resources, plus Resource Explorer in six indexed regions and direct dependency APIs. No AWS mutation occurred.
- [x] **Completed (evidence)** Free plan ACTIVE; $99.280351 plan credits remain until 2027-02-02 15:16:41 UTC. The usage API returned Glue, CloudWatch, KMS rows only; account-specific remaining allowances for EC2/EBS/ECR/ELB/RDS are unverified. Do not count credits under the existing project rule.
- [x] **Completed (cleanup analysis)** Identified the ECS service/CloudFormation stack, active public ALB/HTTP listener/empty target group, ALB-managed IPv4, and exact service-to-target-group-to-ALB dependencies. Prepared cleanup order in `docs/aws-free-tier-audit.md`; no delete was run.
- [ ] **Blocked (owner approval)** Deletion affects public endpoint and AWS resources. Wait for explicit approval of the exact stack/service, cluster, ALB/IP and target-group sequence before any change. Preserve ECR images, CloudWatch logs, AMI/EC2 and RDS snapshots pending separate data-retention approval.
- [ ] **Blocked (complete account-wide assurance)** Resource Explorer indexes only six regions, and Cost Explorer estimates do not reconcile to public ALB rates. The audit identifies gaps and does not claim every AWS service/resource is enumerated or $0 use is guaranteed.

### Audit report correction — 2026-12-06T23:53:19+02:00

Historical correction note (superseded as to policy): the earlier strict `$0/no-credit` requirement was incorrect. The `$306.97/month` full-topology estimate and ALB figures are standard list-price examples, not proof that a Free Tier allowance is exceeded. Account eligibility and usage remain to be verified. Supplemental regional scan for CodeBuild/RDS clusters/FSx/Redshift/SNS/SQS/Secrets Manager/API Gateway/Backup/alarms timed out and is incomplete. No AWS mutations occurred.

## Latest AWS deployment-only teardown instructions — 2026-12-06T23:58:39+02:00

- [x] **Confirmed (instruction precedence)** Latest request supersedes cleanup proposal: preserve all resources present in the AWS audit. Do not delete or modify existing ECS/CloudFormation/ALB/EIP/ECR/log/snapshot/VPC/IAM resources.
- [ ] **Blocked (Free Tier evidence + approval gate)** EC2/EBS/ECR/ELB/RDS account eligibility and aggregate usage are not fully verified. Account review found account creation on 2026-07-31, ACTIVE Free plan through 2027-02-02, no EC2 usage allowance row, and a credit-based EC2 activity reward. Instance-type labels and credit rewards do not establish account allowance. Do not provision/publish/deploy until evidence and exact approval are present.
- [ ] **In progress (non-billable validation)** Run static cloud configuration validation and Go tests only if native tools are available; no Docker/WSL/Minikube.
- [ ] **Pending** Any later cleanup may target only explicitly identified resources created by a separately approved temporary deployment; none currently exist.

## AWS continuation validation — 2026-12-07T00:09:59+02:00

- [x] PASS — Terraform static schema validation: terraform validate reported valid configuration. No plan or AWS operation executed.
- [x] PASS — Helm static validation: linted and rendered postgres, database-jobs, ras-apis, observability, argocd/applications.
- [x] PASS — Rendered resource assertions: parsed YAML; confirmed 10 API Deployments, 10 ClusterIP Services, and PostgreSQL EBS StorageClass tag configuration.
- [x] PASS — YAML parsing: PyYAML parsed cloud Ansible YAML and build-only GitHub workflow. This is not native Ansible semantic/runtime validation.
- [x] PASS — Go tests/format: all ten modules and focused reruns passed in previous logged verification; changed Go files pass focused gofmt check.
- [ ] BLOCKED — AWS deployment/publishing: account-specific EC2/EBS/ECR/ELB/RDS allowance evidence is incomplete. No Terraform plan/apply, AWS mutation, ECR publish, or deployment occurred. Do not count promotional credits as Free Tier allowances.
- [ ] NOT TESTED — runtime/cloud acceptance: kubeadm, ECR pulls, PostgreSQL, migrations, APIs, ingress, Argo sync, monitoring, Bastion, and application endpoint were not deployed or runtime tested.
- [ ] BLOCKED — native Ansible validation: only YAML parse is available; native Ansible syntax/runtime has not passed.
- [x] Preserved: all resources listed in the account audit were left untouched. Automatic teardown was not run because this task created no AWS resources.


## Mandatory AWS Free Tier policy correction — 2026-12-07T11:36:48+02:00

The previous strict $0 actual-cost/no-credit-usage deployment restriction was an incorrect instruction and is superseded. The rule is to keep total AWS usage within the actual account's applicable Free Tier eligibility and usage limits. Normal charges covered by those allowances are acceptable. Promotional credits must not pay for usage outside Free Tier. Verify service and resource eligibility, region, account allowance, remaining quota, and aggregate usage; investigate eligible alternatives before declaring a component blocked. Preserve the audited pre-existing AWS resources. No AWS resources were created, changed, or deleted for this policy correction.

## AWS policy correction — 2026-12-07T11:40:14+02:00

- [x] **Completed — policy corrected:** Replaced active strict-$0 deployment wording with actual AWS Free Tier eligibility, regional/account limits, remaining usage, and aggregate usage verification. Nonzero list prices are acceptable when usage is covered by an applicable allowance. Promotional credits must not cover usage outside allowances.
- [x] **Completed — account review refreshed read-only:** `aws freetier get-account-plan-state --region us-east-1` and `aws freetier get-free-tier-usage --region us-east-1`; account FREE/ACTIVE. API rows returned for Glue, SQS, CloudWatch, and KMS; no EC2/EBS/ECR/ELB/RDS rows. Missing rows are unresolved eligibility, not an automatic denial.
- [x] **Preserved history:** Older checklist conclusions remain as the historical record of earlier instructions and are explicitly marked superseded by the incorrect strict-$0 instruction.
- [ ] **Pending:** Verify account creation/legacy offer status, current EC2/EBS/ECR/ELB/public IPv4/RDS/data-transfer/NAT/snapshot/monitoring offers, regional eligibility and whole-stack aggregate usage. Investigate eligible alternatives before deciding feasibility.
- [x] **No AWS mutations:** No resource creation, modification, deletion, Terraform plan/apply, publish, or deployment occurred. No commit or push.

- [x] **Final validation — 2026-12-07T11:42:19+02:00:** Terraform fmt/validate, five Helm lint/render checks, Ansible/workflow YAML parsing, `git diff --check`, and active-IaC obsolete-gate `rg` scan passed. No AWS mutation, plan/apply, commit, or push occurred.
- [x] **Documentation accuracy corrected — 2026-12-07T11:43:19+02:00:** Terraform draft docs now accurately state backend-disabled init/validate passed and no plan/apply or AWS mutation occurred.

## RAS AWS execution readiness — 2026-12-07T12:25:28+02:00

- [ ] **In progress:** Read-only account-specific Free Tier investigation; preserve all audited resources.
- [ ] **In progress:** Validate isolated kubeadm Terraform, Ansible, Helm, Argo, monitoring and CI/CD readiness without AWS mutation.
- [ ] **In progress:** Run backend tests/contracts and report functional blockers.
- [ ] **Blocked pending evidence and approval:** AWS plan/apply, ECR publication, CI provisioning/deployment, and any resource change.
- [ ] **Pending:** Live kubeadm cluster, ten APIs, shared PostgreSQL, monitoring and Flutter integration; no deployment is claimed.

## AWS deployment implementation review — 2026-12-07T12:35:42+02:00

- [x] **Completed (read-only evidence)** Account review: ACTIVE Free plan, account created 2026-07-31, plan expires 2027-02-02; usage API lists Glue/SQS/CloudWatch/KMS only, and EC2/RDS activities award credits. Regional `free-tier-eligible` EC2 labels are not account-allowance proof. See `docs/agent-logs/codex-aws-free-tier-review.md`.
- [x] **Completed (static cloud validation)** Isolated Terraform fmt/validate, five Helm chart lint/template, ingress render, YAML parses, and rendered API/database/Argo/monitoring shape passed; see `codex-cloud-static-review.md`.
- [x] **Completed (backend test evidence)** Uncached Go tests passed in all ten modules. Central Goose migration review found explicit app-role grants and Helm job ordering; live PostgreSQL privileges/CRUD remain NOT TESTED. Sales list routes were implemented with tests and are documented in the sync file.
- [x] **Completed (backend contract/tests)** Implement paginated Sales/shift/discount histories and Attendance history with CEO/branch-manager role and branch scope. Evidence: fresh `go test -count=1 ./...` passed in the Sales and Attendance modules; API contracts recorded in `docs/AI_FRONTEND_BACKEND_SYNC.md` and `services/attendance-api/docs/API_CONTRACT.md`.
- [ ] **Blocked (verified eligibility)** No EC2 instance-hour allowance for this account has been established without relying on credits. This blocks deployment on the required EC2+kubeadm architecture for now. Verify offer/account usage and aggregate EBS/public IP/network/image/monitoring limits, then re-evaluate. This is an evidence blocker, not a list-price or strict-$0 blocker.
- [ ] **Pending (implementation)** Cloud workflow remains test/build only; ECR publishing, Terraform/Ansible provisioning, cluster bootstrap, Argo sync, and deployment health checks are not implemented. Placeholders, EBS CSI, private host transport, ingress/HTTPS, API metrics, Flutter source/hosting, and external secrets remain unresolved.
- [ ] **Not tested (runtime)** No AWS plan/apply, image publication, or deployment; no live PostgreSQL, ten API health/auth/workflow, Argo sync, Prometheus scrape, Grafana dashboard, frontend endpoint, or end-to-end check was run. All resources in the existing AWS audit remain untouched.

## Attendance history API — 2026-12-07T12:42:06+02:00

- [x] **Completed (source and module tests)** Implement `GET /api/v1/attendance/history` with pagination, filters, JWT role/branch enforcement, and nested deduction data. Evidence: `go test -count=1 ./...` passes in `services/attendance-api`; shared API contract updated.
- [ ] **Not tested** Live SQL execution, PostgreSQL privileges/CRUD, generated Swagger output, and frontend E2E remain unverified.

## Full backend and frontend test pass — 2026-12-07T12:47:22+02:00

- [x] **PASS** Uncached `go test -count=1 ./...` across all ten Go modules: Auth, Branch, Attendance, Central Kitchen, Menu, Sales, Cost, Transfer, Reports, Inventory.
- [x] **PASS** Flutter `flutter test`: all 45 tests passed in `RAS-Mobile-Frontend-ui-ux` on branch `integration/ras-mobile-app`.
- [ ] **FAIL (informational lint findings)** Flutter `flutter analyze` exited 1 with three info diagnostics: `web` imported but undeclared in `lib/core/utils/file_saver_web.dart`, and deprecated `value` properties in two Supply screens. No Flutter files were modified because Antigravity owns them.
- [ ] **NOT TESTED** Flutter-to-live-backend integration and full E2E: no backend/DB runtime or AWS deployment is available.
- [x] **Preserved** Existing dirty Flutter worktree and backend changes; no commit/push or resource changes.

## Cloud eligibility and web build update — 2026-12-07T12:50:05+02:00

- [x] **Completed (read-only AWS evidence)** Second eligibility review confirms no verified EC2 instance-hour allowance independent of credits; generic Always Free candidates (ECR Public/aggregate transfer) do not solve compute. See `docs/agent-logs/codex-aws-eligibility-resume.md`. Existing AWS resources preserved; no plan/mutation.
- [x] **Completed (backend defect fix)** Sales optional UUID filters now use typed nullable predicates instead of comparing UUID columns with empty-string sentinels. Evidence: fresh all-ten-module Go test run passed; focused binder test added.
- [x] **Completed (frontend build)** `flutter build web` succeeded on `integration/ras-mobile-app`; no frontend source was modified. Output is generated locally and not a live hosted endpoint.
- [ ] **Not tested / remaining** Flutter analyzer has 3 info findings; SQL integration, API E2E, Flutter-to-backend connectivity, and hosted frontend remain untested.
- [ ] **Blocked (AWS eligibility)** EC2 compute allowance is not verified; required EC2+kubeadm deployment cannot proceed under the Free Tier policy. Cloud review also finds conflicting ALB ownership, no EBS CSI/OIDC path, local-only Terraform state, no private Ansible transport, missing Flutter chart/artifacts in this repo, and placeholder secrets/image/repo values.

## Final implementation gate — 2026-12-07T12:51:36+02:00

- [x] **Completed (parallel review integration)** AWS eligibility, cloud delivery, and backend API agents completed with individual evidence reports; all changes were reviewed, no overlap to shared docs.
- [x] **PASS** Fresh `go test -count=1 ./...` loop completed for all ten backend modules after Sales nullable-UUID fix.
- [x] **PASS** Flutter `flutter test` (45/45) and `flutter build web` passed. `flutter analyze` remains FAIL on 3 informational diagnostics; no Antigravity-owned source changed.
- [ ] **Blocked** AWS app deployment: verified EC2 Free Tier compute allowance independent of promotional credits is absent; no apply/publish/deploy executed. Region is `eu-west-3`; do not switch regions or use credits as a workaround.
- [ ] **Not tested** Live DB, migrations, API health/workflows, kubeadm, persistent volumes, Argo sync, Prometheus/Grafana data, HTTPS access, and frontend E2E.
- [ ] **Pending** Resolve ingress ownership, EBS CSI/OIDC, GitHub runner/private-host Ansible transport, remote state and protected deployment stages, Flutter artifact/chart handoff, and business definitions for Cost analytics/pricing.

- [x] **Static Terraform correction — 2026-12-07T12:27:14+02:00:** SSM policies now scope Project and DeploymentSession tags consistently; removed stale NOT-PROVEN-ZERO tag values; corrected the promotional-credit matrix row. Verification: Terraform fmt/validate, mismatch scan, git diff --check pass. No AWS plan or operation.

## Deployment execution continuation — 2026-12-07T12:59:50+02:00

- [x] **PASS (fresh)** Portable Go test loop, `go test -count=1 ./...`, passed for all ten service modules.
- [x] **PASS (fresh)** `terraform fmt -check -recursive infra/terraform/kubeadm` and `terraform -chdir=infra/terraform/kubeadm validate -no-color` passed; no plan was generated.
- [x] **PASS (fresh)** Helm lint passed for all five directories containing `Chart.yaml`. A first discovery loop also attempted `deploy/helm/cloud/argocd/`, which is an Argo manifest directory, not a Helm chart; corrected selection had no failures.
- [x] **PASS (fresh)** `git diff --check` passed with existing line-ending warnings only.
- [x] **Completed (implementation)** Cloud agent aligned Bastion SSM tag-scoped access conditions by adding Project, DeploymentSession and Owner tags to the Bastion, control plane and worker EC2 instances; Terraform format/validation passed.
- [ ] **Blocked (AWS eligibility / authorization)** Read-only account refresh shows Free plan active until 2027-02-02, credits are finite and excluded, and eligible-instance labels are not an instance-hour allowance. No account-specific EC2 allowance independent of credits is verified. Repository policy also requires exact-operation approval before Terraform/AWS mutations. No plan, apply, publish or deploy occurred.
- [ ] **Blocked / not tested (runtime)** Backend agent found Docker Engine unreachable and no local PostgreSQL listener; no Postgres-backed migration/API tests or live Kubernetes checks are possible in the current runtime. Cloud workflow and ingress/storage/Ansible/frontend hosting blockers remain.
- [ ] **Preserved** Existing AWS inventory, all uncommitted project work, frontend-owned files and branches; no AWS resource mutation, commit or push.

## Integration and static validation continuation — 2026-12-07T16:21:59+02:00

- [x] **PASS (fresh)** `go test -count=1 ./...` and `go build ./...` passed in all ten Go modules after current Transfer/Supply backend changes.
- [x] **PASS (fresh)** `terraform fmt -check -recursive infra/terraform/kubeadm` and backend-disabled initialized Terraform `validate` passed; no plan/apply occurred.
- [x] **PASS (fresh)** `helm lint --strict` and `helm template` passed for all five actual cloud charts. Ingress now has a single owner: Argo child app installs Traefik with NodePort 30080, API ingress class routes to it, and health route supports existing Terraform ALB target health check.
- [x] **PASS (safe CI addition)** Manual cloud workflow now also validates Terraform, cloud Helm charts and Ansible/workflow YAML; it retains no AWS credentials, publish, plan, or deployment steps.
- [x] **PASS (backend implementation)** Added Transfer read/review compatibility routes and Central Kitchen Supply read/receive/reject aliases with focused unit tests; existing authorization and state transitions retained. Removed a fabricated Supply source UUID from compatibility response.
- [ ] **Blocked / not tested** PostgreSQL/Goose runtime, API smoke and Flutter E2E remain untested because Docker Engine is unavailable and no Postgres listener is present. Current frontend write workflows remain mismatched in Sales, Transfer create/send/receive, and Supply create/execute/reject-reason; Cost analytics lack agreed accounting contracts; Pricing is mock-backed.
- [ ] **Blocked (AWS deployment)** Current account read-only evidence still does not verify EC2 instance-hours in `eu-west-3` without promotional credits. No Terraform plan, AWS mutation, image publish, or deployment was run; all audited resources remain preserved.
- [x] **Preserved** Existing backend/frontend changes, branches, and AWS inventory; no commit, push, merge, or history rewrite.

## EC2 replacement search — 2026-12-07T16:33:46+02:00

- [x] **Completed (read-only search)** Rechecked current account Free Tier plan/usage, target-region instance eligibility metadata, EC2 inventory, EBS inventory, public IP inventory, and AWS official Free Tier/EC2/Lightsail terms.
- [ ] **Blocked (eligible compute)** No account EC2-hours allowance independent of promotional credits was found. EC2 eligible-type labels are not account entitlements. Current Free account has Always Free offers only; the EC2 benefit for this account creation cohort is credits. Lightsail new-account offers are credit-based and normal instances are metered. No AWS service was substituted because no verified Always Free option can provide the required persistent kubeadm-on-EC2 compute.
- [x] **Preserved** Existing resources (including the existing EIP), and no Terraform plan, AWS mutation, credit use, publish or deploy occurred.

## Deployment attempt — mandatory RDS Free Tier gate — 2026-12-07T16:55:15+02:00

- [x] **Completed (read-only verification)** Rechecked account Free Tier plan/usage, target-region EC2/RDS inventory and current EC2/RDS offers. AWS RDS documentation states new-plan RDS db.t3.micro/db.t4g.micro use credits; legacy 750h/20GB RDS offer is restricted to accounts activated before 2025-07-15. Account has no verified EC2 or RDS allowance independent of credits.
- [ ] **Blocked (AWS deployment)** Required EC2+kubeadm and newly mandated RDS PostgreSQL cannot be certified within allowed allowances. No Terraform plan/apply, GitHub deploy invocation, ECR publish, AWS create/change, or resource deployment occurred. Also retain exact-operation approval and full-plan review gates from AGENTS.md.
- [x] **Preserved** Existing AWS resources and all worktrees; no AWS mutation.

## Owner EC2 screenshot and RDS deployment gate — 2026-12-07T17:01:51+02:00

- [x] **Inspected** Owner screenshot: console lists selected EC2 instance types as Free Tier eligible; it shows type labels and list-price rates, not account remaining-hour usage.
- [ ] **Blocked (EC2 allowance evidence)** Owner states hours are available, but current Free Tier usage API provides no EC2 hour/remaining allowance row. Do not infer account quota from instance-type label alone.
- [ ] **Blocked (required RDS)** Current RDS Free plan offer uses credits for db.t3.micro/db.t4g.micro; legacy 750-hour offer excludes this post-2025 account. No no-credit RDS allowance verified.
- [ ] **Pending implementation** Current Terraform/Helm target deploys PostgreSQL in Kubernetes; Terraform has no RDS resource and workflow does not deploy. No AWS plan or mutation occurred.
- [x] **Preserved** Existing AWS resources.

## Deployment execution status — 2026-12-07T23:36:39+02:00

- [x] **Completed (verification only)** Fresh tests and builds for all ten Go APIs. Evidence: ackend_verify ran go test -count=1 ./... and go build ./... in each service module; all passed. No database-backed/live API integration claim.
- [x] **Completed (static validation only)** Isolated Terraform formatting/validation and lint/template for all five cloud Helm charts passed (cloud_static). No infrastructure was applied.
- [ ] **Blocked — AWS provisioning** Current account plan is Free/Active, but no account EC2/RDS Free Tier allowance for the proposed usage is verified; screenshot labels alone do not establish account allowance. The account's new Free plan has credits, which cannot be used as allowances. No resources were created and existing resources remain unchanged.
- [ ] **Blocked — complete hosted fallback** The cloud charts currently use in-cluster PostgreSQL; a genuinely free external Postgres/compute fallback needs an eligible account/path and credentials. No alternate-provider credentials were present locally. No deployment-capable workflow has been run.
- [ ] **Pending — runtime acceptance** Database, migrations, ten live APIs, auth, mobile-to-API integration, Android APK, monitoring and end-to-end workflows remain unverified against a deployed environment.

## Backend deployment workfiles — 2026-12-07T23:54:09+02:00

- [x] **PASS (static)** Terraform formatting and validation: `terraform fmt -check -recursive infra/terraform/kubeadm`; `terraform -chdir=infra/terraform/kubeadm validate -no-color`.
- [x] **PASS (static)** All five cloud Helm charts passed `helm lint --strict` and `helm template`.
- [x] **PASS (static)** Python YAML parsing passed for cloud Ansible, GitHub workflows, and plain cloud YAML (Helm templates excluded).
- [ ] **Blocked (Ansible syntax)** Windows `ansible-playbook --syntax-check` fails before parsing due Python 3.14 `WinError 87`; Linux syntax-check was added to the GitHub validation workflow but has not run.
- [ ] **Not deployment-ready / Free Tier not verified** The optional runtime Terraform resources (EC2, EBS, NAT/EIP, private ECR, optional ALB/public IP) and PostgreSQL chart PVC are not verified as covered by this account's applicable Free Tier allowance. The default Terraform example does not enable runtime resources and its Free Tier interlock blocks planning.
- [ ] **Pending** GitHub workflow remains test/build/config-validation only; no Terraform provision, Ansible execution, image publish, Helm deployment, Argo sync, backend runtime, or database-backed API test was run. Image registry/tag placeholders remain.
- [x] **Updated** Argo root and child charts now reference the verified public repository URL; public repo access no longer requires an external Git Secret by default. Private repo Secret validation remains optional.
- [x] **Preserved** Existing AWS resources, local uncommitted backend/frontend changes, and branches. No AWS mutation, plan/apply, image publish, commit, or push.

### Follow-up validation — 2026-12-07T23:54:48+02:00

- Agent: Codex (`/root`); action: re-parse the final edited deployment YAML after adding Linux Ansible syntax-check commands.
- Command: Python/PyYAML `safe_load_all` over `.github/workflows/aws-cloud-build-manual.yml`, both cloud Ansible playbooks, and both Argo root repository YAML files; repeated stale approval/placeholder scan.
- Result: PASS. All five YAML files parse, and the targeted obsolete-approval scan is clean.
- Problem/resolution: None. This is static validation only; no AWS plan, apply, or deployment.
- Files changed: none by the validation command.

## Backend workfiles and Free Tier — update 2026-12-08T18:43:50+02:00

- [x] **Implemented** Manual backend workflow now tests and builds all ten Go modules before publishing; concurrent runs are serialized. OIDC trust condition is a single valid StringEquals map. ECR deletion is non-forcing to protect images. Provider defaults apply required Project/DeploymentSession/Owner tags.
- [x] **Verified** 	erraform -chdir=infra/terraform/dev validate -no-color and 	erraform -chdir=infra/terraform/kubeadm validate -no-color passed. The pre-existing isolated local-state simulation plan contained 78 creates and no changes/deletes; this is not a remote-state plan.
- [ ] **Blocked** Remote Terraform initialization: configured S3 state bucket is absent. GitHub deployment role/environment variables are absent. The workflow publishes/deploys only after infrastructure exists; it does not provision Terraform.
- [ ] **Not verified** Aggregate Free Plan headroom for EC2, EBS, RDS storage, IPv4, ECR, Lambda/API Gateway and account-wide existing usage. Existing resources, including the active ALB, remain preserved. No AWS changes or image publication occurred.
- [ ] **Pending** Publish workfiles to GitHub, initialize the isolated remote state and OIDC workflow prerequisites, then trigger Deploy AWS development stack manually from main.

### Final workfile verification — 2026-12-08T18:43:50+02:00

- [x] **PASS (static)** Terraform dev and kubeadm validations; 	erraform fmt on changed files; workflow YAML parse confirms only manual dispatch and tests precede AWS credentials; PowerShell AST parse; git diff --check.
- [x] **PASS (isolated diagnostic plan)** Fresh plan from a copied dev root with temporary local state: 78 creates, zero updates/deletes/replacements. It is not the configured remote-state plan and is not an apply approval.
- [ ] **Blocked (remote Terraform plan)** Actual backend initialization fails because stale cached config references a missing u-west-1 bucket. Provisioning script is updated to reconfigure the selected-region backend; deployment state bucket still needs bootstrap in u-west-3.
- [ ] **Pending GitHub run** The manual action is ready after workfiles are committed/pushed, infrastructure exists, and development-publish variables are configured. It deploys the backend but does not provision Terraform itself.
- [ ] **Pending runtime** No AWS infrastructure or backend workload was created, so all live API/RDS and integration checks remain untested.

### Timestamped final verification — 2026-12-08T19:09:46+02:00

- [x] **PASS** Terraform formatting check on changed roots/modules, validation of dev/kubeadm roots, PowerShell script parse, manual-only workflow parse and ordering, and git diff --check.
- [x] **PASS (diagnostic only)** Isolated temporary local-state Terraform plan: 78 creates; no updates, deletes, or replacements.
- [ ] **Blocked** Remote backend initialization: missing cached u-west-1 state bucket; script now reconfigures to selected-region bucket, but no u-west-3 state bucket exists yet. No remote-state plan or deployment was run.
- [ ] **Pending** Publish workflow to GitHub and configure deployment environment after infrastructure is bootstrapped; the workflow itself does not provision Terraform.

## GitHub backend smoke and deployment handoff — 2026-12-08T19:41:00+02:00

- [x] **PASS (GitHub CI)** Main-branch Docker smoke run 48119913873: ten APIs built, PostgreSQL started, Goose migration and role bootstrap completed, all ten health endpoints passed.
- [x] **Fixed** First smoke run 48116911373 found absent JWT_SECRET mappings for Cost, Sales, Transfer and Reports; Compose now passes the shared JWT secret to all ten APIs. The later smoke rerun passed.
- [x] **PASS (other CI)** Go vet/test/build/format, API contract, migration, and Terraform/authorizer validation workflows passed on the pushed backend change. Push did not invoke ECR publish/deployment jobs.
- [x] **Published** Commits e6a018 and 895466; manual workflow is available at https://github.com/NorthstarEngineering/RAS-Backend/actions/workflows/deploy-development.yml.
- [ ] **Blocked (Terraform remote plan)** Actual init references a missing cached u-west-1 S3 state bucket; intended u-west-3 state bucket is also absent. Isolated temp local plan was 78 creates/0 updates/deletes/replacements, not safe to apply as remote-state evidence.
- [ ] **Not verified (Free Tier aggregate)** 	3.micro and RDS PostgreSQL db.t4g.micro configurations are eligible under current Free Plan offers, but aggregate account quotas/remaining usage, ECR headroom/offer period, storage and preserved resources are not confirmed. Do not declare the entire Terraform stack covered.
- [ ] **Pending** Bootstrap/verify isolated Terraform state and OIDC role, confirm aggregate Free Plan allowance, then run the manual backend workflow. Workflow does not provision Terraform.
- [ ] **Not deployed** No AWS resources or application workloads were created; CI smoke was disposable GitHub-hosted Compose, not AWS deployment.

### Current GitHub deploy prerequisites — 2026-12-08T19:44:41+02:00

- [x] **Verified** development-publish GitHub variables exist.
- [ ] **Blocked** Variables point to resources that currently do not exist in AWS: publisher role, app EC2 host, RDS instance, RAS ECR repos, and eu-west-3 Terraform S3 state bucket.
- [ ] **Pending** Provision infrastructure only after confirming aggregate Free Plan allowance; rerun infra-up to refresh workflow variables, then run the manual action.
- [x] **Confirmed** No AWS resources were changed during this read-only check.

## Two GitHub deployment workflows — 2026-12-08T20:29:11+02:00

- [x] **PASS (static)** Added deploy and termination workflows with `workflow_dispatch` only. `PyYAML` parsed both; structural assertions verified job ordering, artifacts, and teardown environment; Git Bash `bash -n` passed all 22 inline scripts.
- [x] **PASS (Terraform static)** Tracked Terraform dev-root `.tf` files passed `terraform fmt -check`; `terraform -chdir=infra/terraform/dev validate -no-color` passed. No authoritative plan was generated.
- [x] **PASS (prior GitHub runtime evidence)** Existing run 48119913873 passed shared PostgreSQL bootstrap, Goose migrations, and ten API health endpoints in disposable Compose CI; it is not an AWS deployment.
- [ ] **BLOCKED (actual provisioning)** No Terraform OIDC provisioning role, no state bucket/state, no required Terraform secrets, publisher role referenced by GitHub variables is missing in AWS, and actual aggregate Free Tier headroom for EC2/RDS/ECR/S3 is not verified. No resources were provisioned.
- [ ] **BLOCKED (termination dry-run against state)** No deployment state exists. The workflow will not treat an empty state as a successful teardown test. `ras-termination` reviewer protection still needs to be configured.
- [ ] **PENDING** Publish only the new workflows, execution board, and new task logs; then dispatch safe checks. Do not claim deployment completion until real hosted integration passes.

## GitHub Actions dispatch and safety retest — 2026-12-08T21:07:27+02:00

- [x] **PUSHED** Workflows are on `main` in commits `8a508fe` and `0306049`; GitHub recognizes both manual workflows.
- [x] **PASS (deploy preflight jobs)** Run 48132059317 passed ten-module Go tests/builds plus disposable Compose PostgreSQL bootstrap, Goose migrations, and API health checks.
- [ ] **BLOCKED (deploy apply)** Same run stopped before OIDC because `AWS_TERRAFORM_ROLE_TO_ASSUME` and Terraform secrets are absent. No AWS authentication, Terraform plan/apply, or resource changes occurred.
- [x] **FIXED** First teardown run 48132067874 showed `AWS_REGION` is environment-scoped and unavailable in new `ras-termination`. Defaulted to intended `eu-west-3`, committed/pushed as `0306049`.
- [ ] **BLOCKED (teardown dry run)** Second run 48134219443 passed region validation and stopped before AWS auth because the Terraform role variable is missing. No state load, plan, or destruction occurred.
- [ ] **Not verified/deployed** No authoritative Terraform plan, AWS resources, RDS, live APIs, APK, or application URL. Free Tier usage/headroom and termination reviewer environment remain unavailable.

## Resumed IAM and account allowance check — 2026-12-08T21:29:17+02:00

- [x] **PASS (read-only)** Verified IAM caller identity/policy, GitHub OIDC provider, GitHub variables/secrets/environment rules, current AWS Free plan, Free Tier usage records, and expected state bucket.
- [x] **PASS (policy evidence)** AWS Free plan is active; official current EC2 Free Tier for the post-2025 cohort is credit-based. Current RDS Free Plan db.t3/t4g.micro offer uses credits; legacy 750h offer applies to older accounts. No no-credit EC2/RDS allowances are evidenced for this account.
- [ ] **BLOCKED (deployment role/inputs)** OIDC provider exists, but Terraform provisioning role, Terraform secrets, and isolated S3 state bucket are absent. No AWS role, GitHub setting, or state bucket was modified.
- [ ] **BLOCKED (actual deployment)** Current no-credit policy prohibits EC2/RDS deployment for this Free Plan cohort; no Terraform plan/apply or AWS resource creation occurred.
- [ ] **Not deployed** No AWS application, RDS, APK, or live URL. Prior GH run 48132059317 had Go + disposable database smoke PASS only; provision step stopped at missing role.

## Deployment workflow recovery — 2026-12-09T00:12:12+02:00

- [x] Created deployment-scoped GitHub OIDC provisioning role and isolated persistent S3 state bucket; bootstrap state migrated to S3.
- [x] Configured development-publish role variable and required Terraform environment secrets; confirmed both secret names exist.
- [x] Corrected deploy workflow role transition, state bucket handling, and plan no-op safety behavior.
- [x] Verified bootstrap Terraform format, validation, and no-change remote-state plan; YAML parse and git diff --check pass.
- [ ] Push changes and execute actual deployment workflow on main.
- [ ] Fix failures from actual run logs; verify Terraform, database migrations, ten APIs, health, JWT, and APK artifact.
- [ ] Do not begin termination workflow until deployment is verified successful.

Evidence as of 2026-12-09T00:12:12+02:00: AWS role and bucket exist; no application stack has been applied and no live deployment is claimed.

## Current execution evidence — 2026-12-09T00:03:34Z

- [x] **Completed** Add run-mode selectors and conditional GitHub Actions jobs. Evidence: commit `d3038c0`; test-only mode omitted provision/APK; deploy-only mode omitted tests.
- [x] **Completed** Require GitHub-recorded backend-test success for the exact deployment SHA and upload a proof artifact. Evidence: run `48190041109`, commit `1048dc2419960306cf16698ce762da61b26a60a6`; proof artifact content matched both SHA and run ID.
- [x] **Completed** Correct Terraform OIDC policy for API Gateway tag operations, SSM tag listing, and child networking in the deployment-tagged VPC. Evidence: bootstrap Terraform apply changed one policy; subsequent plan showed no changes.
- [ ] **Blocked** Complete AWS deployment. Evidence: run `48186458379` stopped at the Terraform safety check for two tainted SSM resources; guarded recovery is pushed but not deployment-tested. Existing account evidence has not verified actual EC2/RDS Free Tier capacity. No EC2/RDS resources or live APIs are deployed.
- [ ] **Blocked** Build Flutter APK against deployed API; depends on successful live deployment.
- [ ] **Pending** Create/test termination only after successful live deployment verification; no termination workflow was modified or run.
