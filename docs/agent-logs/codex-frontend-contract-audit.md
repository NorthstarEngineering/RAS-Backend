# Frontend/API Contract Audit — 2026-12-07T13:08:37+02:00

- Agent: `frontend_contract_audit`.
- Task: Compare current Antigravity Flutter call sites and DTO expectations to the actual Go API routes; make only backend fixes supported by a clear contract.
- Files inspected: adjacent Flutter `lib/core/network/api_config.dart`, `lib/core/di/service_locator.dart`, Auth/Attendance/Branch/Employee/Menu repositories, `features/operations/operations_api.dart`, new Sales/Transfer/Supply data sources, `features/cost_reports/data/repositories/http_cost_repository.dart`, and Pricing repository; backend `infra/terraform/dev/request-proxy.mjs`, Sales/Cost/Reports/Transfer/Inventory handlers, and route registration references.
- Result: PASS (contract inspection); no backend source changed because the newly added frontend contracts contain incompatible route/DTO semantics that cannot safely be inferred as aliases. No Flutter file was changed.

## Verified integration mismatches

1. **Single API origin and route rewriting:** Flutter's common `ApiConfig` defaults to `http://localhost:8000/api/v1`; the local/API Gateway proxy is the only inspected component that rewrites the legacy route vocabulary (`/central-kitchen/*` to the Central Kitchen API root and `/stock/*` to `/inventory/*`). Direct cloud service routing needs equivalent explicit rewrites or a gateway. The backend service handlers do not mount all Flutter-facing prefixes themselves.
2. **New Sales screens:** Flutter `SalesRemoteDataSource` calls `POST /sales/shift/entry`, `GET /sales/shift/review?shiftId=…`, `POST /sales/shift/close`, `GET /sales/shift/closed`, and `POST /sales/discounts/:id/cancel`. Go Sales currently exposes shift open/list/close-by-ID/summary, sales record/list, discount list/create, and `PATCH /sales/discounts/:id/cancel`. Existing endpoint semantics differ (method, path, body/query shape); a blind alias would risk closing the wrong shift or persisting different fields. Prior separate work added list/history endpoints but did not implement these UI-specific contracts.
3. **New Transfer screens:** Flutter calls `/transfers/metrics`, `/transfers/history`, `/transfers/branches`, `/transfers/items`, and `POST /transfers/:id/review`; Go Transfer exposes `/transfers`, `/transfers/stats`, `/:id`, and POST approve/reject/send/receive. Frontend sends camelCase payloads and approval/reception DTOs that differ from Go's current request structs. No safe alias without a deliberate mapping contract; fallback-to-empty behavior in the frontend can hide these 404s.
4. **New Supply screens:** Flutter calls `GET/POST /supply`, `GET /supply/:id`, and POST execute/receive/reject. Go Central Kitchen mounts `/supply/requests` and PATCH approve/reject/ship/receive. “Execute” has no equivalent in the backend lifecycle, and the incoming request models need an explicit mapping before adapting.
5. **Cost analytics:** Flutter `HttpCostRepository` expects `GET /cost/cogs`, `/variance`, `/recipe/:id`, `/gross-profit`, `/labor`, `/contribution`, and `/inventory`. Go Cost only mounts `POST /cost/items` and `GET /cost/items/:id`; Go Reports mounts sales/inventory/attendance/approvals/audit but not those costing analytics. Flutter returns cached reports on API errors, which can make stale/sample data appear usable. The Flutter DTOs describe response fields, but do not define accounting rules for COGS/variance/contribution/labor, data source completeness, or date/branch authorization semantics. I did not invent those calculations.
6. **Pricing:** Flutter service locator binds `PricingRepository` to `MockPricingRepository`; it contains fixed sample requests and 2024 dates. Go Menu supports menu item selling-price edits and menu item request lifecycle, but there is no dedicated pricing change-history/approval API equivalent. This is demonstrably mock-backed; production integration must not treat it as live.
7. **Existing direct API subset:** Auth, branches, employees, attendance check-in/out/deduction adjustment, overtime, menu, item-cost set/get, and the legacy operations routes have corresponding Go routes or proxy rewrites in the inspected sources. This confirms several existing areas are present, not that DB/runtime behavior has been tested.

