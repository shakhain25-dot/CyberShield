"""
CyberShield AI - Banking Transaction Fraud Detection
Ensemble Model: Random Forest Classifier
Uses the same sampled dataset, preprocessing, features,
and train/test split as the existing XGBoost and Decision Tree models.
Positive class (1): Fraud
Negative class (0): Non-fraud
"""
import gc
import json
from pathlib import Path
import joblib
import numpy as np
import pandas as pd
from sklearn.ensemble import RandomForestClassifier
from sklearn.model_selection import train_test_split
from sklearn.metrics import (
    accuracy_score,
    average_precision_score,
    classification_report,
    confusion_matrix,
    f1_score,
    precision_score,
    recall_score,
    roc_auc_score,
)
from preprocessing import preprocess_data
# --------------------------------------------------
# 1. PROJECT PATHS
# --------------------------------------------------
PROJECT_ROOT = Path(__file__).resolve().parents[2]
DATASET_PATH = (
    PROJECT_ROOT
    / "datasets"
    / "transactions"
    / "processed"
    / "transaction_sample.csv"
)
MODEL_DIR = PROJECT_ROOT / "models" / "transactions"
MODEL_PATH = MODEL_DIR / "random_forest_model.joblib"
FEATURE_COLUMNS_PATH = (
    MODEL_DIR / "random_forest_feature_columns.json"
)
# --------------------------------------------------
# 2. LOAD AND PREPROCESS DATA
# --------------------------------------------------
def prepare_training_data():
    print("Loading sampled transaction dataset...")
    if not DATASET_PATH.exists():
        raise FileNotFoundError(
            f"Dataset not found: {DATASET_PATH}"
        )
    df = pd.read_csv(
        DATASET_PATH,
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
    print("Dataset shape:", df.shape)
    print("\nApplying existing preprocessing...")
    X, y = preprocess_data(df)
    feature_columns = X.columns.tolist()
    print("\nFeatures used:", feature_columns)
    print("Total features:", len(feature_columns))
    del df
    gc.collect()
    print("\nSplitting dataset...")
    # Same split as XGBoost and Decision Tree
    X_train, X_test, y_train, y_test = train_test_split(
        X,
        y,
        test_size=0.20,
        random_state=42,
        stratify=y,
        shuffle=True,
    )
    del X, y
    gc.collect()
    print("\nTraining records:", len(X_train))
    print("Testing records:", len(X_test))
    print("\nTraining class distribution:")
    print(y_train.value_counts())
    print("\nTesting class distribution:")
    print(y_test.value_counts())
    return (
        X_train,
        X_test,
        y_train,
        y_test,
        feature_columns,
    )
# --------------------------------------------------
# 3. TRAIN RANDOM FOREST
# --------------------------------------------------
def train_random_forest(X_train, y_train):
    print("\nTraining Random Forest Classifier...")
    model = RandomForestClassifier(
        n_estimators=100,
        class_weight="balanced",
        max_depth=8,
        min_samples_split=20,
        min_samples_leaf=10,
        random_state=42,
        n_jobs=-1,
    )
    model.fit(X_train, y_train)
    print("\nRandom Forest training completed.")
    print("Number of trees:", model.n_estimators)
    print("Number of features:", model.n_features_in_)
    print("Maximum depth:", model.max_depth)
    print("Actual maximum tree depth:", max(
        tree.get_depth() for tree in model.estimators_
    ))
    return model
# --------------------------------------------------
# 4. EVALUATE MODEL
# --------------------------------------------------
def evaluate_model(model, X_test, y_test):
    print("\nGenerating predictions...")
    y_pred = model.predict(X_test)
    y_prob = model.predict_proba(X_test)[:, 1]
    accuracy = accuracy_score(y_test, y_pred)
    precision = precision_score(
        y_test, y_pred, zero_division=0
    )
    recall = recall_score(
        y_test, y_pred, zero_division=0
    )
    f1 = f1_score(
        y_test, y_pred, zero_division=0
    )
    pr_auc = average_precision_score(
        y_test, y_prob
    )
    roc_auc = roc_auc_score(
        y_test, y_prob
    )
    cm = confusion_matrix(
        y_test, y_pred, labels=[0, 1]
    )
    tn, fp, fn, tp = cm.ravel()
    print("\n========== RANDOM FOREST RESULTS ==========")
    print(f"Accuracy:  {accuracy:.4f}")
    print(f"Precision: {precision:.4f}")
    print(f"Recall:    {recall:.4f}")
    print(f"F1-Score:  {f1:.4f}")
    print(f"PR-AUC:    {pr_auc:.4f}")
    print(f"ROC-AUC:   {roc_auc:.4f}")
    print("\nConfusion Matrix:")
    print("Rows = Actual, Columns = Predicted")
    print("Labels: 0 = Non-fraud, 1 = Fraud")
    print(cm)
    print("\nPrediction details:")
    print("True Negatives:", tn)
    print("False Positives:", fp)
    print("False Negatives:", fn)
    print("True Positives:", tp)
    print("\nClassification Report:")
    print(
        classification_report(
            y_test,
            y_pred,
            labels=[0, 1],
            target_names=["Non-fraud", "Fraud"],
            digits=4,
            zero_division=0,
        )
    )
# --------------------------------------------------
# 5. SAVE MODEL AND FEATURE COLUMNS
# --------------------------------------------------
def save_model(model, feature_columns):
    MODEL_DIR.mkdir(parents=True, exist_ok=True)
    joblib.dump(model, MODEL_PATH)
    with open(
        FEATURE_COLUMNS_PATH,
        "w",
        encoding="utf-8"
    ) as file:
        json.dump(feature_columns, file, indent=2)
    print("\nSaved files:")
    print(MODEL_PATH)
    print(FEATURE_COLUMNS_PATH)
# --------------------------------------------------
# 6. MAIN
# --------------------------------------------------
def main():
    (
        X_train,
        X_test,
        y_train,
        y_test,
        feature_columns,
    ) = prepare_training_data()
    model = train_random_forest(
        X_train,
        y_train,
    )
    evaluate_model(
        model,
        X_test,
        y_test,
    )
    save_model(
        model,
        feature_columns,
    )
    print("\nRandom Forest experiment completed.")
if __name__ == "__main__":
    main()