"""
CyberShield AI - Banking Phishing Detection
Random Forest Classifier
Uses the same domain-based train/test split and feature set
as the other phishing detection models.
Positive class (1): Phishing
Negative class (0): Legitimate
"""
import json
from pathlib import Path
import joblib
import numpy as np
from sklearn.ensemble import RandomForestClassifier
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
from data_preprocessing import load_and_clean_data
from domain_split import create_domain_split
# --------------------------------------------------
# 1. PROJECT PATHS
# --------------------------------------------------
PROJECT_ROOT = Path(__file__).resolve().parents[2]
MODEL_DIR = PROJECT_ROOT / "models" / "phishing"
FEATURE_COLUMNS_PATH = (
    MODEL_DIR / "decision_tree_feature_columns.json"
)
MODEL_PATH = MODEL_DIR / "random_forest_model.joblib"
# --------------------------------------------------
# 2. LOAD DATA AND DOMAIN-BASED SPLIT
# --------------------------------------------------
def prepare_training_data():
    print("Loading cleaned phishing dataset...")
    df = load_and_clean_data()
    print("\nLoading feature columns...")
    if not FEATURE_COLUMNS_PATH.exists():
        raise FileNotFoundError(
            f"Feature columns file not found: {FEATURE_COLUMNS_PATH}"
        )
    with open(FEATURE_COLUMNS_PATH, "r", encoding="utf-8") as file:
        feature_columns = json.load(file)
    missing_columns = [
        column for column in feature_columns
        if column not in df.columns
    ]
    if missing_columns:
        raise ValueError(
            f"Missing feature columns: {missing_columns}"
        )
    print("\nCreating domain-based train/test split...")
    X_train_urls, X_test_urls, y_train, y_test = (
        create_domain_split(df)
    )
    # Match the URLs returned by domain_split with their
    # corresponding extracted numerical features.
    indexed_df = df.set_index("URL")
    X_train = indexed_df.loc[
        list(X_train_urls), feature_columns
    ]
    X_test = indexed_df.loc[
        list(X_test_urls), feature_columns
    ]
    # Original labels:
    # 0 = Phishing
    # 1 = Legitimate
    #
    # New labels:
    # 1 = Phishing
    # 0 = Legitimate
    y_train = (
        np.asarray(y_train) == 0
    ).astype(np.int32)
    y_test = (
        np.asarray(y_test) == 0
    ).astype(np.int32)
    X_train = X_train.to_numpy(dtype=np.float32)
    X_test = X_test.to_numpy(dtype=np.float32)
    if not np.isfinite(X_train).all():
        raise ValueError("Training features contain invalid values.")
    if not np.isfinite(X_test).all():
        raise ValueError("Testing features contain invalid values.")
    print("\nTraining feature shape:", X_train.shape)
    print("Testing feature shape:", X_test.shape)
    print("\nTraining distribution:")
    print("Phishing:", np.sum(y_train == 1))
    print("Legitimate:", np.sum(y_train == 0))
    print("\nTesting distribution:")
    print("Phishing:", np.sum(y_test == 1))
    print("Legitimate:", np.sum(y_test == 0))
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
        random_state=42,
        n_jobs=-1,
        class_weight="balanced",
    )
    model.fit(X_train, y_train)
    print("\nRandom Forest training completed.")
    print("Number of trees:", model.n_estimators)
    print("Number of features:", model.n_features_in_)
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
    print("Labels: 0 = Legitimate, 1 = Phishing")
    print(cm)
    print("\nClassification Report:")
    print(
        classification_report(
            y_test,
            y_pred,
            labels=[0, 1],
            target_names=["Legitimate", "Phishing"],
            digits=4,
            zero_division=0,
        )
    )
    print("\nPrediction details:")
    print("True Negatives:", tn)
    print("False Positives:", fp)
    print("False Negatives:", fn)
    print("True Positives:", tp)
# --------------------------------------------------
# 5. SAVE MODEL
# --------------------------------------------------
def save_model(model):
    MODEL_DIR.mkdir(parents=True, exist_ok=True)
    joblib.dump(model, MODEL_PATH)
    print("\nRandom Forest model saved:")
    print(MODEL_PATH)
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
    save_model(model)
    print("\nRandom Forest experiment completed.")
if __name__ == "__main__":
    main()