## Failed inspection commands and corrections

- An initial `rg` invocation used Bash-style `services/*` arguments in PowerShell and failed with path syntax errors. Re-ran `rg` against the `services` root successfully.
- A combined read used frontend as the working directory for backend `infra/terraform/dev` and `services/...` paths, so those reads failed. Corrected the request using the backend repository workdir for proxy/backend files.
- Result of those inspection errors: no files or services changed.

## Implementation decision and next action

No API compatibility routes were added because that would encode guessed business semantics, accept different camelCase/snake_case contracts, or represent fixture data as production data. The missing API contracts and routes are enumerated above for owner integration; deployment is already independently blocked by AWS EC2 eligibility evidence. Suggested accountable follow-up is to align the Flutter owner on the canonical route/DTO contracts for the new Sales/Transfer/Supply/Cout/Pricing features, then implement server-side once semantics are explicit; do not modify Flutter sources in this audit.

- Validation: source inspection only; no tests run because no code changed. (The parent agent has separately freshly run all ten Go module tests.)
- Error/problem: Material API integration mismatches in newly added Flutter features and unspecified analytics semantics.
- Resolution/next action: Preserve exact findings, communicate to parent, leave these features unverified and avoid fake responses.
- Files changed: `docs/agent-logs/codex-frontend-contract-audit.md` only.

## Transfer Flutter compatibility implementation — 2026-12-07T13:15:52+02:00

- Agent: `frontend_contract_audit`.
- Task: Implement the requested Transfer read/review compatibility routes in Go only where the Flutter contract maps to existing Transfer domain rules.
- Actions: Added GET `/api/v1/transfers/metrics`, `/history`, `/branches`, `/items`; added POST `/api/v1/transfers/:id/review`; accepted existing `branch_id`/`q` plus Flutter `branchId`/`search` on list/stat filters. Metrics reuse `Stats`; history returns only terminal `RECEIVED`/`REJECTED` records; branch picker returns active branches (branch managers only see their assigned branch); stock picker returns active goods with positive stock in the requested active branch (branch managers cannot query another branch); review translates explicit approved/rejected decisions to existing `Approve`/`Reject`, preserving PENDING-only state transitions, source-branch authority, required rejection reasons, partial-quantity note requirement, and no inventory mutation during approval.
- Files changed: `services/transfer-api/internal/transfer/handler.go`, `model.go`, `repository.go`, `service.go`, new `compatibility_test.go`; package formatting also added final newlines to existing `dto.go` and `errors.go` (no semantic edits); this report.
- Validation: portable Go 1.27.2 `go fmt ./internal/transfer`; fresh `go test -count=1 ./...` PASS (`authn`, `transfer`); `go build ./...` PASS; `git diff --check -- services/transfer-api/internal/transfer` PASS (line-ending warnings only). Tests cover query aliases, approval/rejection mapping and validation, and route registration.
- Error/problem: First Go invocation resolved the portable Go path from the wrong subdirectory and did not run. Corrected to `..\..\.tools\go1.27.2\go\bin\go.exe`; tests/build then passed. No AWS, Docker, PostgreSQL, or runtime request was run.
- Remaining dependencies: `POST /transfers` create payload is still incompatible (frontend sends camelCase/multi-item shape while Go persists one `good_id` transfer); Flutter send/receive DTOs also differ from Go request DTOs. This task intentionally did not adapt these business-changing routes. PostgreSQL-backed SQL and HTTP tests remain unverified because no local DB/runtime is available.
- Next action: Parent should integrate these route changes and keep full transfer workflow blocked until create/send/receive DTO contracts are aligned and database-backed tests can run.
