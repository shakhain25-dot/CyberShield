
import json
from pathlib import Path
from typing import Literal
import joblib
import numpy as np
import pandas as pd
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

from src.auth.database import init_db
from src.auth.routes import router as auth_router

ROOT = Path(__file__).resolve().parents[2]
TRANSACTION_DIR = ROOT / "models" / "transactions" / "final"
PHISHING_DIR = ROOT / "models" / "phishing"
PHISHING_CHECKPOINT = PHISHING_DIR / "phishing_cnn_best.pth"

torch = None
DEVICE = None
PhishingCNN = None

app = FastAPI(
    title="CyberShield AI API",
    description="Banking Transaction Fraud Detection and Phishing URL Detection",
    version="1.0.0"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"]
)

# Authentication routes (/auth/register, /auth/login, /auth/me, /auth/logout,
# /auth/forgot-password, /auth/reset-password). ML routes below are unchanged.
app.include_router(auth_router)

transaction_models = {}
transaction_thresholds = {}
transaction_features = []
phishing_model = None
phishing_word_index = {}
phishing_max_length = 128


# TRANSACTION MODEL LOADING
def load_transaction_models():
    global transaction_models, transaction_thresholds, transaction_features
    print("Loading transaction models...")

    with open(TRANSACTION_DIR / "selected_thresholds.json", "r", encoding="utf-8") as file:
        transaction_thresholds = json.load(file)

    with open(TRANSACTION_DIR / "feature_columns.json", "r", encoding="utf-8") as file:
        transaction_features = json.load(file)

    model_files = {
        "Decision Tree": "decision_tree_final.joblib",
        "Random Forest": "random_forest_final.joblib",
        "XGBoost": "xgboost_final.joblib"
    }

    if not transaction_features:
        raise ValueError("Transaction feature list is empty.")

    if set(transaction_thresholds) != set(model_files):
        raise ValueError("Model thresholds do not match model names.")

    for name, filename in model_files.items():
        model_path = TRANSACTION_DIR / filename
        model = joblib.load(model_path)

        if model.n_features_in_ != len(transaction_features):
            raise ValueError(f"{name}: feature count mismatch.")

        transaction_models[name] = model
        print(f"{name} loaded successfully.")

    print("All transaction models loaded.")


# PHISHING CNN LOADING
def load_phishing_model():
    global phishing_model, phishing_word_index
    global phishing_max_length, torch, DEVICE, PhishingCNN

    print("Loading phishing CNN...")

    try:
        import torch as torch_lib
        from src.phishing.cnn_model import PhishingCNN as CNN

        torch = torch_lib
        DEVICE = torch.device("cpu")
        PhishingCNN = CNN

        if not PHISHING_CHECKPOINT.exists():
            raise FileNotFoundError(
                f"Checkpoint not found: {PHISHING_CHECKPOINT}"
            )

        checkpoint = torch.load(
            PHISHING_CHECKPOINT,
            map_location=DEVICE
        )

        phishing_word_index = checkpoint["word_index"]
        phishing_max_length = checkpoint.get("max_length", 128)

        phishing_model = PhishingCNN(
            vocab_size=checkpoint["vocab_size"],
            embedding_dim=checkpoint.get("embedding_dim", 64)
        )

        phishing_model.load_state_dict(checkpoint["model_state_dict"])
        phishing_model.to(DEVICE)
        phishing_model.eval()

        print("Phishing CNN loaded successfully.")

    except Exception as error:
        phishing_model = None
        print("WARNING: Phishing CNN unavailable.")
        print("Reason:", error)


# STARTUP
@app.on_event("startup")
def startup_event():
    init_db()
    load_transaction_models()
    load_phishing_model()
    print("\nCyberShield AI API startup completed.")


# INPUT SCHEMAS
class TransactionInput(BaseModel):
    step: int = Field(ge=0)
    amount: float = Field(ge=0)
    oldbalanceOrg: float = Field(ge=0)
    newbalanceOrig: float = Field(ge=0)
    oldbalanceDest: float = Field(ge=0)
    newbalanceDest: float = Field(ge=0)
    type: Literal["CASH_IN", "CASH_OUT", "DEBIT", "PAYMENT", "TRANSFER"]


class PhishingInput(BaseModel):
    url: str = Field(min_length=1, max_length=4096)

    model_config = {
        "str_strip_whitespace": True
    }


# HOME
@app.get("/")
def home():
    return {
        "project": "CyberShield AI",
        "status": "running",
        "modules": [
            "Transaction Fraud Detection",
            "Phishing URL Detection"
        ]
    }


# HEALTH
@app.get("/health")
def health():
    return {
        "status": "running",
        "transaction_models_loaded": len(transaction_models),
        "phishing_model_loaded": phishing_model is not None
    }


# TRANSACTION PREDICTION
@app.post("/predict/transaction")
def predict_transaction(data: TransactionInput):
    if not transaction_models:
        raise HTTPException(
            status_code=503,
            detail="Transaction models are unavailable."
        )

    row = {
        "step": data.step,
        "amount": data.amount,
        "oldbalanceOrg": data.oldbalanceOrg,
        "newbalanceOrig": data.newbalanceOrig,
        "oldbalanceDest": data.oldbalanceDest,
        "newbalanceDest": data.newbalanceDest,
        "origin_balance_change": data.oldbalanceOrg - data.newbalanceOrig,
        "destination_balance_change": data.newbalanceDest - data.oldbalanceDest
    }

    for transaction_type in ["CASH_IN", "CASH_OUT", "DEBIT", "PAYMENT", "TRANSFER"]:
        row[f"type_{transaction_type}"] = int(data.type == transaction_type)

    X = pd.DataFrame([row], columns=transaction_features)
    results = {}

    for name, model in transaction_models.items():
        probability = float(model.predict_proba(X)[0, 1])
        threshold = float(transaction_thresholds[name])

        results[name] = {
            "fraud_probability": round(probability, 6),
            "threshold": threshold,
            "prediction": "FRAUD" if probability >= threshold else "NORMAL"
        }

    return {
        "module": "Transaction Fraud Detection",
        "results": results,
        "note": "Model predictions are risk indicators, not actual bank transaction decisions."
    }


# PHISHING URL ENCODING
def encode_url(url):
    sequence = [
        phishing_word_index.get(char, 1)
        for char in url
    ]

    sequence = sequence[:phishing_max_length]

    padded = np.zeros(phishing_max_length, dtype=np.int64)
    padded[:len(sequence)] = sequence

    return torch.tensor(
        [padded],
        dtype=torch.long,
        device=DEVICE
    )


# PHISHING PREDICTION
@app.post("/predict/phishing")
def predict_phishing(data: PhishingInput):
    if phishing_model is None:
        raise HTTPException(
            status_code=503,
            detail="Phishing CNN is currently unavailable."
        )

    url = data.url

    if not url:
        raise HTTPException(
            status_code=422,
            detail="URL cannot be empty."
        )

    X = encode_url(url)

    with torch.no_grad():
        logits = phishing_model(X)
        probability = float(torch.sigmoid(logits).item())

    threshold = 0.50
    prediction = "PHISHING" if probability >= threshold else "LEGITIMATE"
    return {
        "module": "Banking Phishing Detection",
        "url": url,
        "phishing_probability": round(probability, 6),
        "threshold": threshold,
        "prediction": prediction,
        "note": "This is a model-based URL risk indicator, not a guarantee of website safety."
    }