import json
import joblib
import numpy as np
import pandas as pd
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
MODEL_DIR = ROOT / "models" / "transactions" / "final"
# Load artifacts
thresholds = json.load(
    open(MODEL_DIR / "selected_thresholds.json")
)
features = json.load(
    open(MODEL_DIR / "feature_columns.json")
)
models = {
    "Decision Tree": joblib.load(
        MODEL_DIR / "decision_tree_final.joblib"
    ),
    "Random Forest": joblib.load(
        MODEL_DIR / "random_forest_final.joblib"
    ),
    "XGBoost": joblib.load(
        MODEL_DIR / "xgboost_final.joblib"
    ),
}
# One synthetic transaction for pipeline verification.
sample = {
    "step": 10,
    "amount": 5000.0,
    "oldbalanceOrg": 10000.0,
    "newbalanceOrig": 5000.0,
    "oldbalanceDest": 2000.0,
    "newbalanceDest": 7000.0,
    "origin_balance_change": 5000.0,
    "destination_balance_change": 5000.0,
    "type_CASH_IN": 0,
    "type_CASH_OUT": 0,
    "type_DEBIT": 0,
    "type_PAYMENT": 0,
    "type_TRANSFER": 1,
}
X = pd.DataFrame([sample])[features]
print("Input feature count:", X.shape[1])
print("\nMODEL PREDICTIONS")
print("-" * 50)
for name, model in models.items():
    probability = float(
        model.predict_proba(X)[0, 1]
    )
    threshold = thresholds[name]
    prediction = (
        "FRAUD RISK"
        if probability >= threshold
        else "NORMAL"
    )
    print(f"\n{name}")
    print("Probability:", round(probability, 6))
    print("Threshold:", threshold)
    print("Prediction:", prediction)
    assert np.isfinite(probability)
    assert 0 <= probability <= 1
print("\nAll model prediction tests passed.")