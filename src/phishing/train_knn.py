import numpy as np
import joblib
from pathlib import Path
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.decomposition import TruncatedSVD
from sklearn.neighbors import KNeighborsClassifier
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
# ==============================
# CONFIGURATION
# ==============================
RANDOM_STATE = 42
MAX_FEATURES = 20000
NGRAM_RANGE = (2, 5)
SVD_COMPONENTS = 100
K_NEIGHBORS = 5
PROJECT_ROOT = Path(__file__).resolve().parents[2]
MODEL_DIR = PROJECT_ROOT / "models" / "phishing"
MODEL_DIR.mkdir(parents=True, exist_ok=True)
MODEL_PATH = MODEL_DIR / "knn_model.joblib"
VECTORIZER_PATH = MODEL_DIR / "knn_vectorizer.joblib"
SVD_PATH = MODEL_DIR / "knn_svd.joblib"
# ==============================
# PREPARE DATA
# ==============================
def prepare_training_data():
    print("\nLoading phishing dataset...")
    df = load_and_clean_data()
    print("\nCreating domain-based train/test split...")
    X_train, X_test, y_train, y_test = create_domain_split(df)
    # Original labels:
    # 0 = Phishing
    # 1 = Legitimate
    #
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
    return X_train, X_test, y_train, y_test
# ==============================
# TF-IDF FEATURE EXTRACTION
# ==============================
def extract_tfidf_features(X_train, X_test):
    print("\nConverting URLs into character n-gram TF-IDF features...")
    vectorizer = TfidfVectorizer(
        analyzer="char",
        ngram_range=NGRAM_RANGE,
        max_features=MAX_FEATURES,
        lowercase=True,
        dtype=np.float32
    )
    X_train_tfidf = vectorizer.fit_transform(X_train)
    X_test_tfidf = vectorizer.transform(X_test)
    print("Training TF-IDF shape:", X_train_tfidf.shape)
    print("Testing TF-IDF shape:", X_test_tfidf.shape)
    return vectorizer, X_train_tfidf, X_test_tfidf
# ==============================
# DIMENSIONALITY REDUCTION
# ==============================
def reduce_dimensions(X_train_tfidf, X_test_tfidf):
    print("\nApplying Truncated SVD...")
    svd = TruncatedSVD(
        n_components=SVD_COMPONENTS,
        n_iter=5,
        random_state=RANDOM_STATE
    )
    X_train_reduced = svd.fit_transform(X_train_tfidf)
    X_test_reduced = svd.transform(X_test_tfidf)
    print("Reduced training shape:", X_train_reduced.shape)
    print("Reduced testing shape:", X_test_reduced.shape)
    print(
        "Explained variance ratio:",
        round(float(svd.explained_variance_ratio_.sum()), 4)
    )
    return svd, X_train_reduced, X_test_reduced
# ==============================
# TRAIN KNN
# ==============================
def train_knn(X_train, y_train):
    print("\nTraining KNN classifier...")
    model = KNeighborsClassifier(
        n_neighbors=K_NEIGHBORS,
        weights="distance",
        metric="cosine",
        algorithm="brute",
        n_jobs=-1
    )
    model.fit(X_train, y_train)
    print("KNN training completed.")
    return model
# ==============================
# EVALUATION
# ==============================
def evaluate_model(model, X_test, y_test):
    print("\nGenerating predictions...")
    y_prob = model.predict_proba(X_test)[:, 1]
    y_pred = (y_prob >= 0.5).astype(np.int32)
    precision = precision_score(y_test, y_pred, zero_division=0)
    recall = recall_score(y_test, y_pred, zero_division=0)
    f1 = f1_score(y_test, y_pred, zero_division=0)
    pr_auc = average_precision_score(y_test, y_prob)
    roc_auc = roc_auc_score(y_test, y_prob)
    cm = confusion_matrix(y_test, y_pred, labels=[0, 1])
    print("\n========== KNN RESULTS ==========")
    print(f"Precision: {precision:.4f}")
    print(f"Recall:    {recall:.4f}")
    print(f"F1-Score:  {f1:.4f}")
    print(f"PR-AUC:    {pr_auc:.4f}")
    print(f"ROC-AUC:   {roc_auc:.4f}")
    print("\nConfusion Matrix:")
    print(cm)
    print("\nClassification Report:")
    print(
        classification_report(
            y_test,
            y_pred,
            target_names=["Legitimate", "Phishing"],
            zero_division=0
        )
    )
# ==============================
# MAIN
# ==============================
def main():
    np.random.seed(RANDOM_STATE)
    X_train, X_test, y_train, y_test = prepare_training_data()
    vectorizer, X_train_tfidf, X_test_tfidf = extract_tfidf_features(
        X_train,
        X_test
    )
    svd, X_train_reduced, X_test_reduced = reduce_dimensions(
        X_train_tfidf,
        X_test_tfidf
    )
    model = train_knn(X_train_reduced, y_train)
    evaluate_model(model, X_test_reduced, y_test)
    print("\nSaving KNN model and preprocessing objects...")
    joblib.dump(model, MODEL_PATH)
    joblib.dump(vectorizer, VECTORIZER_PATH)
    joblib.dump(svd, SVD_PATH)
    print("\nSaved files:")
    print(MODEL_PATH)
    print(VECTORIZER_PATH)
    print(SVD_PATH)
    print("\nKNN experiment completed.")
if __name__ == "__main__":
    main()