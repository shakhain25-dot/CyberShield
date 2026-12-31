import pandas as pd
from xgboost import XGBClassifier
# Load trained XGBoost model
model = XGBClassifier()
model.load_model(
    "models/transactions/xgboost_fraud_baseline.json"
)
# Get feature importance
importance = model.feature_importances_
# Feature names
features = [
    "step",
    "amount",
    "oldbalanceOrg",
    "newbalanceOrig",
    "oldbalanceDest",
    "newbalanceDest",
    "origin_balance_change",
    "destination_balance_change",
    "type_CASH_IN",
    "type_CASH_OUT",
    "type_DEBIT",
    "type_PAYMENT",
    "type_TRANSFER"
]
# Create DataFrame
importance_df = pd.DataFrame({
    "Feature": features,
    "Importance": importance
})
# Sort by importance
importance_df = importance_df.sort_values(
    by="Importance",
    ascending=False
)
print("\nXGBoost Feature Importance:")
print(importance_df.to_string(index=False))