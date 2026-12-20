# AI Analytics Integration — Implementation Status

Updated: 2026-12-20
Working branch: `codex/ai-integration-readiness`

## Verified current behavior

The Flutter AI analytics repository calls these authenticated Go API paths:

- `GET /api/v1/ai/sales-forecast?horizon_days=N[&branch_id=UUID]`
- `GET /api/v1/ai/ingredient-demand?horizon_days=N[&branch_id=UUID][&ingredient_id=UUID]`
- `GET /api/v1/ai/inventory-waste?horizon_days=N[&branch_id=UUID]`
- `GET /api/v1/ai/staffing-anomalies[&branch_id=UUID]`
- `GET /api/v1/ai/model-evaluation`

The Go Reports API currently registers only `GET /api/v1/ai/model-evaluation`. Therefore the four prediction requests cannot succeed yet.

The Python inference service currently exposes:

- `POST /v1/forecast/sales`
- `POST /v1/forecast/ingredients` (returns both demand and waste predictions)
- `POST /v1/anomalies/staffing`
- `GET /v1/models/status`

There is no dedicated Python inventory-waste route. Waste prediction is bundled into ingredient inference.

## Existing database evidence

The repository migrations define:

- Sales: `sales`, `sale_items`, `shifts`
- Ingredients/recipes: `goods`, `recipe_components`, `menu_item_costs`
- Inventory: `inventories`, `inventory_movements`
- Staffing: `employees`, `attendance_records`, `overtime`

The current migration grants `reports_app` SELECT on `goods`, `inventories`, `sales`, and `supply_requests`; it does not grant SELECT on `sale_items`, `recipe_components`, `employees`, or `attendance_records` in the inspected feature-schema migration. The attendance migration does conditionally grant SELECT on employees, attendance_records and overtime to reports_app. Actual deployed grants must be checked before changing permissions.

Important data limitation: inventory movements are not proof of waste. Waste predictions must not be presented as actual waste unless a reliable waste-recording source exists.

## Task register

### AI-01 — Mobile API contract audit
Status: DONE
Evidence: inspected `api_ai_analytics_repository.dart`, repository interface, models and screen. Four prediction GET paths and one evaluation GET path are confirmed.

### AI-02 — Go route and auth audit
Status: DONE
Evidence: inspected Reports API route registration, AI evaluation handler and JWT middleware. API group is protected by JWT middleware. CEO and branch-manager claims are available for authorization.

### AI-03 — Inference service contract audit
Status: DONE
Evidence: inspected FastAPI request models and inference routes. It accepts POST bodies, not the GET query contract used by Flutter. A Go adapter is required.

### AI-04 — Sales forecast adapter
Status: NOT STARTED
Blockers: implement branch-scoped historical daily revenue query, request validation, Go-to-FastAPI call, and Flutter response mapping. Confirm model artifact availability and minimum 30 distinct daily records.

### AI-05 — Ingredient demand adapter
Status: NOT STARTED
Blockers: join sales/sale_items to recipe_components and goods with branch scope; verify quantity semantics and reports_app read grants; convert to inference request shape.

### AI-06 — Inventory waste adapter
Status: NOT STARTED
Blockers: identify an actual waste-recording source. Do not infer waste from generic OUT movements or adjustments. Python currently returns waste as part of ingredient inference, so Go needs a separate response mapping or the inference service needs a dedicated route.

### AI-07 — Staffing anomaly adapter
Status: NOT STARTED
Blockers: derive completed attendance hours from attendance_records, exclude open/incomplete shifts, enforce branch scope, and map employee identity safely. Verify minimum history and model artifact.

### AI-08 — Database permissions and branch isolation
Status: NOT STARTED
Blockers: verify deployed role grants and the branch claim behavior for each permitted role before adding any grant. Never trust a caller-supplied branch_id for a branch manager.

### AI-09 — Tests
Status: NOT STARTED
Required: handler tests, query tests where feasible, inference-client tests with an HTTP test server, role/branch isolation tests, malformed and insufficient-history tests, and response-contract tests.

### AI-10 — Deployment and APK verification
Status: NOT STARTED
Blockers: deploy the private inference service and configure its internal URL/credentials; verify model artifacts are present; deploy the Go API changes; then run Flutter analysis/tests and build a new APK.

## Model-quality warning

The existing evaluation endpoint identifies the regression models as experimental and reports negative holdout R² values for sales, ingredient demand and inventory waste. These models must remain clearly labelled experimental and must not be used as operational recommendations until retrained and evaluated on representative RAS data.

## Safety and compatibility decisions

- Keep Flutter calling only the authenticated Go API.
- Keep the Python inference service private; do not expose it directly to the mobile app.
- Enforce branch authorization server-side.
- Do not fabricate training/history data or fallback predictions.
- Preserve the existing working app and current release; changes are isolated to this branch until verified.
