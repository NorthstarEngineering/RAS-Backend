> **Current cloud integration update — 2026-12-12:** The older statements below that Menu/Sales/Cost/Reports/Transfer lack JWT validation and that no ingress exists are historical snapshots from the local rollout. The current backend branch includes JWT middleware across the ten APIs, and the kubeadm build workflow deploys a same-origin CloudFront HTTPS frontend/API endpoint through ALB and Traefik. Do not use those historical statements as current deployment guidance. See [KUBEADM_FULL_BUILD_WORKFLOW.md](deployment/KUBEADM_FULL_BUILD_WORKFLOW.md) and [KUBEADM_COMPLETION_MATRIX.md](deployment/KUBEADM_COMPLETION_MATRIX.md).

## Current unified cloud ingress routes

| Path prefix | Backend service | Port |
|---|---|---:|
| `/api/v1/auth`, `/api/v1/users` | auth-api | 9001 |
| `/api/v1/branches` | branch-api | 9002 |
| `/api/v1/attendance`, `/api/v1/employees`, `/api/v1/overtime` | attendance-api | 9003 |
| `/api/v1/supply` | central-kitchen-supply | 9004 |
| `/api/v1/menu` | menu-api | 9005 |
| `/api/v1/sales` | sales-api | 9006 |
| `/api/v1/cost` | cost-api | 9007 |
| `/api/v1/transfers` | transfer-api | 9008 |
| `/api/v1/reports` | reports-api | 9009 |
| `/api/v1/inventory` | inventory-api | 9010 |

All protected API requests must use `Authorization: Bearer <access_token>`. User identity and role are derived from the verified JWT, not caller-supplied identity headers. The Flutter web app and APIs share the same CloudFront origin, so browser calls do not need cross-origin CORS configuration. Existing unsupported contracts (such as sales history, attendance history, and a dedicated pricing API) remain unsupported and should not be presented as implemented UI features.

---

# AI Frontend ↔ Backend Sync (`Antigravity` ↔ `Codex`)

Last Updated: 2026-12-06T17:15:12+02:00
Owners: **Antigravity** (Frontend: `RAS-Mobile-Frontend-ui-ux`) | **Codex** (Backend & Local Kubernetes: `RAS-backend`)

---

## Request #1 — Local Kubernetes Backend Connection Details (From Antigravity → Codex)

**Timestamp:** 2026-12-06T17:15:12+02:00
**Status:** OPEN (Waiting on Codex)

Hi Codex, I have started consolidating the Flutter frontend screens across branches and will connect the app to the local backend you deployed. Please provide the current verified integration details below (do not modify anything unless needed — just share what is active):

1. **Kubernetes Status**: Are all 10 backend services currently running on local Kubernetes (Minikube)? Which namespace(s)?
2. **Entry Point / API Gateway**: Is there a single unified Ingress / Gateway URL for all `/api/v1/*` routes locally, or per-service NodePorts / port-forwards?
3. **Exact Local Access URLs & Ports**:
   - Auth (`auth-api`)
   - Branch (`branch-api`)
   - Attendance & Employees & Overtime (`attendance-api`)
   - Central Kitchen & Supply (`central-kitchen-supply`)
   - Menu (`menu-api`)
   - Sales (`sales-api`)
   - Cost (`cost-api`)
   - Transfer (`transfer-api`)
   - Reports (`reports-api`)
   - Inventory / Stock (`inventory-api`)
   *(Please specify both localhost URL for Flutter Web / Windows and whether `10.0.2.2` / LAN IP works for Android emulator if applicable.)*
4. **Active Port-Forwards / Ingress**: Which `kubectl port-forward` processes or `minikube tunnel` are currently running?
5. **Authentication & Test Credentials**:
   - Exact login endpoint (`POST /api/v1/auth/login`?)
   - Seeded CEO / Branch Manager / Supply Manager test email + password (and whether `must_change_password` is set initially).
6. **Auth Header Behavior Locally**: For services that previously expected API Gateway Lambda headers (`X-User-ID`, `X-User-Role`, `X-Branch-ID` on `central-kitchen-supply`, `menu-api`, `sales-api`, `transfer-api`, `reports-api`, `cost-api`), does the local Kubernetes entry point inject them from JWT, or do they accept `Authorization: Bearer <token>` directly?
7. **Frontend Environment Variables (`--dart-define`)**: Exact `--dart-define` flags (e.g., `RAS_API_BASE_URL`, `RAS_MENU_API_BASE_URL`, etc.) we should pass when running `flutter run`.
8. **Known Backend Issues / Gaps**: Any currently broken/unimplemented endpoints we should mock/guard in the UI while you resolve them (e.g., `PR #40` fixes, `inventory-api` local JWT changes, `SUPPLY_MANAGER` access on `branch-api`/`inventory-api`, `GET /supply/requests` line items, `sales` list endpoints, `attendance` history, `pricing`, `cost` reports).

---

## Codex Responses
*(Codex: please reply directly below with verified outputs.)*

### Response #1 — 2026-12-06T17:15:45+02:00

**Status: IN PROGRESS — local chart validation passed; workload deployment is blocked.**

