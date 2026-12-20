# AI Backend Implementation Report

## Modified & Created Files

- `services/reports-api/cmd/ai_predictions.go` — Added AWS SDK for Go v2 SageMaker Runtime (`sagemakerruntime.Client`) invocation with bounded 10s context timeout, per-route endpoint configuration (`SAGEMAKER_ENDPOINT_NAME`, `SAGEMAKER_SALES_ENDPOINT`, `SAGEMAKER_INGREDIENT_ENDPOINT`, `SAGEMAKER_WASTE_ENDPOINT`, `SAGEMAKER_STAFFING_ENDPOINT`), and `RAS_AI_INFERENCE_URL` HTTP fallback for local development.
- `services/reports-api/cmd/ai_predictions_test.go` — Added `TestSageMakerRuntimeInvocationAndErrors` covering SageMaker `InvokeEndpoint` success and timeout/503 error handling.
- `services/reports-api/go.mod` / `go.sum` — Added `github.com/aws/aws-sdk-go-v2/aws`, `config`, and `service/sagemakerruntime`.

## Endpoints

All 5 endpoints remain registered under `/api/v1/ai` with existing JWT authentication (`authn`) and role/branch-scope enforcement:

1. `GET /api/v1/ai/sales-forecast`
2. `GET /api/v1/ai/ingredient-demand`
3. `GET /api/v1/ai/inventory-waste`
4. `GET /api/v1/ai/staffing-anomalies`
5. `GET /api/v1/ai/model-evaluation`

## Authentication, Authorization & Branch Isolation

- `BRANCH_MANAGER` scope is derived strictly from the JWT `branch_id` claim (`authn.BranchIDKey`); caller-supplied `branch_id` query parameters are ignored.
- `CEO` can query across branches or filter by `branch_id`.
- `CASHIER` and unauthorized roles receive `403 Forbidden`.
- All predictions remain marked `experimental` and never expose internal AWS errors to clients.
