# AI Analytics Integration Contract

Status: implementation contract; not a claim that prediction endpoints are deployed.

## Public API boundary

Flutter calls only the authenticated Reports API. The Python inference service is private and must never be called by the mobile client.

| Method | Go API route | Python inference route |
|---|---|---|
| GET | /api/v1/ai/sales-forecast | POST /v1/forecast/sales |
| GET | /api/v1/ai/ingredient-demand | POST /v1/forecast/ingredients |
| GET | /api/v1/ai/inventory-waste | POST /v1/forecast/ingredients (waste projection subset) |
| GET | /api/v1/ai/staffing-anomalies | POST /v1/anomalies/staffing (per closed attendance record) |
| GET | /api/v1/ai/model-evaluation | Go API static evaluation metadata |

The Flutter client accepts optional `horizon_days` on sales, ingredient, and waste routes; optional `branch_id` on all branch-scoped routes; and optional `ingredient_id` on ingredient demand. The branch manager's scope must come from the verified JWT claim, never from the query string. CEO may request an individual branch or all branches. Supply-manager access must follow the existing reports policy and must not widen branch scope accidentally.

## Response shape required by Flutter

All prediction responses should include:
- `is_sample_data: true`
- `data_source: "public_sample_dataset"`
- `branch_id` (empty only for an authorized all-branch CEO result)
- `horizon_days` where the screen has a horizon
- `items`, `points`, or `models` in the exact form below.

Sales:
`{ "horizon_days": 7, "points": [{"date":"YYYY-MM-DD","actual":null,"predicted":0.0}], "total_predicted_revenue":0.0, "average_daily_predicted":0.0, "total_actual_revenue":null, "is_sample_data":true, "data_source":"public_sample_dataset", "branch_id":"..." }`

Ingredient demand:
`{ "horizon_days":7, "items":[{"ingredient_id":"uuid","ingredient_name":"Rice","unit":"kg","predicted_quantity":0.0,"historical_quantity":0.0,"series":[]}], "is_sample_data":true, "data_source":"public_sample_dataset", "branch_id":"..." }`

Waste:
`{ "horizon_days":7, "items":[{"ingredient_id":"uuid","ingredient_name":"Rice","unit":"kg","predicted_waste_quantity":0.0,"risk_level":"medium","explanation":"Experimental estimate"}], "total_predicted_waste":0.0, "is_sample_data":true, "data_source":"public_sample_dataset", "branch_id":"..." }`

Staffing:
`{ "items":[{"employee_id":"uuid","employee_name":"Employee","date":"YYYY-MM-DD","recorded_hours":0.0,"expected_hours":0.0,"anomaly_score":0.0,"reason":"Unusual recorded hours; not evidence of misconduct.","branch_name":"..."}], "is_sample_data":true, "data_source":"public_sample_dataset", "branch_id":"..." }`

Model evaluation retains `overall_status` and `models`, including model_name, status, is_experimental, optional mae/rmse/r2, dataset_source, and notes.

## Data and safety constraints

1. The Python service requires at least 30 distinct daily sales observations and at least 30 historical observations per ingredient.
2. Ingredient features require genuine historical usage and waste measurements. Do not silently substitute zero waste because no waste measurement exists.
3. `inventory_movements.type = 'OUT'` is not proof of waste. Transfers, consumption, corrections, and disposals must not be conflated.
4. Staffing inference requires closed attendance records and employee-relative historical hours. Exclude open/incomplete records.
5. Staffing anomalies are statistical deviations only; never label them misconduct or proof of wrongdoing.
6. Every model result remains experimental. The artifacts were trained on public Sushi sample data and have negative holdout R² for the regression models. Do not present results as operational recommendations.
7. Missing data or unavailable models must return a stable, documented error response (prefer HTTP 503 for unavailable model/service and 422 for insufficient history), not fabricated predictions.
8. Normalize duplicate/empty ingredient identifiers before returning data; use stable UUID identifiers from the database.

## Deployment boundary

The Go API needs a private base URL for the inference service and bounded HTTP timeouts. The inference container needs read-only access to the four model objects in S3 using its runtime identity. Do not put AWS credentials in source, images, or mobile configuration. Keep inference service networking private.

## Repository deployment audit (source inspection)

The existing `.github/workflows/ai-inference.yml` runs Python contract tests and compilation; it does not build/publish an inference image or deploy the service.

The checked-in local Ansible deployment list includes ten Go APIs and the database migration image, but does not include `services/ai-inference`. The inspected AWS development deployment image list and SSM deployment loop likewise include `ras-reports-api` but do not include an AI inference image/service. Therefore a Go-to-inference runtime URL and private service target are not established by these deployment scripts.

The AWS development deployment currently checks Reports API health, but no AI inference health endpoint is part of that deployment sequence. The AI inference Dockerfile exposes port 8080, while its service has only been verified as source code in this audit.

These are source-level findings only. They do not prove whether a manually provisioned inference service or model objects exist in AWS. Confirm live resources and S3 objects with authorized AWS access before claiming deployment readiness.
