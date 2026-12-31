import gc
import json
from pathlib import Path
import joblib
import numpy as np
import pandas as pd
from sklearn.base import clone
from sklearn.model_selection import train_test_split
from sklearn.metrics import (
    precision_score,
    recall_score,
    f1_score,
    average_precision_score,
    roc_auc_score,
    confusion_matrix,
)
from preprocessing import preprocess_data
from xgboost_model import create_xgboost_model
# ==================================================
# PATHS AND SETTINGS
# ==================================================
ROOT = Path(__file__).resolve().parents[2]
DATA_PATH = (
    ROOT
    / "datasets"
    / "transactions"
    / "processed"
    / "transaction_sample.csv"
)
MODEL_DIR = ROOT / "models" / "transactions"
# Separate directory: original models remain untouched.
FINAL_DIR = MODEL_DIR / "final"
OUTPUT_CSV = FINAL_DIR / "final_transaction_model_results.csv"
THRESHOLD_JSON = FINAL_DIR / "selected_thresholds.json"
FEATURE_JSON = FINAL_DIR / "feature_columns.json"
METADATA_JSON = FINAL_DIR / "model_metadata.json"
CONFUSION_CSV = FINAL_DIR / "confusion_matrices.csv"
RANDOM_STATE = 42
THRESHOLDS = np.arange(0.01, 1.00, 0.01)
# ==================================================
# LOAD AND SPLIT DATA
# ==================================================
def load_and_split_data():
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
    print("\nPreprocessing data...")
    X, y = preprocess_data(df)
    feature_columns = list(X.columns)
    print("Features:", feature_columns)
    print("Feature shape:", X.shape)
    del df
    gc.collect()
    # Original 80/20 split is preserved.
    X_train_full, X_test, y_train_full, y_test = (
        train_test_split(
            X,
            y,
            test_size=0.20,
            random_state=RANDOM_STATE,
            stratify=y,
            shuffle=True,
        )
    )
    del X, y
    gc.collect()
    # 90/10 split of the original training portion.
    # Overall split: 72% training, 8% validation, 20% testing.
    X_train, X_val, y_train, y_val = train_test_split(
        X_train_full,
        y_train_full,
        test_size=0.10,
        random_state=RANDOM_STATE,
        stratify=y_train_full,
        shuffle=True,
    )
    del X_train_full, y_train_full
    gc.collect()
    print("\nDATA SPLIT")
    print("-" * 40)
    print("Training:", len(X_train))
    print("Validation:", len(X_val))
    print("Testing:", len(X_test))
    print("\nFraud cases:")
    print("Training:", int((y_train == 1).sum()))
    print("Validation:", int((y_val == 1).sum()))
    print("Testing:", int((y_test == 1).sum()))
    return (
        X_train,
        X_val,
        X_test,
        y_train,
        y_val,
        y_test,
        feature_columns,
    )
# ==================================================
# SELECT THRESHOLD USING VALIDATION ONLY
# ==================================================
def select_threshold(y_true, probabilities):
    best_threshold = 0.50
    best_f1 = -1
    for threshold in THRESHOLDS:
        predictions = (
            probabilities >= threshold
        ).astype(int)
        score = f1_score(
            y_true,
            predictions,
            zero_division=0,
        )
        if score > best_f1:
            best_f1 = score
            best_threshold = float(threshold)
    return best_threshold
# ==================================================
# CALCULATE METRICS
# ==================================================
def calculate_metrics(y_true, probabilities, threshold):
    predictions = (
        probabilities >= threshold
    ).astype(int)
    precision = precision_score(
        y_true,
        predictions,
        zero_division=0,
    )
    recall = recall_score(
        y_true,
        predictions,
        zero_division=0,
    )
    f1 = f1_score(
        y_true,
        predictions,
        zero_division=0,
    )
    tn, fp, fn, tp = confusion_matrix(
        y_true,
        predictions,
        labels=[0, 1],
    ).ravel()
    return {
        "Threshold": float(threshold),
        "Precision": float(precision),
        "Recall": float(recall),
        "F1": float(f1),
        "PR-AUC": float(
            average_precision_score(
                y_true,
                probabilities,
            )
        ),
        "ROC-AUC": float(
            roc_auc_score(
                y_true,
                probabilities,
            )
        ),
        "TN": int(tn),
        "FP": int(fp),
        "FN": int(fn),
        "TP": int(tp),
    }