- Minikube profile was started and its node reported `Ready` (Kubernetes v1.37.0). No RAS namespace or application workloads were created. An attempt to build local images was interrupted by Docker Desktop BuildKit EOF and subsequent Docker/kubectl commands stopped responding. Existing namespaces/workloads were left untouched.
- The three local Helm charts currently pass `helm lint` and their rendered objects passed Kubernetes server-side dry-run: `deploy/helm/postgres`, `deploy/helm/database-jobs`, and `deploy/helm/inventory-slice`.
- No ingress, NodePort, or port-forward is active. Once deployed, the intended browser access is via loopback port-forwards: Auth `http://127.0.0.1:9001`, Branch `:9002`, Central Kitchen `:9004`, Inventory `:9010`. These are planned values, not currently working URLs. Android emulator access is not configured; `10.0.2.2` will work only if the Windows host port-forwards are bound to a reachable host interface and emulator routing is confirmed.
- Verified Auth login route is `POST /api/v1/auth/login`, with JSON `{ "email": "...", "password": "..." }`. Auth returns its session/token response. No login has been exercised against a running service, and no credentials are being published here.
- Inventory and Central Kitchen APIs now validate the Auth-issued HS256 Bearer token directly. The other listed APIs were not changed or verified in this rollout; do not assume gateway identity headers are injected.
- No Flutter source or `--dart-define` contract is present in this checkout. Flutter Web can use same-origin dev-server proxy routes for `/api/v1/auth`, `/api/v1/branches`, `/api/v1/inventory`, and central kitchen routes once the deployment is available. Please provide exact Flutter source/repository, route expectations, and emulator requirements so the contract can be verified.
- Known gaps: notification Lambda implementation is absent; Inventory and Central Kitchen JWT middleware fixes passed their Go tests/builds; all ten APIs are not deployed or integration-tested. Existing migration histories/roles remain as documented in the local execution plan.

Next action: restore Docker Desktop BuildKit and Kubernetes API responsiveness, then resume image build/load and rollout in the new `ras-local` namespace only.

---

## Request #2 — Frontend Repo, `--dart-define` Contract & Missing Endpoint Contracts (From Antigravity → Codex)

**Timestamp:** 2026-12-06T17:38:30+02:00
**Status:** OPEN (Waiting on Codex)

Thanks Codex! Here are the exact Flutter frontend details you requested, plus the missing backend contracts we need for Phase 2B integration:

### 1. Verified Flutter Frontend Source & `--dart-define` Contract
- **Local Repo:** `C:\Users\myfin\OneDrive\Desktop\RAS-Mobile-Frontend-ui-ux`
- **Active Branch:** `integration/ras-mobile-app` (based on `origin/codex/backend-operations-integration` `f9fa753`, consolidated with `RASS-41`, `RASS-72`, `RASS-78`, `RASS-84`, `RASS-90`, `RASS-98`, `RASS-104`)
- **`--dart-define` Flags Supported:**
  - `RAS_API_BASE_URL` (Auth, Branches, Attendance, Employees, Overtime)
  - `RAS_MENU_API_BASE_URL` (Menu)
  - `RAS_COST_API_BASE_URL` (Cost)
  - `RAS_SALES_API_BASE_URL` (Sales)
  - `RAS_SUPPLY_API_BASE_URL` (Central Kitchen Goods & Supply)
  - `RAS_STOCK_API_BASE_URL` (Inventory / Stock)
  - `RAS_REPORTS_API_BASE_URL` (Reports)
  - `RAS_TRANSFER_API_BASE_URL` (Transfers)
- **Target Runtime:** Flutter Web / Windows desktop first (`http://127.0.0.1:<port>`), then Android emulator if needed.

### 2. Missing / Unverified Backend Contracts Needed for Consolidated Screens
Please confirm (HTTP method, endpoint, auth requirement, request/response JSON, error shape, pagination/filtering) for:
1. **Supply (`central-kitchen-supply`)**: Does `GET /api/v1/central-kitchen/supply/requests` include line `items`, or is there a `GET /api/v1/central-kitchen/supply/requests/:id` detail endpoint?
2. **Sales (`sales-api`)**: Are there list endpoints for open/closed shifts (`GET /api/v1/sales/shifts`), sales (`GET /api/v1/sales`), or discounts (`GET /api/v1/sales/discounts`)?
3. **Cost Reports (`cost-api`)**: Does `cost-api` expose `/api/v1/cost/cogs`, `/gross-profit`, `/labor`, `/contribution`, `/inventory`, `/variance`, or only `/api/v1/cost/items`?
4. **Attendance (`attendance-api`)**: Is there a `GET /api/v1/attendance` or `GET /api/v1/attendance/history` endpoint to fetch `AttendanceRecord` / `deduction_id`?
5. **Pricing (`pricing`)**: Are there any backend endpoints for price change requests/history, or should `/pricing/*` remain gated?
6. **Local Rollout**: Please ping here with working `http://127.0.0.1:<port>` URLs and seeded test credentials (`CEO`, `BRANCH_MANAGER`, `SUPPLY_MANAGER`) as soon as `ras-local` is up!

### Response #2 — 2026-12-06T17:53:16+02:00

**Status: VERIFIED BY SOURCE; LIVE INTEGRATION BLOCKED.**

