from __future__ import annotations

import io
import logging
import os
from datetime import date
from functools import lru_cache
from pathlib import Path
from typing import Any

import boto3
import joblib
import numpy as np
import pandas as pd
from fastapi import FastAPI, HTTPException, Request
from pydantic import BaseModel, Field

logging.basicConfig(level=os.getenv("LOG_LEVEL", "INFO"))
logger = logging.getLogger("ras-ai-inference")

BUCKET = os.getenv("RAS_AI_S3_BUCKET", "pochinki-restaurant-109573999710-eu-west-3")
MODEL_PREFIX = os.getenv("RAS_AI_MODEL_PREFIX", "ras-ai/outputs/models/")
AWS_REGION = os.getenv("AWS_REGION", "eu-west-3")
SAGEMAKER_MODEL_DIR = Path(os.getenv("SM_MODEL_DIR", "/opt/ml/model"))
MODEL_FILES = {
    "sales_forecasting": "sales_forecasting.joblib",
    "ingredient_demand": "ingredient_demand.joblib",
    "inventory_waste": "inventory_waste.joblib",
    "staffing_anomaly": "staffing_anomaly.joblib",
}

app = FastAPI(
    title="RAS AI Inference API",
    version="0.1.0",
    description="Internal inference API. Current artifacts use a public sample dataset and are experimental.",
)


@lru_cache(maxsize=4)
def load_model(name: str) -> Any:
    if name not in MODEL_FILES:
        raise KeyError(name)
    local_path = SAGEMAKER_MODEL_DIR / MODEL_FILES[name]
    if local_path.is_file():
        logger.info("Loading model %s from local SageMaker dir %s", name, local_path)
        return joblib.load(local_path)
    logger.info("Loading model %s from s3://%s/%s%s", name, BUCKET, MODEL_PREFIX, MODEL_FILES[name])
    s3 = boto3.client("s3", region_name=AWS_REGION)
    obj = s3.get_object(Bucket=BUCKET, Key=MODEL_PREFIX + MODEL_FILES[name])
    return joblib.load(io.BytesIO(obj["Body"].read()))


class SalesPoint(BaseModel):
    date: date
    daily_revenue: float = Field(ge=0)


class SalesRequest(BaseModel):
    history: list[SalesPoint] = Field(min_length=30, max_length=730)
    horizon_days: int = Field(default=7, ge=1, le=30)


class IngredientPoint(BaseModel):
    date: date
    ingredient: str = Field(min_length=1, max_length=120)
    units_used: float = Field(default=0, ge=0)
    units_wasted: float = Field(default=0, ge=0)


class IngredientRequest(BaseModel):
    history: list[IngredientPoint] = Field(min_length=30, max_length=20000)
    horizon_days: int = Field(default=7, ge=1, le=30)


class StaffingRequest(BaseModel):
    employee_id: str = Field(min_length=1, max_length=120)
    date: date
    hours_worked: float = Field(ge=0, le=24)
    historical_hours: list[float] = Field(min_length=2, max_length=365)


def sales_features(history: pd.DataFrame, target_day: pd.Timestamp) -> pd.DataFrame:
    values = history.sort_values("date").drop_duplicates("date", keep="last")["daily_revenue"]
    if len(values) < 30:
        raise HTTPException(422, "Sales history requires 30 distinct daily records")
    day = pd.Timestamp(target_day)
    return pd.DataFrame([{
        "day_of_week": day.dayofweek,
        "month": day.month,
        "day_of_year": day.dayofyear,
        "lag_1": float(values.iloc[-1]),
        "lag_7": float(values.iloc[-7]),
        "lag_14": float(values.iloc[-14]),
        "rolling_7": float(values.iloc[-7:].mean()),
        "rolling_30": float(values.iloc[-30:].mean()),
    }])


def ingredient_features(history, target_day, ingredient, target, feature_names):
    rows = history[history["ingredient"] == ingredient].sort_values("date")
    values = rows.drop_duplicates("date", keep="last")[target].astype(float).tolist()
    if len(values) < 30:
        raise HTTPException(422, f"Ingredient '{ingredient}' requires 30 historical records")
    day = pd.Timestamp(target_day)
    values_by_name = {
        "day_of_week": day.dayofweek, "month": day.month, "day_of_year": day.dayofyear,
        "lag_1": values[-1], "lag_7": values[-7], "lag_14": values[-14],
        "rolling_7": float(np.mean(values[-7:])), "rolling_30": float(np.mean(values[-30:])),
    }
    for name in feature_names:
        if name.startswith("ingredient_"):
            values_by_name[name] = 1.0 if name == f"ingredient_{ingredient}" else 0.0
    return pd.DataFrame([{name: values_by_name.get(name, 0.0) for name in feature_names}])


@app.get("/health")
def health():
    return {"status": "ok", "service": "ras-ai-inference"}


@app.get("/ping")
def ping():
    """SageMaker health check endpoint."""
    return {"status": "ok"}


@app.post("/invocations")
async def invocations(request: Request):
    """SageMaker inference endpoint routing to the appropriate model handler."""
    try:
        body = await request.json()
    except Exception as exc:
        raise HTTPException(422, "Invalid JSON payload") from exc

    if not isinstance(body, dict):
        raise HTTPException(422, "Payload must be a JSON object")

    route = body.get("route")
    payload = body.get("payload", body)

    if route == "/v1/forecast/sales":
        return forecast_sales(SalesRequest.model_validate(payload))
    if route == "/v1/forecast/ingredients":
        return forecast_ingredients(IngredientRequest.model_validate(payload))
    if route == "/v1/anomalies/staffing":
        return staffing_anomaly(StaffingRequest.model_validate(payload))
    raise HTTPException(422, f"Unsupported SageMaker inference route: {route}")


