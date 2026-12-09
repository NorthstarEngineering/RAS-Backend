# Local Kubernetes Execution Plan — Minikube

**Status:** Charts are validated; local runtime rollout is blocked after Docker BuildKit became unresponsive.  
**Owner:** Codex backend/DevOps following `/AGENTS.md`.  
**Application decision:** Use the existing Go APIs. Do not wait for or create Spring Boot. Leave the absent notification Lambda unchanged and record it as missing.

## 1. Verified repository architecture

- Ten independent Go modules are present under `services/`; each has its own `go.mod` and Dockerfile. The focused inventory image is `services/inventory-api`, port 9010, with `GET /healthz`, database-aware `GET /readyz`, and API routes under `/api/v1/inventory`.
- The local shared database is PostgreSQL 16. Central schema history is `database/migrations/` and is applied once through the Goose migration image built by `database/Dockerfile`. `database/bootstrap/roles.sql` creates the separate runtime roles for all services.
- The quickest useful inventory integration stack is PostgreSQL, role bootstrap, Goose migrations, Auth API, Branch API, Central Kitchen API (goods/catalog operations), and Inventory API. Keep the other six API modules available but out of the first rollout unless frontend integration needs them.
- Auth issues HS256 Bearer access tokens with issuer `restaurant-backend`. Branch and Attendance verify those tokens locally. Inventory and Central Kitchen now validate Auth-issued Bearer tokens and derive actor identity only from verified claims. Frontends must send `Authorization: Bearer <access_token>` after login.
- No frontend project/build manifest was found (`package.json`, Vite config, React/Angular/Vue source). The frontend owner must provide its source location and dev server port before an actual browser integration can be verified.
- No Notification Lambda/application notification implementation exists. Terraform Lambda code found in this repository is for the legacy API Gateway JWT authorizer and request proxy, not notification delivery.
- Inventory API has no generated Swagger/OpenAPI document. Route definitions and request/response DTOs are in `services/inventory-api/internal/inventory/handler.go` and `dto.go`. General API docs/OpenAPI currently cover the earlier Auth/Branch/Attendance routes only; do not present that OpenAPI document as the inventory contract.

## 2. Local environment assessment

Docker Desktop and the existing Minikube profile were started under local authorization; the node reported Ready. After building Goose, Auth, and Branch images, Central Kitchen module downloads failed with `unexpected EOF`, and Inventory's Docker build ended with BuildKit RPC EOF. Follow-up Docker and kubectl commands hung. No `ras-local` namespace or application workload was created. Existing namespaces/workloads were left unchanged. All three local charts passed Helm lint and rendered objects passed Kubernetes server-side dry-run before the runtime became unresponsive.

The Go executable is not on PATH, but the portable Go 1.27.2 binary is present at `.tools/go1.27.2/go/bin/go.exe`; the agent can invoke it directly. Terraform is 1.16.0. Ansible launcher fails under the installed Python runtime; local deployment does not use Ansible or Terraform.

**Gate:** Confirm Docker Engine/BuildKit and Kubernetes API responsiveness. Recover the existing Minikube profile without deleting/recreating it. Never modify the existing namespaces or PVCs; deploy only into a verified new `ras-local` namespace.

```powershell
docker version
minikube status -p minikube
kubectl config current-context
kubectl get nodes
helm version --short
```

Expected: Docker client and server versions print, Minikube components are Running, context is `minikube`, one node is Ready, and Helm prints a version. If Docker/build or API commands hang, report the exact error and stop; do not run `minikube delete`.

## 3. Target local architecture

```text
Browser (existing frontend, not in this checkout)
  └─ same-origin dev-server proxy (frontend-owned config)
       ├─ /api/v1/auth       → localhost:9001 → Auth Service
       ├─ /api/v1/branches   → localhost:9002 → Branch Service
       ├─ /api/v1/central-kitchen → localhost:9004 → Central Kitchen Service
       └─ /api/v1/inventory  → localhost:9010 → Inventory Service

Kubernetes namespace ras-local
  ├─ PostgreSQL StatefulSet + PVC (one shared `restaurant_db`)
  ├─ bootstrap Job → `database/bootstrap/roles.sql`
  ├─ migration Job → immutable/local Goose image, `database/migrations/`
  ├─ Auth, Branch, Central Kitchen, Inventory Deployments (ClusterIP Services)
  └─ Secret/ConfigMap; readiness/liveness probes; bounded resources
```

