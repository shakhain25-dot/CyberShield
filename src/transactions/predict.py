import pandas as pd
from xgboost import XGBClassifier
# Step 1: Load trained XGBoost model
print("Loading XGBoost fraud detection model...")
model = XGBClassifier()
model.load_model(
    "models/transactions/xgboost_fraud_model.json"
)
print("Model loaded successfully!")
# Step 2: Create sample transaction
transaction = pd.DataFrame([{
    "step": 100,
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
    "type_TRANSFER": 1
}])
# Step 3: Make prediction
probability = model.predict_proba(transaction)[0][1]
threshold = 0.5
prediction = int(probability >= threshold)
# Step 4: Display result
print("\nTransaction Prediction:")
print(f"Fraud Probability: {probability:.4f}")
if prediction == 1:
    print("Result: Potential Fraud Detected!")
else:
    print("Result: Normal Transaction")