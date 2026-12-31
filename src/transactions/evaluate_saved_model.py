import pandas as pd
from xgboost import XGBClassifier
from sklearn.model_selection import train_test_split
from sklearn.metrics import (
    classification_report,
    confusion_matrix,
    average_precision_score,
    roc_auc_score
)
from preprocessing import preprocess_data
# Step 1: Load sampled dataset
print("Loading transaction dataset...")
df = pd.read_csv(
    "datasets/transactions/processed/transaction_sample.csv",
    dtype={
        "step": "int16",
        "type": "category",
        "amount": "float32",
        "oldbalanceOrg": "float32",
        "newbalanceOrig": "float32",
        "oldbalanceDest": "float32",
        "newbalanceDest": "float32",
        "isFraud": "uint8"
    }
)
print("Dataset shape:", df.shape)
# Step 2: Preprocess dataset
X, y = preprocess_data(df)
# Step 3: Recreate test split
X_train, X_test, y_train, y_test = train_test_split(
    X,
    y,
    test_size=0.2,
    random_state=42,
    stratify=y
)
del df
# Step 4: Load saved model
print("\nLoading saved XGBoost model...")
model = XGBClassifier()
model.load_model(
    "models/transactions/xgboost_fraud_model.json"
)
print("Model loaded successfully!")
# Step 5: Generate predictions
print("\nPredicting test transactions...")
y_pred = model.predict(X_test)
y_prob = model.predict_proba(X_test)[:, 1]
# Step 6: Evaluate saved model
print("\nClassification Report:")
print(classification_report(y_test, y_pred))
print("\nConfusion Matrix:")
print(confusion_matrix(y_test, y_pred))
print("\nPR-AUC:", average_precision_score(y_test, y_prob))
print("ROC-AUC:", roc_auc_score(y_test, y_prob))