Use Minikube's existing Docker driver/profile and local image loading. Do not create AWS resources, use EKS/kubeadm, expose PostgreSQL, add a public ingress, or connect local workloads to AWS. Keep API Services as ClusterIP. Use `kubectl port-forward` bound to loopback for the Windows browser. Put PostgreSQL on a PVC; local Minikube storage is development-only and is not a backup.

Because the frontend source is absent, the least invasive browser path is for the frontend project to proxy `/api/v1/*` from its dev server to the loopback forwarded API ports. That keeps browser requests same-origin and avoids adding permissive CORS middleware to the backend. The frontend URL/port is not yet known; use the actual frontend project's documented dev command and update its environment/proxy settings in that project, not this repository.

## 4. API and integration contract

| Component | Local service port | Laptop URL after port-forward | Paths/config |
|---|---:|---|---|
| Auth | 9001 | `http://127.0.0.1:9001` | `POST /api/v1/auth/login`; send JSON `{ "email": "...", "password": "..." }`; use returned access token as Bearer token. |
| Branch | 9002 | `http://127.0.0.1:9002` | `/api/v1/branches`; protected operations use Bearer JWT. |
| Central Kitchen | 9004 | `http://127.0.0.1:9004` | Goods/catalog routes are in `services/central-kitchen-supply` Swagger artifacts; `GET /health`. |
| Inventory | 9010 | `http://127.0.0.1:9010` | `/healthz`, `/readyz`, `/api/v1/inventory`, `/summary`, `/items/{good_id}`, `/items/{good_id}/settings`, `/movements`, `/movements/summary`, `/value`. All business routes require the same Auth-issued Bearer token and role/branch claims after the security fix. |

Inventory service configuration: `DATABASE_URL` (required, PostgreSQL URL), `PORT` (default 8080; set 9010), and `JWT_SECRET` (shared Auth HS256 secret, minimum 32 characters). Database/bootstrap configuration follows `.env.example`: `DB_NAME`, `MIGRATION_DB_USER`/`MIGRATION_DB_PASSWORD`, and one distinct password for each runtime role. Use URL-safe development passwords because application DSNs embed them. Never commit the local `.env` or paste secrets into reports.

`GET /readyz` checks the database connection; `/healthz` only indicates the process is alive. Browser `Authorization` headers must be forwarded unchanged. Inventory requests use JSON DTOs such as `CreateMovementRequest` in `dto.go`; required fields include `good_id` and `type`, with positive `quantity` for `IN`/`OUT` or `delta`/`quantity` for `ADJUSTMENT`, plus a reason for `OUT`/`ADJUSTMENT`. The frontend should inspect that DTO and service validation rather than rely on the stale general OpenAPI file.

Suggested frontend environment: `VITE_API_BASE_URL=/api/v1` (adapt the variable name to the actual framework). Add dev-server proxy entries for `/api/v1/auth`→`http://127.0.0.1:9001`, `/api/v1/branches`→`:9002`, `/api/v1/central-kitchen`→`:9004`, and `/api/v1/inventory`→`:9010`. This proxy belongs to the frontend repo and cannot be implemented here because its source is not present.

## 5. Small-task handoff sequence

### Task 1 — verify and recover the existing local runtime

- **Objective:** Confirm Docker Desktop and the existing Minikube profile are healthy without replacing them.
- **Inspect:** This plan; `AGENTS.md`; current Minikube profile/context.
- **Commands:** Run the five environment checks in section 2. If Docker is now healthy and the profile is stopped, inspect `minikube start --help` and use `minikube start -p minikube --driver=docker` only to start the existing profile.
- **Dependencies:** Docker Desktop Linux engine available to the current Windows user.
- **Expected result:** Existing profile is Running and a single node is Ready.
- **Common errors/recovery:** Docker named-pipe unavailable → ask user to start Docker Desktop; port/context mismatch → inspect `kubectl config get-contexts` and Minikube profiles; never delete/recreate profile or data as recovery.
- **Complexity:** Low.
- **Completion:** `minikube status -p minikube` is Running and `kubectl get nodes` reports Ready.