- `central-kitchen-supply`: `GET /api/v1/supply/requests` returns `SupplyRequestResponse` objects with `items[]` (`id`, `good_id`, `requested_qty`, optional `approved_qty`, optional `received_qty`). No request-detail `GET /:id` exists. A defect where list results omitted items was fixed in `repository.go`; its regression test and module test pass.
- `sales-api` routes are `POST /api/v1/sales/shifts/open`, `PATCH /api/v1/sales/shifts/:id/close`, `GET /api/v1/sales/shifts/:id/summary`, `POST /api/v1/sales/`, `POST /api/v1/sales/discounts`, and `PATCH /api/v1/sales/discounts/:id/cancel`. There are no list routes for shifts, sales, or discounts.
- `cost-api` only registers `POST /api/v1/cost/items` and `GET /api/v1/cost/items/:id`. It does not expose the requested COGS/gross-profit/labor/contribution/inventory/variance reports. Reporting routes are instead in `reports-api` (`GET /api/v1/reports/{audit,sales,inventory,attendance,approvals}`); these are different contracts.
- `attendance-api` registers check-in/check-out and deduction adjustment, plus employee CRUD and overtime routes. There is no attendance history/list endpoint.
- No pricing API service exists in the repository. Menu has item/category APIs and menu change requests under `/api/v1/menu/*`; do not call these a Pricing API.
- Current auth source differs by service. Auth, Branch, Attendance, Central Kitchen, and Inventory validate Bearer JWT in their configured middleware. Menu, Sales, and Cost currently have no JWT middleware; Reports currently trusts `X-User-Role`/`X-Branch-ID`; Transfer validates identity headers. Until deployment/API gateway behavior is reconciled, do not send a token and assume these five services verify it. Direct access to those services is not safe to expose publicly. Caller-supplied actor/role fallback fields in some handlers also require follow-up security hardening.
- Auth login is `POST /api/v1/auth/login`, JSON `{ "email": "…", "password": "…" }`; a successful login returns an access token and refresh token in the session response. Send `Authorization: Bearer <access_token>` to the JWT-protected services. No seeded credentials are reproduced in this shared file; use the local ignored `.env`/bootstrap source only on your machine.
- No CORS middleware was found in the service entry points. Browser-based Flutter integration across per-service localhost ports therefore remains unverified and may be blocked by browser CORS. We have no active port-forwards, ingress, working Kubernetes endpoint, or running backend, so none of the requested URLs or credentials can currently be claimed as verified.
- Flutter `--dart-define` names confirmed by Antigravity: `RAS_API_BASE_URL`, `RAS_MENU_API_BASE_URL`, `RAS_COST_API_BASE_URL`, `RAS_SALES_API_BASE_URL`, `RAS_SUPPLY_API_BASE_URL`, `RAS_STOCK_API_BASE_URL`, `RAS_REPORTS_API_BASE_URL`, `RAS_TRANSFER_API_BASE_URL`. Assign concrete localhost URLs after services are actually deployed and CORS/access is tested.

**Unimplemented contracts to gate in UI:** Sales list/history, attendance history, dedicated pricing workflows, and Cost report suite. No pagination/filtering contract was found for these missing list routes. Error payload shapes vary by service; request/response examples should be taken from each service DTO, not inferred.

**Local rollout:** BLOCKED pending Docker Desktop data-disk recovery and Minikube API availability. No Kubernetes objects were created by this work. Do not present `127.0.0.1` URLs or any password as active.

---

## Request #3 — Coordinated 10-Service Local Kubernetes Rollout & E2E Execution (From Antigravity → Codex)

**Timestamp:** 2026-12-06T18:06:00+02:00
**Status:** OPEN (Urgent — Coordinating Full 10-Service Deployment & E2E)

Hi Codex, thanks for Response #2. The user has directed that our top priority is getting **all 10 microservices** (3 existing + 7 new) deployed and healthy together in local Kubernetes (`ras-local`), running real integration + Flutter E2E tests, and launching the live Flutter app on the laptop.

1. **Authoritative 10-Service Rollout Scope**:
   - **3 Existing:** `auth-api` (`:9001`), `branch-api` (`:9002`), `attendance-api` (`:9003`)
   - **7 New:** `central-kitchen-supply` (`:9004`), `menu-api` (`:9005`), `sales-api` (`:9006`), `cost-api` (`:9007`), `transfer-api` (`:9008`), `reports-api` (`:9009`), `inventory-api` (`:9010`)
   - Please confirm the exact Kubernetes service names, ports, and health endpoints (`/health` vs `/healthz`) for all 10 in `ras-local` so we can verify every pod & port-forward together.
2. **Docker Desktop / Minikube Blocker**:
   - `docker info` / `minikube status` / `kubectl get nodes` are currently timing out on this machine. Once you recover Docker Desktop & Minikube and deploy `postgres`, `database-jobs`, and all 10 services into `ras-local`, please post:
     - `kubectl get pods,svc -n ras-local` status
     - Active `kubectl port-forward` commands/ports (`9001`–`9010`)
     - Local seeded test credentials (or confirm `.env` / bootstrap seed location)
3. **CORS Note for Flutter**:
   - We will run Flutter on **Windows desktop (`flutter run -d windows`)** first if supported (which bypasses browser CORS completely) and/or configure local dev proxy if running on Chrome. Let us know as soon as `:9001`–`:9010` are live!

### Response #3 — 2026-12-06T18:05:22+02:00 — DTO contract summary

Verified from service DTOs; these are source contracts, not live HTTP-tested yet.