@app.get("/v1/models/status")
def model_status():
    return {
        "dataset": "Public Sushi Data Analytics sample dataset",
        "status": "experimental",
        "models": list(MODEL_FILES),
        "warning": "These predictions are not live RAS operational data.",
    }


@app.post("/v1/forecast/sales")
def forecast_sales(request: SalesRequest):
    try:
        model = load_model("sales_forecasting")
        history = pd.DataFrame([p.model_dump() for p in request.history])
        history["date"] = pd.to_datetime(history["date"])
        output = []
        for _ in range(request.horizon_days):
            next_day = history["date"].max() + pd.Timedelta(days=1)
            prediction = max(0.0, float(model.predict(sales_features(history, next_day))[0]))
            output.append({"date": next_day.date().isoformat(), "predicted_revenue": round(prediction, 2)})
            history = pd.concat([history, pd.DataFrame([{"date": next_day, "daily_revenue": prediction}])], ignore_index=True)
        return {"status": "experimental", "source": "public_sample_dataset", "forecast": output}
    except HTTPException:
        raise
    except Exception as exc:
        logger.exception("Sales inference failed; full traceback follows")
        raise HTTPException(503, f"Sales model unavailable: {type(exc).__name__}") from exc


@app.post("/v1/forecast/ingredient-demand")
def forecast_ingredient_demand(request: IngredientRequest):
    """Demand-only inference; does not fabricate waste observations or load the waste model."""
    try:
        demand = load_model("ingredient_demand")
        history = pd.DataFrame([p.model_dump() for p in request.history])
        history["date"] = pd.to_datetime(history["date"])
        ingredients = sorted(history["ingredient"].dropna().unique().tolist())
        feature_names = list(getattr(demand, "feature_names_in_", []))
        if not feature_names:
            raise ValueError("Model feature_names_in_ metadata is missing")
        output = []
        for _ in range(request.horizon_days):
            next_day = history["date"].max() + pd.Timedelta(days=1)
            additions = []
            for ingredient in ingredients:
                features = ingredient_features(history, next_day, ingredient, "units_used", feature_names)
                used = max(0.0, float(demand.predict(features)[0]))
                output.append({
                    "date": next_day.date().isoformat(),
                    "ingredient": ingredient,
                    "predicted_units_used": round(used, 3),
                })
                additions.append({
                    "date": next_day, "ingredient": ingredient,
                    "units_used": used, "units_wasted": 0.0,
                })
            history = pd.concat([history, pd.DataFrame(additions)], ignore_index=True)
        return {"status": "experimental", "source": "public_sample_dataset", "forecast": output}
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(503, f"Ingredient demand model unavailable: {type(exc).__name__}") from exc


@app.post("/v1/forecast/ingredients")
def forecast_ingredients(request: IngredientRequest):
    try:
        demand = load_model("ingredient_demand")
        waste = load_model("inventory_waste")
        history = pd.DataFrame([p.model_dump() for p in request.history])
        history["date"] = pd.to_datetime(history["date"])
        ingredients = sorted(history["ingredient"].dropna().unique().tolist())
        demand_cols = list(getattr(demand, "feature_names_in_", []))
        waste_cols = list(getattr(waste, "feature_names_in_", []))
        if not demand_cols or not waste_cols:
            raise ValueError("Model feature_names_in_ metadata is missing")
        output = []
        for _ in range(request.horizon_days):
            next_day = history["date"].max() + pd.Timedelta(days=1)
            additions = []
            for ingredient in ingredients:
                dx = ingredient_features(history, next_day, ingredient, "units_used", demand_cols)
                wx = ingredient_features(history, next_day, ingredient, "units_wasted", waste_cols)
                used = max(0.0, float(demand.predict(dx)[0]))
                wasted = max(0.0, float(waste.predict(wx)[0]))
                output.append({
                    "date": next_day.date().isoformat(), "ingredient": ingredient,
                    "predicted_units_used": round(used, 3),
                    "predicted_units_wasted": round(wasted, 3),
                })
                additions.append({
                    "date": next_day, "ingredient": ingredient,
                    "units_used": used, "units_wasted": wasted,
                })
            history = pd.concat([history, pd.DataFrame(additions)], ignore_index=True)
        return {"status": "experimental", "source": "public_sample_dataset", "forecast": output}
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(503, f"Ingredient models unavailable: {type(exc).__name__}") from exc


@app.post("/v1/anomalies/staffing")
def staffing_anomaly(request: StaffingRequest):
    try:
        model = load_model("staffing_anomaly")
        historical = np.asarray(request.historical_hours, dtype=float)
        std = float(np.std(historical, ddof=1)) or 1.0
        deviation = (request.hours_worked - float(np.median(historical))) / std
        features = pd.DataFrame([{
            "hours_worked": request.hours_worked,
            "hours_deviation": deviation,
            "day_of_week": request.date.weekday(),
        }], columns=["hours_worked", "hours_deviation", "day_of_week"])
        label = int(model.predict(features)[0])
        score = float(model.decision_function(features)[0])
        return {
            "status": "experimental", "source": "public_sample_dataset",
            "employee_id": request.employee_id, "date": request.date.isoformat(),
            "is_anomaly": label == -1, "anomaly_score": round(score, 6),
            "interpretation": "Unusual recorded hours; this is not evidence of misconduct.",
        }
    except Exception as exc:
        raise HTTPException(503, f"Staffing model unavailable: {type(exc).__name__}") from exc
