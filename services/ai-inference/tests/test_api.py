from datetime import date, timedelta

import numpy as np
from fastapi.testclient import TestClient

from app import main


class SalesModel:
    def predict(self, frame):
        assert list(frame.columns) == [
            "day_of_week", "month", "day_of_year", "lag_1", "lag_7",
            "lag_14", "rolling_7", "rolling_30",
        ]
        return np.array([100.0])


class IngredientModel:
    feature_names_in_ = np.array([
        "day_of_week", "month", "day_of_year", "lag_1", "lag_7", "lag_14",
        "rolling_7", "rolling_30", "ingredient_Rice", "ingredient_Salmon",
    ])

    def predict(self, frame):
        assert list(frame.columns) == list(self.feature_names_in_)
        return np.array([2.5])


class StaffingModel:
    def predict(self, frame):
        return np.array([1])

    def decision_function(self, frame):
        return np.array([0.12])


client = TestClient(main.app)


def test_health():
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "ok"


def test_sales_forecast_contract(monkeypatch):
    monkeypatch.setattr(main, "load_model", lambda _: SalesModel())
    history = [
        {"date": (date(2025, 1, 1) + timedelta(days=i)).isoformat(), "daily_revenue": 80 + i}
        for i in range(35)
    ]
    response = client.post("/v1/forecast/sales", json={"history": history, "horizon_days": 2})
    assert response.status_code == 200
    assert len(response.json()["forecast"]) == 2
    assert response.json()["status"] == "experimental"


def test_ingredient_forecast_contract(monkeypatch):
    monkeypatch.setattr(main, "load_model", lambda _: IngredientModel())
    history = []
    for ingredient in ["Rice", "Salmon"]:
        for i in range(35):
            history.append({
                "date": (date(2025, 1, 1) + timedelta(days=i)).isoformat(),
                "ingredient": ingredient, "units_used": 3, "units_wasted": 1,
            })
    response = client.post("/v1/forecast/ingredients", json={"history": history, "horizon_days": 1})
    assert response.status_code == 200
    assert len(response.json()["forecast"]) == 2


def test_staffing_anomaly_contract(monkeypatch):
    monkeypatch.setattr(main, "load_model", lambda _: StaffingModel())
    response = client.post("/v1/anomalies/staffing", json={
        "employee_id": "sample-employee", "date": "2025-12-31",
        "hours_worked": 8, "historical_hours": [7, 8, 8, 9],
    })
    assert response.status_code == 200
    assert response.json()["is_anomaly"] is False
    assert "not evidence of misconduct" in response.json()["interpretation"]


def test_ingredient_demand_does_not_require_waste_model(monkeypatch):
    monkeypatch.setattr(main, "load_model", lambda name: IngredientModel())
    history = []
    for ingredient in ["Rice", "Salmon"]:
        for i in range(35):
            history.append({
                "date": (date(2025, 1, 1) + timedelta(days=i)).isoformat(),
                "ingredient": ingredient,
                "units_used": 3,
            })
    response = client.post(
        "/v1/forecast/ingredient-demand",
        json={"history": history, "horizon_days": 2},
    )
    assert response.status_code == 200
    assert response.json()["status"] == "experimental"
    assert len(response.json()["forecast"]) == 4
    assert all("predicted_units_used" in item for item in response.json()["forecast"])
    assert all("predicted_units_wasted" not in item for item in response.json()["forecast"])


def test_sagemaker_ping():
    response = client.get("/ping")
    assert response.status_code == 200
    assert response.json()["status"] == "ok"


def test_sagemaker_invocations_sales(monkeypatch):
    monkeypatch.setattr(main, "load_model", lambda _: SalesModel())
    history = [
        {"date": (date(2025, 1, 1) + timedelta(days=i)).isoformat(), "daily_revenue": 80 + i}
        for i in range(35)
    ]
    response = client.post("/invocations", json={
        "route": "/v1/forecast/sales",
        "payload": {"history": history, "horizon_days": 2},
    })
    assert response.status_code == 200
    assert len(response.json()["forecast"]) == 2


def test_sagemaker_invocations_ingredients(monkeypatch):
    monkeypatch.setattr(main, "load_model", lambda _: IngredientModel())
    history = []
    for ingredient in ["Rice", "Salmon"]:
        for i in range(35):
            history.append({
                "date": (date(2025, 1, 1) + timedelta(days=i)).isoformat(),
                "ingredient": ingredient, "units_used": 3, "units_wasted": 1,
            })
    response = client.post("/invocations", json={
        "route": "/v1/forecast/ingredients",
        "payload": {"history": history, "horizon_days": 1},
    })
    assert response.status_code == 200
    assert len(response.json()["forecast"]) == 2


def test_sagemaker_invocations_staffing(monkeypatch):
    monkeypatch.setattr(main, "load_model", lambda _: StaffingModel())
    response = client.post("/invocations", json={
        "route": "/v1/anomalies/staffing",
        "payload": {
            "employee_id": "sample-employee", "date": "2025-12-31",
            "hours_worked": 8, "historical_hours": [7, 8, 8, 9],
        },
    })
    assert response.status_code == 200
    assert response.json()["is_anomaly"] is False


def test_sagemaker_invocations_invalid_route():
    response = client.post("/invocations", json={"route": "/v1/unknown", "payload": {}})
    assert response.status_code == 422
