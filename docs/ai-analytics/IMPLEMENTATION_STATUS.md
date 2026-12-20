# AI Analytics Integration — Implementation Status

Updated: 2026-12-20
Working branch: `codex/ai-integration-readiness`

## Verified current behavior

Flutter calls these authenticated Go API paths:

- `GET /api/v1/ai/sales-forecast?horizon_days=N[&branch_id=UUID]`
- `GET /api/v1/ai/ingredient-demand?horizon_days=N[&branch_id=UUID][&ingredient_id=UUID]`
- `GET /api/v1/ai/inventory-waste?horizon_days=N[&branch_id=UUID]`
- `GET /api/v1/ai/staffing-anomalies[&branch_id=UUID]`
- `GET /api/v1/ai/model-evaluation`

The Go Reports API currently registers only `GET /api/v1/ai/model-evaluation`. The four prediction requests therefore cannot succeed yet.

The Python inference service exposes:

- `POST /v1/forecast/sales`
- `POST /v1/forecast/ingredients` (returns both demand and waste predictions)
- `POST /v1/anomalies/staffing`
- `GET /v1/models/status`

There is no dedicated Python inventory-waste route. Waste prediction is bundled into ingredient inference.

## Existing database evidence

Repository migrations define:

- Sales: `sales`, `sale_items`, `shifts`
- Ingredients/recipes: `goods`, `recipe_components`, `menu_item_costs`
- Inventory: `inventories`, `inventory_movements`
- Staffing: `employees`, `attendance_records`, `overtime`

The feature-schema migration grants `reports_app` SELECT on `goods`, `inventories`, `sales`, and `supply_requests`, but not `sale_items` or `recipe_components`. Separately, the attendance migration conditionally grants `reports_app` SELECT on `employees`, `attendance_records`, and `overtime`. The actual deployed grants still need verification before changing permissions.

Important limitation: inventory movements are not proof of waste. Waste predictions must not be presented as actual waste unless a reliable waste-recording source exists.

## Task register

### AI-01 — Mobile API contract audit
Status: DONE
Evidence: inspected the Flutter API repository, interface, models and screen. Four prediction GET paths and one evaluation GET path are confirmed.

### AI-02 — Go route and auth audit
Status: DONE
Evidence: inspected Reports API route registration, AI evaluation handler and JWT middleware. The API group is protected by JWT middleware. CEO, branch-manager and supply-manager roles are normalized by the middleware.

### AI-03 — Inference service contract audit
Status: DONE
Evidence: inspected FastAPI request models and inference routes. Python accepts POST bodies, not the GET query contract used by Flutter. A Go adapter is required.

### AI-04 — Sales forecast adapter
Status: NOT STARTED
Blockers: implement branch-scoped historical daily revenue query, request validation, Go-to-FastAPI call and Flutter response mapping. Confirm model artifact availability and minimum 30 distinct daily records.

### AI-05 — Ingredient demand adapter
Status: NOT STARTED
Blockers: join sales/sale_items to recipe_components and goods with branch scope; verify quantity semantics and deployed reports_app read grants; convert to inference request shape.

### AI-06 — Inventory waste adapter
Status: NOT STARTED
Blockers: identify an actual waste-recording source. Do not infer waste from generic OUT movements or adjustments. Python currently returns waste as part of ingredient inference, so Go needs a separate response mapping or Python needs a dedicated route.

### AI-07 — Staffing anomaly adapter
Status: NOT STARTED
Blockers: derive completed attendance hours from attendance_records, exclude open/incomplete records, enforce branch scope and map employee identity safely. Verify model artifact and minimum history.

### AI-08 — Database permissions and branch isolation
Status: NOT STARTED
Blockers: verify deployed grants and authorization behavior for each permitted role before adding any grant. Never trust a caller-supplied branch_id for a branch manager.

### AI-09 — Tests
Status: NOT STARTED
Required: handler tests, inference-client tests with an HTTP test server, role/branch isolation tests, malformed and insufficient-history tests, and response-contract tests.

### AI-10 — Deployment and APK verification
Status: NOT STARTED
Blockers: deploy the private inference service and configure its internal URL/credentials; verify model artifacts; deploy Go API changes; then run Flutter analysis/tests and build a new APK.

## Model-quality warning

The current evaluation endpoint marks the regression models experimental and reports negative holdout R² for sales, ingredient demand and inventory waste. They must remain experimental and must not be used as operational recommendations until retrained and evaluated on representative RAS data.

## Safety and compatibility decisions

- Flutter calls only the authenticated Go API.
- The Python inference service remains private.
- Branch authorization is enforced server-side.
- No fabricated history or fallback predictions.
- Changes remain isolated to this branch; the working release is untouched.