### Task 2 — resolve backend security and establish baseline

- **Objective:** Ensure Inventory and Central Kitchen use Auth's verified JWT contract and compile/test both modules.
- **Inspect:** `services/inventory-api/internal/inventory/{handler.go,dto.go}`, `services/inventory-api/cmd/api/main.go`, `services/central-kitchen-supply/cmd/api/main.go`, `services/central-kitchen-supply/internal/inventory/handler.go`, `services/branch-api/internal/authn/middleware.go`, `docs/decisions/003-bearer-token-validation.md`.
- **Commands:** From both `services/inventory-api` and `services/central-kitchen-supply`, run `go test ./...` and `go build ./cmd/api` using portable Go 1.27.2 at `.tools/go1.27.2/go/bin/go.exe`.
- **Dependencies:** Working Go 1.27.2 toolchain and module cache/network.
- **Expected result:** Valid Auth Bearer JWT accepted; missing/invalid/expired/wrong-signature/`mcp` tokens rejected; unsigned identity headers ignored.
- **Common errors/recovery:** Go executable/layout unavailable → report exact blocker and ask before installing; module download fails → retry only after network is available.
- **Complexity:** Low after the primary agent's isolated fix.
- **Completion:** Module tests and build pass; test evidence is appended to shared/individual logs.

### Task 3 — build only the images required for first integration

- **Objective:** Build/load Postgres-related migration and four Go API images into the existing Minikube runtime.
- **Inspect:** Service Dockerfiles, `database/Dockerfile`, `deploy/docker-compose.yml`, `.env.example`.
- **Commands:** From repo root, `docker build -t ras-auth-api:local -f services/auth-api/Dockerfile services/auth-api` (repeat for Branch, Central Kitchen, and Inventory), and `docker build -t ras-db-migrations:local -f database/Dockerfile .`; load each with `minikube image load -p minikube <tag>`.
- **Dependencies:** Healthy Docker/Minikube.
- **Expected result:** `minikube image ls -p minikube` lists every tag; Helm values use `imagePullPolicy: IfNotPresent` and the exact local tags.
- **Common errors/recovery:** Docker daemon unavailable → return to Task 1; wrong context → check `docker build` path; never push local dev images to ECR.
- **Complexity:** Low.
- **Completion:** Required image tags are visible in Minikube and each Docker build exits 0. Current: Auth, Branch, and Goose builds passed; Central Kitchen failed with Go proxy `unexpected EOF`; Inventory failed with BuildKit RPC EOF. No images were loaded to Minikube.

### Task 4 — create namespace, local Secret, and PostgreSQL release

- **Objective:** Provide one isolated persistent shared PostgreSQL instance with no host port exposure.
- **Inspect/create:** `deploy/helm/postgres`, `deploy/helm/database-jobs`; ignored root `.env`; database bootstrap SQL.
- **Commands:** Verify `ras-local` does not already exist; create it with `kubectl create namespace ras-local`; create the `ras-local-secrets` Secret from `.env`; create `ras-db-bootstrap` from `database/bootstrap/roles.sql`; run `helm upgrade --install postgres deploy/helm/postgres -n ras-local`; then `kubectl rollout status statefulset/postgres -n ras-local --timeout=180s`.
- **Dependencies:** Local `.env` has actual unique development-only values, not placeholders; PostgreSQL Helm chart exists and is reviewed.
- **Expected result:** PostgreSQL pod Ready, PVC Bound, ClusterIP DNS name stable, no NodePort/LoadBalancer.
- **Common errors/recovery:** PVC pending → inspect `kubectl describe pvc` and Minikube storage provisioner; auth failure → check Secret key names without printing values; for a fresh disposable local DB only, correct Secret then restart Postgres. Never delete PVC to debug.
- **Complexity:** Medium.
- **Completion:** Postgres readiness succeeds and PVC is Bound; `kubectl get svc,pvc -n ras-local` shows only internal service/storage.

