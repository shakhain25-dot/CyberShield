"""Regression tests for the existing non-auth API endpoints."""

from __future__ import annotations


def test_root_endpoint(client):
    response = client.get("/")
    assert response.status_code == 200
    body = response.json()
    assert body["project"] == "CyberShield AI"
    assert body["status"] == "running"
    assert "Transaction Fraud Detection" in body["modules"]
    assert "Phishing URL Detection" in body["modules"]


def test_health_endpoint(client):
    response = client.get("/health")
    assert response.status_code == 200
    body = response.json()
    assert body["status"] == "running"
    assert body["transaction_models_loaded"] == 3
    assert body["phishing_model_loaded"] is True


def test_transaction_prediction_endpoint_regression(client):
    payload = {
        "step": 100,
        "amount": 5000.0,
        "oldbalanceOrg": 10000.0,
        "newbalanceOrig": 5000.0,
        "oldbalanceDest": 2000.0,
        "newbalanceDest": 7000.0,
        "type": "TRANSFER",
    }
    response = client.post("/predict/transaction", json=payload)
    assert response.status_code == 200, response.text
    body = response.json()
    assert body["module"] == "Transaction Fraud Detection"
    assert set(body["results"]) == {"Decision Tree", "Random Forest", "XGBoost"}
    for result in body["results"].values():
        assert 0.0 <= result["fraud_probability"] <= 1.0
        assert result["prediction"] in {"FRAUD", "NORMAL"}
        assert 0.0 <= result["threshold"] <= 1.0

    # Validation of the existing schema is unchanged.
    invalid = client.post("/predict/transaction", json={**payload, "type": "BOGUS"})
    assert invalid.status_code == 422


def test_phishing_prediction_endpoint_regression(client):
    response = client.post(
        "/predict/phishing", json={"url": "https://secure-login.example.com/verify"}
    )
    assert response.status_code == 200, response.text
    body = response.json()
    assert body["module"] == "Banking Phishing Detection"
    assert body["threshold"] == 0.5
    assert 0.0 <= body["phishing_probability"] <= 1.0
    assert body["prediction"] in {"PHISHING", "LEGITIMATE"}

    empty = client.post("/predict/phishing", json={"url": ""})
    assert empty.status_code == 422