# ==================================================
# LOAD MODEL CONFIGURATIONS
# ==================================================
def load_model_templates():
    print("\nLoading existing model configurations...")
    dt_template = joblib.load(
        MODEL_DIR / "decision_tree_model.joblib"
    )
    rf_template = joblib.load(
        MODEL_DIR / "random_forest_model.joblib"
    )
    print("Decision Tree configuration loaded.")
    print("Random Forest configuration loaded.")
    return dt_template, rf_template
# ==================================================
# SAVE TRAINED MODEL
# ==================================================
def save_model(model, filename):
    FINAL_DIR.mkdir(
        parents=True,
        exist_ok=True,
    )
    model_path = FINAL_DIR / filename
    joblib.dump(
        model,
        model_path,
        compress=3,
    )
    print("\nModel saved:", model_path)
    return str(model_path.name)
# ==================================================
# TRAIN, VALIDATE, TEST AND SAVE
# ==================================================
def run_experiment(
    name,
    model,
    filename,
    X_train,
    X_val,
    X_test,
    y_train,
    y_val,
    y_test,
):
    print("\n" + "=" * 60)
    print(name.upper())
    print("=" * 60)
    # ----------------------------------------------
    # TRAIN
    # ----------------------------------------------
    print("\nTraining model...")
    model.fit(
        X_train,
        y_train,
    )
    print("Training completed.")
    # ----------------------------------------------
    # VALIDATION
    # ----------------------------------------------
    print("\nSelecting threshold on validation data...")
    val_probabilities = model.predict_proba(
        X_val
    )[:, 1]
    threshold = select_threshold(
        y_val,
        val_probabilities,
    )
    val_metrics = calculate_metrics(
        y_val,
        val_probabilities,
        threshold,
    )
    print("Selected threshold:", round(threshold, 2))
    print(
        "Validation precision:",
        round(val_metrics["Precision"], 4),
    )
    print(
        "Validation recall:",
        round(val_metrics["Recall"], 4),
    )
    print(
        "Validation F1:",
        round(val_metrics["F1"], 4),
    )
    # ----------------------------------------------
    # UNTOUCHED TEST
    # ----------------------------------------------
    print("\nEvaluating untouched test data...")
    test_probabilities = model.predict_proba(
        X_test
    )[:, 1]
    test_metrics = calculate_metrics(
        y_test,
        test_probabilities,
        threshold,
    )
    print("\nFINAL TEST RESULTS")
    print("-" * 40)
    for key, value in test_metrics.items():
        if isinstance(value, float):
            print(f"{key}: {value:.4f}")
        else:
            print(f"{key}: {value}")
    # ----------------------------------------------
    # SAVE TRAINED MODEL
    # ----------------------------------------------
    model_filename = save_model(
        model,
        filename,
    )
    # ----------------------------------------------
    # RETURN RESULTS
    # ----------------------------------------------
    result = {
        "Model": name,
        "Model File": model_filename,
        "Selected Threshold": threshold,
        "Validation Precision": val_metrics["Precision"],
        "Validation Recall": val_metrics["Recall"],
        "Validation F1": val_metrics["F1"],
        "Test Precision": test_metrics["Precision"],
        "Test Recall": test_metrics["Recall"],
        "Test F1": test_metrics["F1"],
        "Test PR-AUC": test_metrics["PR-AUC"],
        "Test ROC-AUC": test_metrics["ROC-AUC"],
        "True Negatives": test_metrics["TN"],
        "False Positives": test_metrics["FP"],
        "False Negatives": test_metrics["FN"],
        "True Positives": test_metrics["TP"],
    }
    confusion_result = {
        "Model": name,
        "TN": test_metrics["TN"],
        "FP": test_metrics["FP"],
        "FN": test_metrics["FN"],
        "TP": test_metrics["TP"],
    }
    return result, confusion_result, model_filename