### Task 5 — bootstrap runtime roles and apply centralized migrations once

- **Objective:** Initialize the shared DB using the existing schema authority and least-privilege runtime roles.
- **Inspect:** `database/bootstrap/roles.sql`, `database/migrations/`, `database/Dockerfile`, Compose bootstrap/migrate definitions.
- **Commands:** `helm upgrade --install ras-db-init deploy/helm/database-jobs -n ras-local`. The chart defines ordered pre-install/pre-upgrade Jobs (hook weights 0 and 10). Verify Helm output and Job completion/logs.
- **Dependencies:** PostgreSQL Ready; migration image loaded; Kubernetes Secret keys match `roles.sql` and `GOOSE_DBSTRING` consumers.
- **Expected result:** Bootstrap Job and Goose Job complete; central Goose history has one owner; no API starts schema migrations independently.
- **Common errors/recovery:** SQL error → inspect sanitized Job logs; do not manually edit shared DB or delete PVC; correct the chart/Secret and rerun only idempotent bootstrap/migration Jobs after confirming migration state.
- **Complexity:** Medium.
- **Completion:** Both Jobs complete and migration history reaches the checked-in latest migration.

### Task 6 — deploy Auth, Branch, Central Kitchen, and Inventory via Helm

- **Objective:** Start the integration slice with internal-only Services, health probes, ConfigMaps, Secret keyRefs, and bounded resources.
- **Inspect/create:** `deploy/helm/inventory-slice`; each selected service Dockerfile, startup port, environment handling, health endpoint; shared Goose migrations.
- **Commands:** `helm lint deploy/helm/inventory-slice`; `helm template inventory-slice deploy/helm/inventory-slice -n ras-local`; `helm upgrade --install inventory-slice deploy/helm/inventory-slice -n ras-local`; `kubectl rollout status deployment/auth-api -n ras-local --timeout=180s` (repeat for each selected Deployment); `kubectl get pods,svc -n ras-local`.
- **Dependencies:** Tasks 1–5; image names/tags and all required environment keys are set.
- **Expected result:** Pods ready, probes green, services are ClusterIP, app pods mount no database volume, and all share `restaurant_db` through their own least-privilege role.
- **Common errors/recovery:** `ImagePullBackOff` → local image tag/pull policy mismatch; CrashLoopBackOff → inspect logs with secret values redacted; readiness 503 → check PostgreSQL DNS/role/migrations; do not disable readiness to mask a failure.
- **Complexity:** Medium.
- **Completion:** All four deployments available and every selected pod Ready.

### Task 7 — connect the Windows browser and verify real API behavior

- **Objective:** Give frontend development a stable loopback connection without public ingress or broad CORS.
- **Commands:** In separate PowerShell terminals, run `kubectl port-forward -n ras-local svc/auth-api 9001:9001`, `kubectl port-forward -n ras-local svc/branch-api 9002:9002`, `kubectl port-forward -n ras-local svc/central-kitchen-api 9004:9004`, and `kubectl port-forward -n ras-local svc/inventory-api 9010:9010`. Verify with `Invoke-WebRequest http://127.0.0.1:9010/healthz` and `/readyz`; login through `POST http://127.0.0.1:9001/api/v1/auth/login`; send an authenticated read to `http://127.0.0.1:9010/api/v1/inventory` with `Authorization: Bearer ...`.
- **Dependencies:** Services Ready; valid local Auth seed account is provisioned according to the actual Auth env contract; no tokens or passwords in logs.
- **Expected result:** Health and readiness 200; unauthenticated business routes return 401; valid token reaches inventory route (may return empty page until goods/branch seed data is loaded).
- **Common errors/recovery:** Browser CORS → configure frontend dev-server proxies for the API path prefixes, not permissive backend wildcards; 401 → verify JWT_SECRET matches and token is not first-login `mcp`; 500/FK error → seed branch/goods through existing APIs.
- **Complexity:** Medium.
- **Completion:** Frontend can log in and call inventory through same-origin proxy; record actual frontend URL/port after its owner supplies the repository.

