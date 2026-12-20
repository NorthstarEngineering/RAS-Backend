# RAS AI Inference Service

FastAPI inference container compatible with **Amazon SageMaker AI** (`/ping` and `/invocations`) and local HTTP development.

## SageMaker Inference Contract

- `GET /ping` — SageMaker health check (`200 OK`, `{"status": "ok"}`).
- `POST /invocations` — Accepts `{"route": "<route>", "payload": {...}}` where `<route>` is one of:
  - `/v1/forecast/sales`
  - `/v1/forecast/ingredients`
  - `/v1/anomalies/staffing`
- Model artifacts are loaded from `SM_MODEL_DIR` (`/opt/ml/model`) if present, falling back to `s3://$RAS_AI_S3_BUCKET/$RAS_AI_MODEL_PREFIX`.

## Environment Variables

- `AWS_REGION` (default: `eu-west-3`)
- `RAS_AI_S3_BUCKET` (default: `pochinki-restaurant-109573999710-eu-west-3`)
- `RAS_AI_MODEL_PREFIX` (default: `ras-ai/outputs/models/`)
- `SM_MODEL_DIR` (default: `/opt/ml/model`)

## Local Build & Test

```bash
docker build -t ras-ai-inference:test services/ai-inference
docker run --rm -v "${PWD}/services/ai-inference/tests:/app/tests" ras-ai-inference:test pytest tests/test_api.py -v
```