# ==================================================
# MAIN
# ==================================================
def main():
    FINAL_DIR.mkdir(
        parents=True,
        exist_ok=True,
    )
    (
        X_train,
        X_val,
        X_test,
        y_train,
        y_val,
        y_test,
        feature_columns,
    ) = load_and_split_data()
    dt_template, rf_template = load_model_templates()
    # ----------------------------------------------
    # MODEL CONFIGURATIONS
    # ----------------------------------------------
    experiments = [
        (
            "Decision Tree",
            clone(dt_template),
            "decision_tree_final.joblib",
        ),
        (
            "Random Forest",
            clone(rf_template),
            "random_forest_final.joblib",
        ),
    ]
    negative = int((y_train == 0).sum())
    positive = int((y_train == 1).sum())
    if positive == 0:
        raise ValueError(
            "No fraud cases in training data."
        )
    scale_pos_weight = negative / positive
    print(
        "\nXGBoost scale_pos_weight:",
        scale_pos_weight,
    )
    xgb_model = create_xgboost_model(
        scale_pos_weight
    )
    experiments.append(
        (
            "XGBoost",
            xgb_model,
            "xgboost_final.joblib",
        )
    )
    # ----------------------------------------------
    # RUN EXPERIMENTS
    # ----------------------------------------------
    results = []
    confusion_results = []
    selected_thresholds = {}
    saved_models = {}
    for name, model, filename in experiments:
        result, confusion_result, model_filename = (
            run_experiment(
                name,
                model,
                filename,
                X_train,
                X_val,
                X_test,
                y_train,
                y_val,
                y_test,
            )
        )
        results.append(result)
        confusion_results.append(confusion_result)
        selected_thresholds[name] = result[
            "Selected Threshold"
        ]
        saved_models[name] = model_filename
        del model
        gc.collect()
    # ----------------------------------------------
    # SAVE RESULTS
    # ----------------------------------------------
    results_df = pd.DataFrame(results)
    results_df.to_csv(
        OUTPUT_CSV,
        index=False,
    )
    confusion_df = pd.DataFrame(
        confusion_results
    )
    confusion_df.to_csv(
        CONFUSION_CSV,
        index=False,
    )
    # ----------------------------------------------
    # SAVE THRESHOLDS
    # ----------------------------------------------
    with open(
        THRESHOLD_JSON,
        "w",
        encoding="utf-8",
    ) as file:
        json.dump(
            selected_thresholds,
            file,
            indent=4,
        )
    # ----------------------------------------------
    # SAVE FEATURE ORDER
    # ----------------------------------------------
    with open(
        FEATURE_JSON,
        "w",
        encoding="utf-8",
    ) as file:
        json.dump(
            feature_columns,
            file,
            indent=4,
        )
    # ----------------------------------------------
    # SAVE METADATA
    # ----------------------------------------------
    metadata = {
        "project": "CyberShield AI",
        "module": "Transaction Fraud Detection",
        "dataset": "transaction_sample.csv",
        "random_state": RANDOM_STATE,
        "split": {
            "training": 0.72,
            "validation": 0.08,
            "testing": 0.20,
        },
        "training_samples": int(len(X_train)),
        "validation_samples": int(len(X_val)),
        "testing_samples": int(len(X_test)),
        "training_fraud_cases": int(
            (y_train == 1).sum()
        ),
        "validation_fraud_cases": int(
            (y_val == 1).sum()
        ),
        "testing_fraud_cases": int(
            (y_test == 1).sum()
        ),
        "positive_class": 1,
        "positive_class_meaning": "Fraud",
        "threshold_selection": (
            "Highest F1-score on validation set"
        ),
        "threshold_grid": {
            "start": 0.01,
            "end": 0.99,
            "step": 0.01,
        },
        "xgboost_scale_pos_weight": float(
            scale_pos_weight
        ),
        "feature_columns": feature_columns,
        "models": saved_models,
        "thresholds": selected_thresholds,
        "important_note": (
            "Models are trained on the training subset. "
            "Validation data is used for threshold selection. "
            "Test data is used only for final evaluation. "
            "This is an academic prototype, not a "
            "production-ready banking fraud system."
        ),
    }
    with open(
        METADATA_JSON,
        "w",
        encoding="utf-8",
    ) as file:
        json.dump(
            metadata,
            file,
            indent=4,
        )
    # ----------------------------------------------
    # FINAL COMPARISON
    # ----------------------------------------------
    print("\n" + "=" * 60)
    print("FINAL MODEL COMPARISON")
    print("=" * 60)
    print(
        results_df[
            [
                "Model",
                "Selected Threshold",
                "Test Precision",
                "Test Recall",
                "Test F1",
                "Test PR-AUC",
                "Test ROC-AUC",
            ]
        ].to_string(index=False)
    )
    # ----------------------------------------------
    # OUTPUT LOCATIONS
    # ----------------------------------------------
    print("\n" + "=" * 60)
    print("ALL FINAL ARTIFACTS SAVED")
    print("=" * 60)
    print("\nFinal directory:", FINAL_DIR)
    print("\nSaved files:")
    for path in sorted(FINAL_DIR.iterdir()):
        if path.is_file():
            print("-", path.name)
    print("\nFinal evaluation completed successfully.")
if __name__ == "__main__":
    main()