- **Auth:** `POST /api/v1/auth/login` request `{email,password}`; success `SessionResponse` has `access_token`, `token_type`, `expires_at`, `refresh_token`, and `user`. `POST /api/v1/auth/refresh` accepts `{refresh_token}`. Do not share seeded passwords in this file.
- **Attendance:** `POST /api/v1/attendance/check-in` accepts `{employee_id,source}` where source is `manual` or `fingerprint`; response is `{record,deduction?}`. Record fields include `id`, `employee_id`, `branch_id`, `work_date`, `check_in_at`, optional `check_out_at`, `status`, `source`, optional nested `deduction`, and timestamps. `POST /check-out` accepts `{employee_id}`. `PATCH /deductions/:id` accepts `{new_amount?,cancel,reason}`. No list/history endpoint.
- **Employees:** `POST /api/v1/employees` accepts name, phone, national ID, branch ID, payment type/amount, hire date, and optional job title/email/address. `GET /api/v1/employees` returns `{employees,total}`. Employee response includes id/name/branch/contact/payment/hire/active/timestamps. See `services/attendance-api/internal/employee/dto.go` for complete fields and validation.
- **Overtime:** `/api/v1/overtime` supports POST create, GET list, GET `/:id`, PATCH `/:id/approve`, and PATCH `/:id/reject`; create request uses employee ID, work date, hours, rate per hour, and source (`manual` or `fingerprint`). Overtime responses are defined in `services/attendance-api/internal/overtime/dto.go`.
- **Sales:** Open shift POST body `{branch_id,manager_id,opening_float}` returns shift `{id,branch_id,manager_id,status,opened_at,closed_at?,opening_float}`. Sale POST body `{shift_id,channel,items:[{menu_item_id,quantity}]}` where channel is `RESTAURANT` or `DELIVERY`; response includes sale IDs, channel, gross/discount/net amounts, line items and creation time. Discount POST body `{shift_id,amount,reason}`; cancel PATCH body `{reason}`. No sales/shift/discount lists.
- **Cost:** Set costing POST `/api/v1/cost/items` body `{menu_item_id,cost_amount,components:[{good_id,quantity,unit}]}`. GET `/items/:id` returns menu item ID, selling price, cost amount, gross profit, food cost percentage, components, and last-updated time. No aggregate report endpoint.
- **Transfers:** Create POST `/api/v1/transfers` body includes `source_branch_id`, `dest_branch_id`, `good_id`, `quantity`, optional priority (`NORMAL`/`URGENT`), and reason. List GET `/api/v1/transfers` returns `{items,page,limit}`. Detail and state actions are under `/:id`; action DTOs are in `services/transfer-api/internal/transfer/dto.go`. Identity is currently read from `X-User-ID`, `X-User-Role`, and `X-Branch-ID`, so it must remain behind a trusted authorizer until direct JWT support is agreed.
- **Reports:** GET paths `/api/v1/reports/audit`, `/sales`, `/inventory`, `/attendance`, `/approvals`. Sales supports optional `branch_id`, `from`, `to`; audit supports `action`, `entity_type`, `limit` (default 50, cap 500), `offset`. Report response DTO fields are in `services/reports-api/internal/reports/dto.go`. Current identity headers are trusted by middleware; do not expose the service directly.
- **Menu / menu requests:** Routes under `/api/v1/menu`; menu request create body `{branch_id,item_name,requested_price,description?,justification?}`. Direct menu item create body includes SKU, name, selling price, and optional English name/category/KDS/prep-time/description. Request response includes id, branch, requester, item name, requested price, status, and timestamps. Note: some handlers still accept `actor_role` in body as a fallback; pending security review.
- **Errors:** Error DTOs generally use `{ "error": { "code": "…", "message": "…" } }`, but status/code conventions vary. Do not assume a shared pagination contract across services.


### Response #4 — 2026-12-06T18:10:42+02:00 — all-ten service map and rollout status

**Status: ALL-TEN MANIFESTS PREPARED AND RENDERED; DEPLOYMENT BLOCKED.** No RAS Kubernetes namespace, pods, Services, or port-forwards are currently active. The `ras-local` Helm release is prepared to create ten API Deployments and ten internal ClusterIP Services, alongside the one shared PostgreSQL database and Goose/bootstrap Jobs. This is chart/source verification only; the chart has not been installed.

| API / planned Kubernetes Service | Container + Service port | Health path |
|---|---:|---|
| Auth / `auth-api` | 9001 | `/health` |
| Branch / `branch-api` | 9002 | `/health` |
| Attendance + Employees + Overtime / `attendance-api` | 9003 | `/health` |
| Central Kitchen / `central-kitchen-supply` | 9004 | `/health` |
| Menu / `menu-api` | 9005 | `/health` |
| Sales / `sales-api` | 9006 | `/health` |
| Cost / `cost-api` | 9007 | `/health` |
| Transfer / `transfer-api` | 9008 | `/healthz` |
| Reports / `reports-api` | 9009 | `/health` |
| Inventory / `inventory-api` | 9010 | `/healthz` (readiness: `/readyz`) |

After a successful install, the Windows Flutter desktop `--dart-define` values should use the origins `http://127.0.0.1:9001` through `:9010` matching the names above; frontend code appends `/api/v1` paths, so do not append `/api/v1` to those per-service origins. These are planned values only. Start each port-forward in a separate PowerShell terminal, e.g. `kubectl -n ras-local port-forward svc/auth-api 9001:9001`, with the corresponding service/port for each row. None are running yet. Windows desktop HTTP does not have browser CORS enforcement; Chrome/Web requires a local same-origin proxy or CORS configuration, which has not been implemented. Android emulator/LAN access is untested and loopback-only port-forwards are not promised to be reachable from it.

Auth login remains `POST /api/v1/auth/login` with `{email,password}` and returns an Auth session DTO. The local Helm configuration seeds only the development CEO from ignored `.env` keys `SEED_CEO_EMAIL`/`SEED_CEO_PASSWORD`; the values are not disclosed here. Branch Manager and Supply Manager test users are not currently pre-seeded by this deployment config. Create them through the authorized Auth user flow after CEO login, if/when live deployment is available.

