# RAS AI Inference Service

Internal FastAPI service for the four SageMaker-trained model artifacts.

## Data and model limitations

The current models were trained on the **public Sushi Data Analytics sample dataset**, not RAS production records. Holdout metrics:

| Model | MAE | RMSE | R² |
|---|---:|---:|---:|
| Sales forecasting | 111.2705 | 130.8040 | -0.5384 |
| Ingredient demand | 3.1952 | 3.9589 | -0.0067 |
| Inventory waste | 0.3893 | 0.4875 | -0.0418 |

Negative R² means the supervised models did not outperform the mean-prediction baseline on the chronological holdout. Every response is marked experimental. Do not present outputs as live RAS operational recommendations. Staffing flags indicate unusual recorded hours, not misconduct. Waste results also inherit the training assumption that missing waste values were filled with zero.

## Endpoints

- GET /health
- GET /v1/models/status
- POST /v1/forecast/sales
- POST /v1/forecast/ingredients
- POST /v1/anomalies/staffing

Sales history requires at least 30 distinct daily observations. Each ingredient requires at least 30 historical observations. Staffing inference requires the employee's historical hours to reproduce the employee-relative deviation feature used during training.

## Configuration

- AWS_REGION (default eu-west-3)
- RAS_AI_S3_BUCKET (default pochinki-restaurant-109573999710-eu-west-3)
- RAS_AI_MODEL_PREFIX (default ras-ai/outputs/models/)

The service uses the boto3 credential chain. Grant read-only access to the four model objects; never bake credentials into the container.

## Local run

```bash
python -m venv .venv
pip install -r requirements.txt
uvicorn app.main:app --reload --port 8080
pytest -q
```

## Security boundary

This service is internal-only and does not authenticate end users. Do not expose it publicly or call it directly from Flutter. The trusted Go API/gateway must validate JWTs and enforce role/branch access before proxying. Deployment and public gateway routing remain pending.
