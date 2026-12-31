import gc
import os
import pandas as pd
from sklearn.model_selection import train_test_split
from preprocessing import preprocess_data
from xgboost_model import create_xgboost_model
from sklearn.metrics import (
    classification_report,
    confusion_matrix,
    average_precision_score,
    roc_auc_score,
    precision_score,
    recall_score,
    f1_score
)
# Step 1: Load saved sample
print("Loading sampled transaction dataset...")
df_sample = pd.read_csv(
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
print("Dataset shape:", df_sample.shape)
# Step 2: Preprocess data
X, y = preprocess_data(df_sample)
# Step 3: Split training and testing data
print("\nSplitting dataset...")
X_train, X_test, y_train, y_test = train_test_split(
    X,
    y,
    test_size=0.2,
    random_state=42,
    stratify=y
)
print("Training records:", len(X_train))
print("Testing records:", len(X_test))
# Release original DataFrame from memory
del df_sample
gc.collect()
print("\nOriginal DataFrame memory released!")
# Step 4: Calculate class weight
negative = (y_train == 0).sum()
positive = (y_train == 1).sum()
scale_pos_weight = negative / positive
print("\nScale Pos Weight:", scale_pos_weight)
# Step 5: Create XGBoost model
model = create_xgboost_model(scale_pos_weight)
# Step 6: Train model
print("\nTraining XGBoost model...")
model.fit(X_train, y_train)
print("\nTraining completed!")
# Step 7: Evaluate model
print("\nEvaluating model...")
y_prob = model.predict_proba(X_test)[:, 1]
print("\nDefault Threshold: 0.5")
y_pred = (y_prob >= 0.5).astype(int)
print("\nClassification Report:")
print(classification_report(y_test, y_pred))
print("\nConfusion Matrix:")
print(confusion_matrix(y_test, y_pred))
print("\nPR-AUC:", average_precision_score(y_test, y_prob))
print("ROC-AUC:", roc_auc_score(y_test, y_prob))
# Threshold Analysis
print("\nThreshold Analysis:")
for threshold in [0.1, 0.2, 0.3, 0.4, 0.5]:
    y_threshold_pred = (y_prob >= threshold).astype(int)
    precision = precision_score(
        y_test, y_threshold_pred, zero_division=0
    )
    recall = recall_score(
        y_test, y_threshold_pred, zero_division=0
    )
    f1 = f1_score(
        y_test, y_threshold_pred, zero_division=0
    )
    cm = confusion_matrix(
        y_test, y_threshold_pred
    )
    tn, fp, fn, tp = cm.ravel()
    print(f"\nThreshold: {threshold}")
    print(f"Precision: {precision:.4f}")
    print(f"Recall: {recall:.4f}")
    print(f"F1-Score: {f1:.4f}")
    print("Confusion Matrix:")
    print(cm)
    print(f"True Negatives: {tn}")
    print(f"False Positives: {fp}")
    print(f"False Negatives: {fn}")
    print(f"True Positives: {tp}")