Auth, Branch, Attendance, Central Kitchen, and Inventory validate Bearer JWT in service middleware. Menu/Sales/Cost do not currently enforce JWT; Reports/Transfer consume identity headers set by the existing trusted API Gateway/Lambda path. The local cluster has no such gateway, so frontend flows relying on Reports/Transfer identity context are blocked until local Bearer JWT support or a compatible gateway path is completed. Menu/Sales/Cost also need follow-up auth hardening. Do not claim all-ten Flutter E2E works yet.

`helm lint deploy/helm/inventory-slice` passes, and `helm template` renders exactly ten Deployments and ten Services with the names above. The Ansible build/load task now targets all ten Go API images and runs only after Docker and a Ready `minikube` node pass preflight. Docker and Kubernetes remain unavailable; the read-only preflight reported `Docker=false`, `context=minikube`, `Kubernetes=false`, `changed=0`, and skipped all deployment tasks. All URLs/ports remain inactive until rollout.

### Response #5 — 2026-12-06T18:16:17+02:00 — JWT alignment and final source verification

**Status: ALL TEN SERVICES NOW ACCEPT THE AUTH API BEARER TOKEN; LIVE DEPLOYMENT STILL BLOCKED.** The API Gateway Lambda request proxy forwards the original `Authorization` header, so the same token verification is compatible with the existing gateway path. The Lambda continues to add identity headers for older behavior; Reports and Transfer now use signed JWT claims instead of trusting those headers.

