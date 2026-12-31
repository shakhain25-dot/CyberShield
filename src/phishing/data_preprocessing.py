import pandas as pd
from pathlib import Path
def load_and_clean_data():
    # Project root directory
    project_root = Path(__file__).resolve().parents[2]
    # Dataset path
    dataset_path = (
        project_root
        / "datasets"
        / "phishing"
        / "raw"
        / "url_features_extracted1.csv"
    )
    print("Loading phishing dataset...")
    df = pd.read_csv(dataset_path)
    print("Original Dataset Shape:", df.shape)
    print("\nColumns:")
    print(df.columns.tolist())
    print("\nMissing Values:")
    print(df.isnull().sum())
    print("\nOriginal Class Distribution:")
    print(df["ClassLabel"].value_counts())
    # Remove rows with missing labels
    df = df.dropna(subset=["ClassLabel"]).copy()
    # Convert labels to integers
    df["ClassLabel"] = df["ClassLabel"].astype(int)
    print("\nDataset Shape After Cleaning:", df.shape)
    print("\nClass Distribution:")
    print(df["ClassLabel"].value_counts())
    print("\nLabel Mapping:")
    print("0 = Phishing")
    print("1 = Legitimate")
    # Check duplicate URLs
    print("\nDuplicate URLs:", df["URL"].duplicated().sum())
    # Inspect examples
    print("\nPhishing Examples:")
    print(
        df[df["ClassLabel"] == 0]["URL"]
        .head(5)
        .to_string(index=False)
    )
    print("\nLegitimate Examples:")
    print(
        df[df["ClassLabel"] == 1]["URL"]
        .head(5)
        .to_string(index=False)
    )
    # Check duplicate URL labels
    duplicate_rows = df[
        df.duplicated(subset=["URL"], keep=False)
    ]
    label_counts = (
        duplicate_rows.groupby("URL")["ClassLabel"].nunique()
    )
    conflicting_urls = label_counts[label_counts > 1]
    print("\nTotal Duplicate Rows:", len(duplicate_rows))
    print("Repeated URLs:", duplicate_rows["URL"].nunique())
    print("Conflicting URLs:", len(conflicting_urls))
    # Remove duplicate URLs
    df = df.drop_duplicates(
        subset=["URL"],
        keep="first"
    ).copy()
    df = df.reset_index(drop=True)
    print("\nDataset Shape After Removing Duplicates:", df.shape)
    print("\nFinal Class Distribution:")
    print(df["ClassLabel"].value_counts())
    print(
        "\nDuplicate URLs Remaining:",
        df["URL"].duplicated().sum()
    )
    return df
if __name__ == "__main__":
    df = load_and_clean_data()