import json
from pathlib import Path
import joblib
import pandas as pd
import numpy as np
from xgboost import XGBClassifier
from sklearn.model_selection import train_test_split
from sklearn.metrics import (
    precision_score,
    recall_score,
    f1_score,
    confusion_matrix,
    average_precision_score,
    roc_auc_score,
)
from preprocessing import preprocess_data
# --------------------------------------------------
# PATHS
# --------------------------------------------------
ROOT = Path(__file__).resolve().parents[2]
DATA_PATH = (
    ROOT / "datasets" / "transactions" /
    "processed" / "transaction_sample.csv"
)
MODEL_DIR = ROOT / "models" / "transactions"
THRESHOLDS = [
    0.05, 0.10, 0.15, 0.20, 0.25,
    0.30, 0.35, 0.40, 0.45, 0.50,
    0.60, 0.70, 0.80, 0.90
]
# --------------------------------------------------
# LOAD TEST DATA
# --------------------------------------------------
print("Loading sampled transaction dataset...")
df = pd.read_csv(
    DATA_PATH,
    dtype={
        "step": "int16",
        "type": "category",
        "amount": "float32",
        "oldbalanceOrg": "float32",
        "newbalanceOrig": "float32",
        "oldbalanceDest": "float32",
        "newbalanceDest": "float32",
        "isFraud": "uint8",
    }
)
X, y = preprocess_data(df)
X_train, X_test, y_train, y_test = train_test_split(
    X,
    y,
    test_size=0.20,
    random_state=42,
    stratify=y,
    shuffle=True,
)
del df, X, y
print("\nTest records:", len(X_test))
print("Actual fraud cases:", int((y_test == 1).sum()))
# --------------------------------------------------
# LOAD SAVED MODELS
# --------------------------------------------------
print("\nLoading saved models...")
decision_tree = joblib.load(
    MODEL_DIR / "decision_tree_model.joblib"
)
random_forest = joblib.load(
    MODEL_DIR / "random_forest_model.joblib"
)
xgboost_model = XGBClassifier()
xgboost_model.load_model(
    str(MODEL_DIR / "xgboost_fraud_model.json")
)
# Verify feature order against saved model metadata
with open(
    MODEL_DIR / "decision_tree_feature_columns.json",
    "r",
    encoding="utf-8"
) as f:
    dt_features = json.load(f)
with open(
    MODEL_DIR / "random_forest_feature_columns.json",
    "r",
    encoding="utf-8"
) as f:
    rf_features = json.load(f)
current_features = X_test.columns.tolist()
if current_features != dt_features:
    raise ValueError("Decision Tree feature order mismatch!")
if current_features != rf_features:
    raise ValueError("Random Forest feature order mismatch!")
if decision_tree.n_features_in_ != len(current_features):
    raise ValueError("Decision Tree feature count mismatch!")
if random_forest.n_features_in_ != len(current_features):
    raise ValueError("Random Forest feature count mismatch!")
if xgboost_model.n_features_in_ != len(current_features):
    raise ValueError("XGBoost feature count mismatch!")
print("All models loaded successfully.")
print("All models use the same 13 features.")
# --------------------------------------------------
# GET PROBABILITIES
# --------------------------------------------------
print("\nGenerating fraud probabilities...")
probabilities = {
    "XGBoost": xgboost_model.predict_proba(X_test)[:, 1],
    "Decision Tree": decision_tree.predict_proba(X_test)[:, 1],
    "Random Forest": random_forest.predict_proba(X_test)[:, 1],
}
# --------------------------------------------------
# THRESHOLD EVALUATION
# --------------------------------------------------
all_results = []
for model_name, y_prob in probabilities.items():
    print("\n" + "=" * 65)
    print(model_name.upper())
    print("=" * 65)
    print(
        f"{'Threshold':<12}"
        f"{'Precision':<12}"
        f"{'Recall':<12}"
        f"{'F1':<12}"
        f"{'FP':<10}"
        f"{'FN':<10}"
    )
    for threshold in THRESHOLDS:
        y_pred = (y_prob >= threshold).astype(int)
        precision = precision_score(
            y_test, y_pred, zero_division=0
        )
        recall = recall_score(
            y_test, y_pred, zero_division=0
        )
        f1 = f1_score(
            y_test, y_pred, zero_division=0
        )
        tn, fp, fn, tp = confusion_matrix(
            y_test, y_pred, labels=[0, 1]
        ).ravel()
        print(
            f"{threshold:<12.2f}"
            f"{precision:<12.4f}"
            f"{recall:<12.4f}"
            f"{f1:<12.4f}"
            f"{fp:<10}"
            f"{fn:<10}"
        )
        all_results.append({
            "Model": model_name,
            "Threshold": threshold,
            "Precision": precision,
            "Recall": recall,
            "F1": f1,
            "False Positives": fp,
            "False Negatives": fn,
            "PR-AUC": average_precision_score(
                y_test, y_prob
            ),
            "ROC-AUC": roc_auc_score(
                y_test, y_prob
            ),
        })
# --------------------------------------------------
# SAVE RESULTS
# --------------------------------------------------
results_df = pd.DataFrame(all_results)
output_path = ROOT / "transaction_threshold_results.csv"
results_df.to_csv(output_path, index=False)
print("\n" + "=" * 65)
print("THRESHOLD EVALUATION COMPLETED")
print("=" * 65)
print("\nBest F1 threshold on this test set (exploratory only):")
for model_name in probabilities:
    model_results = results_df[
        results_df["Model"] == model_name
    ]
    best = model_results.loc[
        model_results["F1"].idxmax()
    ]
    print(
        f"\n{model_name}: "
        f"Threshold={best['Threshold']:.2f}, "
        f"Precision={best['Precision']:.4f}, "
        f"Recall={best['Recall']:.4f}, "
        f"F1={best['F1']:.4f}"
    )
print("\nFull results saved to:")
print(output_path)