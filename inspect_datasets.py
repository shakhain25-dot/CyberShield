import pandas as pd
# =====================================
# 1. PHISHING DATASET ANALYSIS
# =====================================
phishing_path = (
    "datasets/phishing/raw/url_features_extracted1.csv"
)
phishing_df = pd.read_csv(phishing_path)
print("\n========== PHISHING ANALYSIS ==========")
print("Dataset shape:", phishing_df.shape)
print("\nClass distribution:")
print(phishing_df["ClassLabel"].value_counts(dropna=False))
print("\nClass percentages:")
print(
    phishing_df["ClassLabel"]
    .value_counts(normalize=True, dropna=False) * 100
)
print("\nExamples grouped by label:")
for label, group in phishing_df.groupby("ClassLabel"):
    print(f"\nLabel: {label}")
    print(group["URL"].head(5).to_string(index=False))
# =====================================
# 2. TRANSACTION DATASET ANALYSIS
# =====================================
transaction_path = (
    "datasets/transactions/raw/"
    "PS_20174392719_1491204439457_log.csv"
)
print("\n========== TRANSACTION ANALYSIS ==========")
fraud_counts = {0: 0, 1: 0}
type_counts = {}
total_rows = 0
for chunk in pd.read_csv(transaction_path, chunksize=500000):
    total_rows += len(chunk)
    counts = chunk["isFraud"].value_counts()
    for label, count in counts.items():
        fraud_counts[int(label)] = (
            fraud_counts.get(int(label), 0) + int(count)
        )
    types = chunk["type"].value_counts()
    for transaction_type, count in types.items():
        type_counts[transaction_type] = (
            type_counts.get(transaction_type, 0) + int(count)
        )
print("\nTotal transactions:", total_rows)
print("\nFraud distribution:")
print(fraud_counts)
print("\nTransaction types:")
print(type_counts)