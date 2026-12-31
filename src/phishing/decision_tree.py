"""
CyberShield AI - Banking Phishing Detection
Model: Decision Tree Classifier
Uses the same domain-based train/test split as CNN,
Logistic Regression and KNN.
"""
import json
import numpy as np
import joblib
from pathlib import Path
from sklearn.tree import DecisionTreeClassifier
from sklearn.metrics import (
    accuracy_score,
    precision_score,
    recall_score,
    f1_score,
    average_precision_score,
    roc_auc_score,
    confusion_matrix,
    classification_report
)
from data_preprocessing import load_and_clean_data
from domain_split import create_domain_split
# ==========================================
# CONFIGURATION
# ==========================================
RANDOM_STATE = 42
PROJECT_ROOT = Path(__file__).resolve().parents[2]
MODEL_DIR = PROJECT_ROOT / "models" / "phishing"
MODEL_PATH = MODEL_DIR / "decision_tree_model.joblib"
FEATURE_COLUMNS_PATH = MODEL_DIR / "decision_tree_feature_columns.json"
MODEL_DIR.mkdir(parents=True, exist_ok=True)
# 16 numerical/binary features
FEATURE_COLUMNS = [
    "url_length",
    "has_ip_address",
    "dot_count",
    "https_flag",
    "url_entropy",
    "token_count",
    "subdomain_count",
    "query_param_count",
    "tld_length",
    "path_length",
    "has_hyphen_in_domain",
    "number_of_digits",
    "tld_popularity",
    "suspicious_file_extension",
    "domain_name_length",
    "percentage_numeric_chars",
]
# ==========================================
# PREPARE DATA
# ==========================================
def prepare_training_data():
    print("\nLoading cleaned phishing dataset...")
    df = load_and_clean_data()
    # Check required columns
    missing_columns = [
        col for col in FEATURE_COLUMNS + ["URL", "ClassLabel"]
        if col not in df.columns
    ]
    if missing_columns:
        raise ValueError(
            f"Missing required columns: {missing_columns}"
        )
    print("\nCreating domain-based train/test split...")
    X_train_urls, X_test_urls, y_train, y_test = create_domain_split(df)
    # Map original labels:
    # 0 = Phishing, 1 = Legitimate
    #
    # New labels:
    # 1 = Phishing, 0 = Legitimate
    y_train = (np.asarray(y_train) == 0).astype(np.int32)
    y_test = (np.asarray(y_test) == 0).astype(np.int32)
    # Use URLs returned by the domain split to retrieve
    # their corresponding numerical feature rows.
    indexed_df = df.set_index("URL")
    X_train = indexed_df.loc[
        list(X_train_urls), FEATURE_COLUMNS
    ].copy()
    X_test = indexed_df.loc[
        list(X_test_urls), FEATURE_COLUMNS
    ].copy()
    # Convert features to numerical values
    X_train = X_train.astype(np.float32)
    X_test = X_test.astype(np.float32)
    # Validate feature data
    if not np.isfinite(X_train.to_numpy()).all():
        raise ValueError("Training features contain NaN or infinite values.")
    if not np.isfinite(X_test.to_numpy()).all():
        raise ValueError("Testing features contain NaN or infinite values.")
    print("\nTraining feature shape:", X_train.shape)
    print("Testing feature shape:", X_test.shape)
    print("\nTraining class distribution:")
    print("Phishing:", np.sum(y_train == 1))
    print("Legitimate:", np.sum(y_train == 0))
    print("\nTesting class distribution:")
    print("Phishing:", np.sum(y_test == 1))
    print("Legitimate:", np.sum(y_test == 0))
    return X_train, X_test, y_train, y_test
# ==========================================
# TRAIN DECISION TREE
# ==========================================
def train_decision_tree(X_train, y_train):
    print("\nTraining Decision Tree Classifier...")
    model = DecisionTreeClassifier(
        random_state=RANDOM_STATE,
        class_weight="balanced",
        max_depth=20,
        min_samples_split=10,
        min_samples_leaf=5
    )
    model.fit(X_train, y_train)
    print("\nDecision Tree training completed.")
    print("Tree depth:", model.get_depth())
    print("Number of leaves:", model.get_n_leaves())
    return model
# ==========================================
# EVALUATE MODEL
# ==========================================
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
    pr_auc = average_precision_score(y_test, y_prob)
    roc_auc = roc_auc_score(y_test, y_prob)
    cm = confusion_matrix(
        y_test,
        y_pred,
        labels=[0, 1]
    )
    print("\n========== DECISION TREE RESULTS ==========")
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
            zero_division=0
        )
    )
# ==========================================
# SAVE MODEL
# ==========================================
def save_model(model):
    print("\nSaving Decision Tree model...")
    joblib.dump(model, MODEL_PATH)
    with open(
        FEATURE_COLUMNS_PATH,
        "w",
        encoding="utf-8"
    ) as file:
        json.dump(
            FEATURE_COLUMNS,
            file,
            indent=4
        )
    print("\nSaved files:")
    print(MODEL_PATH)
    print(FEATURE_COLUMNS_PATH)
# ==========================================
# MAIN
# ==========================================
def main():
    X_train, X_test, y_train, y_test = prepare_training_data()
    model = train_decision_tree(
        X_train,
        y_train
    )
    evaluate_model(
        model,
        X_test,
        y_test
    )
    save_model(model)
    print("\nDecision Tree experiment completed.")
if __name__ == "__main__":
    main()