### Task 8 — verify local restart/rebuild loop and hand off

- **Objective:** Confirm one service can be updated without rebuilding/redeploying the full stack.
- **Commands:** `minikube image build -p minikube -t ras-inventory-api:dev services/inventory-api`; `kubectl rollout restart deployment/inventory-api -n ras-local`; `kubectl rollout status deployment/inventory-api -n ras-local --timeout=180s`; `kubectl get pods,pvc -n ras-local`.
- **Dependencies:** Stable database PVC and healthy environment.
- **Expected result:** Inventory deployment returns Ready; PostgreSQL PVC and other deployments remain intact.
- **Common errors/recovery:** Reused mutable local tag → `imagePullPolicy: IfNotPresent` plus `rollout restart`; changed tag is safer where rollout does not pull, then Helm upgrade just the inventory image value.
- **Complexity:** Low.
- **Completion:** Inventory version changes independently; database PVC remains Bound and data is readable.

## 6. Backend issue register

| Issue | Severity | Evidence | Impact | Resolution | Verification | Status |
|---|---|---|---|---|---|---|
| Inventory API trusted unsigned caller-provided `X-User-ID`, `X-User-Role`, and `X-Branch-ID` as its authorization identity. | High | Before fix, `services/inventory-api/internal/inventory/handler.go` `identity()` called `actorFromHeaders`; accepted architecture decision 003 and Branch/Attendance instead verify Auth-issued Bearer JWTs. | A caller with access to port 9010 could choose a CEO/branch identity and mutate/query stock without an Auth token. | Inventory now verifies Auth's HS256 issuer/expiry/role/branch/`mcp` claims locally and derives actor identity only from the Bearer token. Compose supplies the shared `JWT_SECRET`. | Portable Go 1.27.2 `go test ./...` and `go build ./cmd/api` passed; regression tests cover valid claims, malformed/expired/wrong-signature/role/`mcp` tokens, and forged identity headers. Compose config validation passed. | Fixed and verified. |
| Central Kitchen Goods/Supply handlers expected authenticated Gin actor context, but its API entrypoint installed no JWT middleware. | High | `services/central-kitchen-supply/internal/inventory/handler.go` requires actor values; `cmd/api/main.go` registered routes without authentication middleware. | Authenticated Goods/Supply operations lacked trusted actor/role context. | Added local HS256 validation matching Auth's issuer/expiry/`mcp`/role/branch rules; middleware populates actor context only from verified claims; Compose passes `JWT_SECRET`. | Central Kitchen `go test ./...` and `go build ./cmd/api` pass; middleware regression tests reject unsigned requests and ignore spoofed headers. | Fixed and verified. |
| No frontend application or frontend build metadata is in this checkout. | Medium | Complete file enumeration found no `package.json`, Vite config, frontend framework manifest, or frontend source. | Frontend URL/port and framework proxy cannot be verified or changed from this repository. | Ask frontend owner for source/repository and dev server port; use their same-origin dev-server proxy. | Acceptance: frontend reports URL/port and browser calls Auth/Inventory with Bearer token. | Blocked on frontend source/owner. |
| Inventory API has no Swagger/OpenAPI artifact and current shared OpenAPI covers earlier APIs only. | Medium | No inventory `docs/` directory; API routes/DTOs are in handler and DTO source. | Frontend cannot rely on generated inventory API documentation. | Use source contract in section 4; add formal OpenAPI as a separate task only if frontend requests it. | Compare each frontend request against DTO and handler tests. | Pending. |
| Local Minikube profile previously could not start because Docker Engine was stopped. | Medium | Initial Docker pipe was unavailable; user authorized local startup and the existing profile was inspected as Stopped. | Local deploy was blocked. | Docker Desktop launched; existing Minikube profile started with `--driver=docker`, without deletion/recreation. | Docker Engine responds; profile reports Running; `kubectl get nodes` reports Ready. | Resolved. |
| Notification Lambda is absent. | Low for inventory integration | No notification handler/service/lambda source; Terraform Lambda resources are authorizer/request-proxy only. | Notification behavior cannot be deployed or tested from this repo. | Leave unchanged; document missing implementation and owner. | None until source is supplied. | Known limitation. |
| Centralized `database/migrations/` feature migration creates the shared goods/inventory schema; the inventory module also embeds a separate migration file. | Medium | `20261115090000_add_feature_service_schema.sql` creates `goods`, `inventories`, and movement tables; `services/inventory-api/migrations/embed.go` defines another history; inventory main does not call the embedded runner. | Running both histories can conflict; future deployer might apply migrations twice. | Local deployment must use only the central Goose history/role bootstrap, matching Compose; investigate module-local history before any code use. | Inspect migration status and confirm only Goose runner executed. | Documented guard; further review pending. |

