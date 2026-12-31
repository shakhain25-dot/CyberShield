import pandas as pd
DATASET_PATH = (
    "datasets/transactions/raw/"
    "PS_20174392719_1491204439457_log.csv"
)
def load_transaction_data():
    print("Loading PaySim dataset...")
    columns = [
        "step",
        "type",
        "amount",
        "oldbalanceOrg",
        "newbalanceOrig",
        "oldbalanceDest",
        "newbalanceDest",
        "isFraud"
    ]
    df = pd.read_csv(
        DATASET_PATH,
        usecols=columns,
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
    print("Dataset loaded:", df.shape)
    return df
def preprocess_data(df):
    print("\nPreprocessing data...")
    # Remove missing values
    df = df.dropna().copy()
    # Feature engineering
    df["origin_balance_change"] = (
        df["oldbalanceOrg"] - df["newbalanceOrig"]
    )
    df["destination_balance_change"] = (
        df["newbalanceDest"] - df["oldbalanceDest"]
    )
    # Separate input features and target
    X = df.drop(columns=["isFraud"])
    y = df["isFraud"]
    # Convert transaction type into numerical columns
    X = pd.get_dummies(
        X,
        columns=["type"],
        dtype="uint8"
    )
    print("Features:", X.columns.tolist())
    print("Feature shape:", X.shape)
    print("\nTarget distribution:")
    print(y.value_counts())
    return X, y
if __name__ == "__main__":
    df = load_transaction_data()
    X, y = preprocess_data(df)
    print("\nPreprocessing completed successfully!")