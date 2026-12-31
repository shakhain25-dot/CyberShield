import numpy as np
import joblib
from pathlib import Path
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import (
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
# Configuration
RANDOM_STATE = 42
MAX_FEATURES = 50000
NGRAM_RANGE = (2, 5)
# Project paths
PROJECT_ROOT = Path(__file__).resolve().parents[2]
MODEL_DIR = PROJECT_ROOT / "models" / "phishing"
MODEL_DIR.mkdir(parents=True, exist_ok=True)
MODEL_PATH = MODEL_DIR / "logistic_regression_model.joblib"
VECTORIZER_PATH = MODEL_DIR / "logistic_regression_vectorizer.joblib"
def prepare_training_data():
    print("Loading phishing dataset...")
    df = load_and_clean_data()
    print("\nCreating domain-based train/test split...")
    X_train, X_test, y_train, y_test = create_domain_split(df)
    # Original labels:
    # 0 = Phishing
    # 1 = Legitimate
    # New labels:
    # 1 = Phishing
    # 0 = Legitimate
    y_train = (np.asarray(y_train) == 0).astype(np.int32)
    y_test = (np.asarray(y_test) == 0).astype(np.int32)
    print("\nTraining URLs:", len(X_train))
    print("Testing URLs:", len(X_test))
    print("\nTraining class distribution:")
    print("Phishing:", np.sum(y_train == 1))
    print("Legitimate:", np.sum(y_train == 0))
    print("\nTesting class distribution:")
    print("Phishing:", np.sum(y_test == 1))
    print("Legitimate:", np.sum(y_test == 0))
    test_urls = np.asarray(X_test)
    np.save(PROJECT_ROOT / "models/phishing/logistic_test_urls.npy", test_urls)
    return X_train, X_test, y_train, y_test
def train_logistic_regression(X_train, y_train):
    print("\nConverting URLs into character n-gram TF-IDF features...")
    vectorizer = TfidfVectorizer(
        analyzer="char",
        ngram_range=NGRAM_RANGE,
        max_features=MAX_FEATURES,
        lowercase=True,
        dtype=np.float32
    )
    # Fit vocabulary only on training URLs
    X_train_tfidf = vectorizer.fit_transform(X_train)
    print("Training feature shape:", X_train_tfidf.shape)
    print("\nTraining Logistic Regression...")
    model = LogisticRegression(
        max_iter=1000,
        class_weight="balanced",
        random_state=RANDOM_STATE,
        solver="liblinear"
    )
    model.fit(X_train_tfidf, y_train)
    print("Logistic Regression training completed.")
    return vectorizer, model
def evaluate_model(model, vectorizer, X_test, y_test):
    print("\nTransforming testing URLs...")
    # Only transform test data; do not fit on it
    X_test_tfidf = vectorizer.transform(X_test)
    print("Testing feature shape:", X_test_tfidf.shape)
    print("\nEvaluating Logistic Regression...")
    y_prob = model.predict_proba(X_test_tfidf)[:, 1]
    y_pred = (y_prob >= 0.5).astype(np.int32)
    precision = precision_score(y_test, y_pred, zero_division=0)
    recall = recall_score(y_test, y_pred, zero_division=0)
    f1 = f1_score(y_test, y_pred, zero_division=0)
    pr_auc = average_precision_score(y_test, y_prob)
    roc_auc = roc_auc_score(y_test, y_prob)
    cm = confusion_matrix(
        y_test,
        y_pred,
        labels=[0, 1]
    )
    print("\n========== LOGISTIC REGRESSION RESULTS ==========")
    print(f"Precision : {precision:.4f}")
    print(f"Recall    : {recall:.4f}")
    print(f"F1 Score  : {f1:.4f}")
    print(f"PR-AUC    : {pr_auc:.4f}")
    print(f"ROC-AUC   : {roc_auc:.4f}")
    print("\nConfusion Matrix:")
    print("Rows = Actual [Legitimate, Phishing]")
    print("Columns = Predicted [Legitimate, Phishing]")
    print(cm)
    print("\nClassification Report:")
    print(
        classification_report(
            y_test,
            y_pred,
            labels=[0, 1],
            target_names=["Legitimate", "Phishing"],
            zero_division=0
        )
    )
def main():
    np.random.seed(RANDOM_STATE)
    X_train, X_test, y_train, y_test = prepare_training_data()
    vectorizer, model = train_logistic_regression(
        X_train,
        y_train
    )
    evaluate_model(
        model,
        vectorizer,
        X_test,
        y_test
    )
    print("\nSaving model and vectorizer...")
    joblib.dump(model, MODEL_PATH)
    joblib.dump(vectorizer, VECTORIZER_PATH)
    print("\nModel saved:", MODEL_PATH)
    print("Vectorizer saved:", VECTORIZER_PATH)
    print("\nLogistic Regression pipeline completed.")

if __name__ == "__main__":
    main()