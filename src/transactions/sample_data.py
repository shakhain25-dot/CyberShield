import pandas as pd
DATASET_PATH = (
    "datasets/transactions/raw/"
    "PS_20174392719_1491204439457_log.csv"
)
TOTAL_RECORDS = 6_362_620
SAMPLE_SIZE = 100_000
CHUNK_SIZE = 100_000
def create_sample():
    print("Reading dataset in small chunks...")
    sample_fraction = SAMPLE_SIZE / TOTAL_RECORDS
    sample_chunks = []
    for chunk in pd.read_csv(
        DATASET_PATH,
        usecols=[
            "step",
            "type",
            "amount",
            "oldbalanceOrg",
            "newbalanceOrig",
            "oldbalanceDest",
            "newbalanceDest",
            "isFraud"
        ],
        chunksize=CHUNK_SIZE
    ):
        # Stratified sampling within each chunk
        sampled_chunk = (
            chunk.groupby(
                "isFraud",
                group_keys=False
            )
            .sample(
                frac=sample_fraction,
                random_state=42+ len(sample_chunks)
            )
        )
        sample_chunks.append(sampled_chunk)
    df_sample = pd.concat(
        sample_chunks,
        ignore_index=True
    )
    df_sample = df_sample.sample(
        frac=1,
        random_state=42
    ).reset_index(drop=True)
    print("\nSampling completed!")
    print("Sample shape:", df_sample.shape)
    print("\nClass distribution:")
    print(df_sample["isFraud"].value_counts())
# Save sampled dataset
    output_path = "datasets/transactions/processed/transaction_sample.csv"
    df_sample.to_csv(output_path, index=False)
    print("\nSample saved successfully!")
    print("Location:", output_path)
    return df_sample
if __name__ == "__main__":
    create_sample()