## 7. Testing and acceptance criteria

- Backend: inventory module tests/build pass; JWT tests prove untrusted headers cannot establish identity.
- Images: selected Docker builds succeed and tags are visible to Minikube without ECR pushes.
- Kubernetes: all selected pods Ready; PostgreSQL PVC Bound; bootstrap/migration Jobs Complete; API Services are ClusterIP only.
- API: health/readiness 200; missing/invalid Bearer 401; Auth login returns a token; authenticated inventory request reaches the handler; no token/password is printed.
- Browser: frontend URL documented; dev proxy preserves `Authorization`; no CORS wildcard; frontend can complete login and inventory read.
- Lifecycle: rebuild/restart Inventory only; other pods and database PVC remain healthy.
- Reporting: append task evidence to `docs/AI_SHARED_LOG.md` and its own `docs/agent-logs/<agent>-local-kubernetes.md`; update `docs/PROJECT_CHECKLIST.md`; never mark a task complete without commands/results.

## 8. Ownership and risk boundaries

- Local handoff agent: local Helm charts, Minikube workload resources, local-only settings, local checklist/log entries.
- Production infrastructure agent: AWS Terraform, Ansible, production kubeadm; no file in those areas is assigned to the local handoff agent.
- Frontend agent: frontend source, framework environment variable, dev-server proxy and browser verification; frontend files are absent here.
- Backend owner: Go API/migration code; the main agent owns the isolated inventory JWT correction completed before handoff.
- Never expose PostgreSQL or Kubernetes API publicly. Do not use AWS credentials/ECR in local setup. Never delete a Minikube profile or PVC as routine recovery. Keep local `.env` and generated artifacts untracked.

## 9. First task after the runtime blocker is cleared

Read `AGENTS.md`, this plan, the shared AI log, and checklist. Confirm Docker Engine/BuildKit and the existing Minikube API are responsive. Preserve all existing namespaces. Resume remaining image builds/load and deploy only to a new `ras-local` namespace. The charts already linted and passed server-side dry-run. Do not delete/recreate Minikube or modify existing namespaces.

## Addendum — frontend coordination and repeatable WSL2 local automation (2026-12-06)

Antigravity has now confirmed a separate Flutter repository at `C:\Users\myfin\OneDrive\Desktop\RAS-Mobile-Frontend-ui-ux`, the `integration/ras-mobile-app` branch, and eight `--dart-define` base URL keys. The backend response with source-verified missing routes, authentication behavior, no-CORS finding, and local rollout status is in `docs/AI_FRONTEND_BACKEND_SYNC.md` Response #2. No backend URLs or test passwords are available until a live rollout and login smoke test pass.

WSL Ubuntu has Ansible Core 2.20.1. Windows Helm/kubectl/Minikube/Docker executables are available through WSL interop. The repository now has `ansible/local/deploy.yml` and `scripts/local-ansible.ps1`. Run `scripts/local-ansible.ps1` for a read-only preflight; use `scripts/local-ansible.ps1 -Deploy` only after Docker is responsive and the current Minikube context has a Ready node. Deployment is limited to the isolated `ras-local` namespace, preserves PVCs, uses idempotent Helm upgrades, does not print `.env` contents, and does not deploy to AWS. Current verified preflight: Minikube context selected; Docker and Kubernetes API both time out; all mutation tasks skipped; zero changes.