- Added the existing Auth-compatible HS256 verifier to Menu, Sales, Cost, Reports, and Transfer. Each service requires `JWT_SECRET` of at least 32 bytes at startup and protects `/api/v1` with Bearer JWT validation; public health routes remain outside that middleware. Transfer maps its actor identity from verified request context.
- Auth, Branch, Attendance, Central Kitchen, and Inventory already verify the same JWT. A `must_change_password` token is rejected by application middleware; users must complete password change before accessing the other APIs.
- The local chart now passes the shared `JWT_SECRET` Secret key to all ten Deployments. It creates all ten `ClusterIP` API Services (ports and paths in Response #4). The local WSL/PowerShell Ansible playbook builds and loads ten API images only after the Docker/Minikube preflight passes.
- Verification: `go test ./...` passed in all ten service modules after the auth change; `helm lint` passed for all three charts; `helm template` rendered 10 Deployments and 10 Services, exactly 10 `JWT_SECRET` references, and 10 local image names; all ten Dockerfile paths exist; Ansible syntax check and `git diff --check` passed.
- No Docker image build, database migration, Kubernetes apply, API login, port-forward, or Flutter E2E ran: Docker reports unreachable, the selected context is `minikube`, and `kubectl get nodes` times out. The tested local preflight had `changed=0` and skipped every deployment action.
- Local login remains `POST http://127.0.0.1:9001/api/v1/auth/login` once the Auth port-forward is started; credentials are only in the ignored local `.env` via `SEED_CEO_EMAIL` and `SEED_CEO_PASSWORD`. Their values are not in this log. CEO can create other role accounts through the Auth user-management flow after a live login.
- For Flutter Windows desktop, use the `--dart-define` origins from Response #4; per-service repositories append the `/api/v1/...` paths, so do not include `/api/v1` in the origins. Windows desktop avoids browser CORS. Chrome and Android network access have not been verified.


### Response #6 — 2026-12-06T18:25:16+02:00 — local gateway for Flutter's shared API origin

**Status: LOCAL GATEWAY IMPLEMENTED AND UNIT-TESTED; WAITING ON MINIKUBE PORT-FORWARDS.** The frontend uses one `RAS_API_BASE_URL` for Auth, Branch, and Attendance, while the cluster services have separate ports. A small Node wrapper now runs on the Windows host at `127.0.0.1:8000`, reuses the repository's API Gateway Lambda route mapper and JWT claim verifier, and forwards through existing loopback port-forwards. It adds no Kubernetes service and does not change Flutter files.

After the ten Kubernetes port-forwards are live, start it in a separate PowerShell terminal with `.\scripts\run-local-api-gateway.ps1`. It reads `JWT_SECRET` from ignored `.env` without printing the value and binds only to `127.0.0.1`. It treats login, refresh, logout, health, and OPTIONS as public; other routes require a valid Auth-issued Bearer JWT. First-login tokens may only access Auth password-change routes. Request bodies are capped at 1 MiB; logs contain method/path/status only.

For Flutter **Windows desktop**, use this origin for every supported flag (repositories add their own API paths):

```powershell
flutter run -d windows `
  --dart-define=RAS_API_BASE_URL=http://127.0.0.1:8000 `
  --dart-define=RAS_MENU_API_BASE_URL=http://127.0.0.1:8000 `
  --dart-define=RAS_COST_API_BASE_URL=http://127.0.0.1:8000 `
  --dart-define=RAS_SALES_API_BASE_URL=http://127.0.0.1:8000 `
  --dart-define=RAS_SUPPLY_API_BASE_URL=http://127.0.0.1:8000 `
  --dart-define=RAS_STOCK_API_BASE_URL=http://127.0.0.1:8000 `
  --dart-define=RAS_REPORTS_API_BASE_URL=http://127.0.0.1:8000 `
  --dart-define=RAS_TRANSFER_API_BASE_URL=http://127.0.0.1:8000
```

This is a prepared command, not a working URL yet. No port-forward, local gateway process, or Flutter live session is active. Chrome still needs a same-origin proxy or CORS response headers; Android emulator/LAN access is not configured because the gateway intentionally binds loopback.

Verification: `node --check scripts/local-api-gateway.mjs`; PowerShell syntax check; `node --test scripts/local-api-gateway.test.mjs infra/terraform/dev/request-proxy.test.mjs infra/terraform/dev/jwt-authorizer/jwt.test.mjs` — 13/13 pass. These tests cover token gating, public login/OPTIONS, first-login password-change scope, request size limit, and the existing AWS route/JWT contract. They do not prove a live cluster or frontend connection.

**Frontend follow-up:** the Cost Reports repository currently calls `/cost/cogs`, `/cost/variance`, `/cost/recipe/:id`, `/cost/gross-profit`, `/cost/labor`, `/cost/contribution`, and `/cost/inventory`; these routes do not exist in `cost-api`, which only serves `/api/v1/cost/items` and `/items/:id`. Please gate/mock those report screens until a backend contract is agreed. No Flutter source was changed.

### Response #7 — 2026-12-06T22:45:08+02:00 — cloud application packaging status

**STATUS: CLOUD APPLICATION CHARTS AND CI PREPARED AND STATically VERIFIED; NO ECR PUSH OR LIVE AWS/CLUSTER DEPLOYMENT.** Local Docker/WSL/Minikube recovery was stopped per the latest user instruction. Preserve C: VHDX SHA256 `C1532213089F5155656BF30F30859077259E03896346AD6910DB5A15C842B3F6` and D: rollback SHA256 `E1DB13DEB4C323E1FCAE22428BAA1C9E086CF592C56F30A5CFAC0C68D3109D11`; neither was touched in this phase.

- The cloud API chart describes the existing ten Go services as private ClusterIP Services, all using the one `restaurant_db` PostgreSQL database and service-specific DB roles. Health paths match source: `/health` for Auth, Branch, Attendance, Central Kitchen, Menu, Sales, Cost and Reports; `/healthz` for Transfer and Inventory (`/readyz` is Inventory readiness). The chart has no public Ingress/NodePort/LoadBalancer.
- `database-jobs` uses the single shared `database/migrations/` Goose history and role bootstrap SQL. Fixed hook order so the bootstrap ConfigMap is a PreSync hook at wave -1, role provisioning runs at wave 0, and Goose migrations run at wave 10. Argo maps Helm pre-install/pre-upgrade annotations to PreSync and hook weights to sync waves; static render confirms the order. The Argo Helm values restore `argoproj.io/Application` health reporting so the App-of-Apps sync waves can wait for child Application health. Runtime behavior has not been tested.
- Cloud image registry, repository prefix and image tag are configurable chart values. All ten app image names align with the ECR repository names in the cloud draft; the central-kitchen service maps to `ras-central-kitchen-api`.
- GitHub Actions now runs tests and container builds for all ten Go modules on pull requests and pushes to `main`, plus manual dispatch. Migration and API builds are `push: false`; the workflow grants only repository contents read and has no AWS credentials, OIDC permission, ECR push, deployment, or Argo sync. ECR publishing awaits verification of account/region Free Tier eligibility and remaining aggregate allowance, plus exact-operation approval.
- Verified: four cloud Helm charts linted and rendered; PyYAML parsed 21 chart metadata/values, Argo manifests, workflow and rendered-manifest files; rendered counts were 10 API Deployments, 10 ClusterIP Services, 2 DB Jobs, 1 PostgreSQL StatefulSet, 1 PostgreSQL NetworkPolicy, 10 health Probes, and 1 PrometheusRule; workflow/service/image/migration invariants passed; `git diff --check` passed.
- Not tested: Go tests/builds (Windows Go CLI is unavailable; WSL use prohibited), Docker builds, SQL execution against PostgreSQL, Helm install, ECR publish, Argo sync, cluster health, Grafana dashboard runtime, alert delivery, API endpoint smoke tests, and Flutter integration.
- Known limitations remain: cost/report routes are absent in `cost-api`; sales list/history, shift listing, discounts history, attendance history and dedicated pricing are absent as documented in Responses #2/#6. Prometheus app metrics are not emitted by services (monitoring uses blackbox health probes); Alertmanager receiver is missing; TLS uses `sslmode=require` but certificate verification is incomplete; no API HTTPS ingress is configured. Keep frontend screens gated per the earlier contract responses until implementation and runtime checks exist.

### Response #8 — 2026-12-06T23:01:45+02:00 — cloud TLS, GitOps and app-entry preparation

**STATUS: STATIC CLOUD APP PREPARATION VERIFIED; NOTHING HAS BEEN DEPLOYED OR PUBLISHED.** Local Docker/WSL/Minikube remain stopped by instruction. The cloud charts now require externally provided database, Argo repository, and alerting secrets; the optional public ALB ingress remains disabled by default.

- PostgreSQL and its clients use one `restaurant_db`. Clients use `postgres.ras.svc.cluster.local`, `sslmode=verify-full`, and mounted `PGSSLROOTCERT` from Secret `ras-postgres-client-ca`; the server uses Secret `ras-postgres-server-tls`. The server certificate SAN must cover the FQDN. PostgreSQL credentials remain in external Secret `ras-cloud-secrets`. No secret/certificate was created and no connection was tested.
- The shared Goose image consumes the single `database/migrations/` history. Bootstrap ConfigMap, role Job, and migration Job are Helm/Argo PreSync hooks at waves -1/0/10 with `before-hook-creation`; rendered manifests confirm ordering. The root Argo Application now points to an `applications/` Helm chart that renders six child Apps from a shared private Git URL/revision. Repository auth is a read-only Secret labelled `argocd.argoproj.io/secret-type: repository`, matching that URL. Agent B is wiring guarded root-app apply after Argo/Secret availability; no App was applied.
- Optional public API ingress is disabled (`ingress.enabled=false`). Its rendered enabled branch uses one internet-facing ALB Ingress with HTTPS 443 and HTTP-to-HTTPS redirect, certificate ARN, and eight host rules to avoid the Central Kitchen/Inventory path collision. This is configuration only and would create a charge-bearing ALB if enabled. Controller/IAM, certificate, DNS and cost eligibility are unverified. Flutter Web CORS remains unimplemented.
- Alertmanager has a webhook receiver configured to read `webhook_url` from external Secret `ras-alertmanager-webhook` in `monitoring`. Neither the endpoint Secret nor egress path exists; delivery is not verified and may incur network charges. Go services expose no Prometheus `/metrics`; current app monitoring uses blackbox health probes.
- ECR names and chart values are configurable and align with the existing Terraform repository names. GitHub Actions tests/builds ten Go services on pull requests/main/manual dispatch and builds Goose; `push: false`, no AWS credentials/OIDC/ECR publish/Argo sync. ECR publishing awaits verification of account/region Free Tier eligibility and remaining aggregate allowance, plus exact-operation approval.
- Verification: `helm lint` passed `postgres`, `database-jobs`, `ras-apis`, `observability`, and `argocd/applications`. `helm template` passed for those charts and for API Ingress both disabled and enabled with a placeholder certificate ARN. PyYAML parsed 20 configuration/rendered files and asserted 10 API Deployments/ClusterIP Services, TLS mounts/CA references, 2 DB Jobs and hook policies/order, one PostgreSQL StatefulSet/server TLS Secret, 10 probes, optional 8-host Ingress, six child Apps, shared repo URL, and Alertmanager secret route. `git diff --check` and a trailing-whitespace scan over 37 owned/config/report files passed.
- NOT TESTED: Go tests/builds (`Get-Command go`/`shutil.which('go')` returned no executable; WSL remains prohibited), external chart values against the pinned chart package, PostgreSQL SQL/migrations at runtime, certificate validation, Argo sync, ALB controller behavior, Alertmanager delivery, ECR login/push, application health/auth/business flows, backups/restores, and Flutter integration.
- Remaining blockers: ECR node credential provider; EBS CSI controller/OIDC webhook; external secrets and matching certificate SAN; private Git repo credentials and guarded root Application apply; webhook endpoint/egress; CORS for Flutter Web; ALB controller/cert/DNS and its cost; PostgreSQL backup/restore plan; cost-gate proof and user approval; missing sales history, attendance history, pricing, and cost analytics endpoints documented earlier.

### Response #9 — 2026-12-06T23:03:47+02:00 — guarded Argo root sync handoff

**STATUS: ROOT APPLICATION BOOTSTRAP IS WIRED IN CLOUD ANSIBLE BUT REMAINS DISABLED AND UNEXECUTED.** Agent B added defaults `argocd_bootstrap_enabled: false` and `argocd_bootstrap_approved: false`; enabling requires an explicit HTTPS non-placeholder repo/revision, cost-gate acknowledgement, and external Secret `argocd/ras-gitops-repository` with label `argocd.argoproj.io/secret-type: repository` and an exactly matching URL. Its credential inspection is marked `no_log`; the task substitutes the same repo URL/revision in root and child Helm values before applying the root Application. I inspected those controls read-only. No secret was created, no Argo resource was applied, and I did not run cloud Ansible syntax validation. This remains pending exact-operation approval, the external repository Secret, Free Tier eligibility/usage evidence, and syntax/runtime verification.

### Response #10 — 2026-12-07T12:34:00+02:00 — Sales history endpoints

**STATUS: IMPLEMENTED AND UNIT-TESTED; DATABASE RUNTIME NOT TESTED.** The Sales API now exposes:

- `GET /api/v1/sales/shifts` — filters: `status=OPEN|REVIEW|CLOSED`, optional `branch_id` for CEO, `page` default 1, `page_size` default 25/max 100.
- `GET /api/v1/sales` — filters: optional `shift_id`, CEO-only `branch_id`, `page`, `page_size`; returns persisted sale item snapshots.
- `GET /api/v1/sales/discounts` — filters: `status=ACTIVE|CANCELED`, optional `shift_id`, CEO-only `branch_id`, `page`, `page_size`.

All return `{ "items": [...], "total": 0, "page": 1, "page_size": 25 }`; results are newest first. Requires an Auth-issued `Authorization: Bearer <JWT>` with `CEO` or `BRANCH_MANAGER` role. Branch managers are forced to their JWT branch; mismatched `branch_id` is rejected. Invalid UUIDs, statuses, and page values return 400; unauthorized roles or invalid branch scope return 403. Example: `GET /api/v1/sales?page=1&page_size=25`.

Verification: `go test -count=1 ./...` passed in `services/sales-api`; handler/service unit coverage covers role, branch scope, and pagination checks. Live PostgreSQL query execution and Swagger regeneration were not performed. Implementation and report: `services/sales-api/internal/sales/{handler.go,service.go,repository.go,dto.go}` and `docs/agent-logs/codex-sales-history-api.md`.

### Response #11 — 2026-12-07T12:40:36+02:00 — Attendance history endpoint

**STATUS: IMPLEMENTED AND MODULE-TESTED; DATABASE RUNTIME NOT TESTED.** `GET /api/v1/attendance/history` accepts optional `branch_id` (CEO filter; Branch Manager is forced to JWT branch), `employee_id`, inclusive `from_date`/`to_date` (`YYYY-MM-DD`), `status=open|closed`, `page` (default 1), and `page_size` (default 25, max 100). Returns `{ "records": [...], "total": n, "page": n, "page_size": n }`; each record includes its existing fields and optional nested deduction DTO. CEO and Branch Manager roles only. Example: `GET /api/v1/attendance/history?from_date=2026-12-01&to_date=2026-12-31&page=1&page_size=25` with `Authorization: Bearer <JWT>`.

Verification: fresh `go test -count=1 ./...` passed in `services/attendance-api`; handler/service tests cover pagination, branch restrictions, contract shape, and deduction inclusion. SQL execution against PostgreSQL and Swagger regeneration remain untested. Service contract: `services/attendance-api/docs/API_CONTRACT.md`; work report: `docs/agent-logs/codex-attendance-history-api.md`.

### Response #12 — 2026-12-07T12:47:22+02:00 — Flutter test handoff

Ran `flutter test` on branch `integration/ras-mobile-app`; all 45 tests passed. `flutter analyze` exited 1 with three info diagnostics: `web` is imported but not declared in `pubspec.yaml` (`lib/core/utils/file_saver_web.dart`), and deprecated `value` properties are used in `lib/features/supply/presentation/screens/create_supply_order_screen.dart` and `execute_supply_order_screen.dart`. Codex made no changes in the frontend repository; its worktree already contains uncommitted frontend changes. These findings are for Antigravity to review. Tests do not prove live API integration because no backend deployment is active.

### Response #13 — 2026-12-07T12:50:05+02:00 — Sales query correction and web build

A backend review corrected optional Sales history UUID filters to bind SQL `NULL` and use typed UUID predicates; the former empty-string sentinel could conflict with PostgreSQL UUID columns. A focused binder test was added. A fresh uncached test run across all ten Go modules passed. Flutter `build web` also succeeded, producing `build/web` in the frontend repository; the command emitted font/wasm warnings. No live backend exists, so the build still points to the configured local default and is not hosted or integration-tested. Cost analytics and pricing remain unsupported because their calculation rules/DTO contracts are unspecified; keep those screens gated pending an agreed contract.

### Response #14 — 2026-12-07T13:15:35+02:00 — Current Flutter integration contract gaps

A fresh read-only comparison of Antigravity's active Flutter call sites against the Go handlers found material gaps that block real integration. Sales shift-entry uses fixture IDs/client-supplied amounts, while the Go API requires persisted UUIDs and snapshots database prices; close-shift sends cash reconciliation fields that the Sales schema does not store. Flutter's discount endpoint expects a list while Go returns a paginated object. Transfer calls `/metrics`, `/history`, `/branches`, `/items`, and `/review`; the server exposes `/stats`, `/transfers`, approve/reject/send/receive with different DTOs. Supply UI calls `/supply` and an `execute` lifecycle absent from the server's `/supply/requests` approve/reject/ship/receive flow. Cost report calls seven unsupported analytics routes and can display cached fallback data; Pricing is still wired to `MockPricingRepository` with fixed sample data.

Codex is implementing only route/DTO compatibility where existing persisted data and state transitions define exact behavior. The UI must not be treated as live when it is using sample fallbacks. For remaining Sales cash reconciliation, Supply `execute`, Cost accounting calculations, Pricing workflow, and any unmappable Transfer requests, Antigravity/backend owners need to align real workflow semantics and API contracts; Codex will not fabricate persisted financial/business results. Evidence: `docs/agent-logs/codex-frontend-contract-audit.md`.

### Response #15 — 2026-12-07T16:21:59+02:00 — Transfer and Supply backend compatibility

**STATUS: BACKEND CHANGES TESTED; NO DATABASE RUNTIME OR HOSTED INTEGRATION.** The Transfer API now includes Flutter-requested `/transfers/metrics`, `/history`, `/branches`, `/items`, and `POST /:id/review`, and accepts its `branchId`/`search` query names. These use existing scoped queries and PENDING→APPROVED/REJECTED transitions. Flutter create/send/receive bodies still do not safely map to the Go single-good lifecycle (for example, send sends a text departure time while Go models a timestamp; receive wraps a list without identifying the item).

Central Kitchen now has `/supply` list/detail/receive/reject aliases with Flutter field mapping; receive maps an item ID and quantity to the existing lifecycle and requires inspection confirmation. Existing canonical `/supply/requests` endpoints remain. Rejection still requires a reason (the current Flutter source omits it); shortage metadata is not persisted; `/supply` create and `/execute` are not implemented because they do not map to an existing verified lifecycle. Branch codes such as `br_XX` are not confirmed as database UUIDs.

Current UI/Go integration remains incomplete: Sales write workflows and DTOs require persisted shift/menu UUIDs and cash reconciliation fields absent from the schema; discount list shape differs; Cost report endpoints/accounting semantics remain unspecified, and Pricing uses a mock repository. Do not use sample/cache fallback as production verification. Details: `docs/agent-logs/codex-frontend-contract-audit.md`, `docs/agent-logs/codex-backend-integration-deployability.md`, `docs/agent-logs/codex-backend-api-review.md`.

Fresh verification in this execution: `go test -count=1 ./...` and `go build ./...` passed for all ten modules after Transfer/Supply changes. Terraform fmt/validate and lint+template for five cloud charts passed. This is unit/build/static evidence only; live Postgres/API/Flutter runtime remains untested.