Cloud kubeadm/Ansible preparation and Bastion setup remain separate from local deployment. AWS remains untouched; no Terraform plan/apply was run. Verify that all continuously running resources and data transfer fit account-specific Free Tier eligibility and aggregate limits before AWS provisioning; normal covered usage is acceptable.

## Addendum — authoritative all-ten-service local rollout

Antigravity Request #3 is the current scope: all ten Go APIs in one `ras-local` namespace and one shared PostgreSQL database. The previously described four-service “inventory slice” is superseded. The same chart path remains `deploy/helm/inventory-slice` to avoid duplicating or moving the existing chart; its current values render Deployments/ClusterIP Services for Auth, Branch, Attendance, Central Kitchen, Menu, Sales, Cost, Transfer, Reports, and Inventory. The local Ansible image loop builds and loads the ten corresponding Dockerfiles. All ten receive the same `JWT_SECRET`; their runtime DB users/passwords remain distinct and are created by the existing bootstrap SQL.

| Service name | Port | Liveness/readiness path |
|---|---:|---|
| auth-api | 9001 | `/health` |
| branch-api | 9002 | `/health` |
| attendance-api | 9003 | `/health` |
| central-kitchen-supply | 9004 | `/health` |
| menu-api | 9005 | `/health` |
| sales-api | 9006 | `/health` |
| cost-api | 9007 | `/health` |
| transfer-api | 9008 | `/healthz` |
| reports-api | 9009 | `/health` |
| inventory-api | 9010 | liveness `/healthz`, readiness `/readyz` |

Auth-compatible Bearer JWT verification is now present in all ten service APIs; Menu, Sales, Cost, Reports, and Transfer use verified token claims so local Flutter desktop does not need the AWS Lambda identity-header injection. The AWS request-proxy already forwards the Authorization header. All five newly updated service tests and the original five service tests pass. Actual browser/API/database behavior remains untested until rollout.

**Recovery/deployment sequence:** Run `scripts/local-ansible.ps1` first (read-only; it requires the existing `minikube` context and reports health). Do not pass `-Deploy` while Docker or the API is unavailable. After both pass, run `scripts/local-ansible.ps1 -Deploy`; it builds/loads images, idempotently applies the namespace/bootstrap Secret/ConfigMap, installs PostgreSQL and the Goose/bootstrap chart, then installs all ten API Deployments/Services and waits for rollouts. Do not delete PVCs or substitute a new Minikube profile. After Ready, run one `kubectl -n ras-local port-forward svc/<name> <port>:<port>` per service from a separate PowerShell terminal, then execute Auth login and real API tests before telling Antigravity the origins are live.

Cloud kubeadm/Bastion automation remains deferred from this local sequence. AWS has not been accessed or provisioned; the Free Tier eligibility and aggregate-usage review remains a separate gate documented in `docs/aws-zero-cost-bastion-review.md`.

## Addendum — local Flutter API gateway

The Flutter client has a shared `RAS_API_BASE_URL` for Auth, Branch, and Attendance/Employees/Overtime. The local Kubernetes APIs stay on separate ClusterIP service ports 9001–9010. `scripts/local-api-gateway.mjs` plus `scripts/run-local-api-gateway.ps1` resolves that mismatch by wrapping the repository's existing API Gateway request proxy and JWT claims verifier on `127.0.0.1:8000`. It is a host-side local tool, not a new Kubernetes service; it uses the existing per-service port-forwards and requires the ignored `.env` `JWT_SECRET` without printing it. It binds loopback, forwards only routes accepted by the existing proxy, requires JWT for protected routes, and caps request bodies at 1 MiB.

After port-forwards are active: run `.\scripts\run-local-api-gateway.ps1`; set all supported Flutter API `--dart-define` origins to `http://127.0.0.1:8000`; run Flutter Windows desktop. Chrome requires CORS or a same-origin dev proxy; Android cannot reach the loopback-only listener as configured. None are active/tested until Minikube is healthy.

Node tests cover JWT route gating, public login/OPTIONS, first-login password-change restriction, body cap, and existing Lambda routing/authorizer behavior. They pass locally without cluster access. Cost Reports remain unimplemented: Flutter requests several `/cost/...` report paths absent from the Cost API; do not represent those screens as live.
