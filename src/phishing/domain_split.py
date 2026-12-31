import ipaddress
import pandas as pd
import tldextract
from urllib.parse import urlparse
from sklearn.model_selection import StratifiedGroupKFold
from data_preprocessing import load_and_clean_data
extractor = tldextract.TLDExtract(suffix_list_urls=())
def extract_domain(url):
    try:
        url = str(url).strip()
        if not url or url.lower() == "offline":
            return None
        # Handle URLs without http:// or https://
        if "://" not in url and not url.startswith("//"):
            url = "//" + url
        hostname = urlparse(url).hostname
        if not hostname:
            return None
        hostname = hostname.lower()
# Reject malformed repeated-scheme URLs
        if hostname in ("http", "https"):
            return None
        try:
            ipaddress.ip_address(hostname)
            return f"IP:{hostname}"
        except ValueError:
            pass        
        extracted = extractor(hostname)
# Group government subdomains under their parent government domain
        if extracted.suffix == "gov.ls" or extracted.suffix.endswith(".gov.au"):
            return extracted.suffix
        if extracted.domain and extracted.suffix:
            if extracted.domain == "www":
                return extracted.suffix
            return f"{extracted.domain}.{extracted.suffix}"
        return None
    except Exception:
        return None
def create_domain_split(df):
    # Extract domains
    df["domain"] = df["URL"].apply(extract_domain)
    print("Unique Domains:", df["domain"].nunique())
    print("Missing Domains:", df["domain"].isna().sum())
    # Remove rows with missing domains
    missing_data = df[df["domain"].isna()]
    print("\nMISSING DOMAIN LABEL DISTRIBUTION")
    print(missing_data["ClassLabel"].value_counts())
    print("\nMISSING DOMAIN COUNT:", len(missing_data))
    missing_urls = df[df["domain"].isna()]["URL"]
    print("\nMISSING DOMAIN EXAMPLES")
    print("=" * 40)
    for url in missing_urls.head(30):
        print(url)
    df_domain = df.dropna(subset=["domain"]).copy()
    X_domain = df_domain["URL"].astype(str)
    y_domain = df_domain["ClassLabel"].astype(int)
    groups = df_domain["domain"].astype(str)
    # Domain-based split
    group_splitter = StratifiedGroupKFold(
        n_splits=5,
        shuffle=True,
        random_state=42
    )
    train_idx, test_idx = next(
        group_splitter.split(
            X_domain,
            y_domain,
            groups=groups
        )
    )
    X_train_domain = X_domain.iloc[train_idx]
    X_test_domain = X_domain.iloc[test_idx]
    y_train_domain = y_domain.iloc[train_idx]
    y_test_domain = y_domain.iloc[test_idx]
    # Verify domain isolation
    train_domains = set(groups.iloc[train_idx])
    test_domains = set(groups.iloc[test_idx])
    print("\nDOMAIN-BASED SPLIT RESULTS")
    print("=" * 40)
    print("Training URLs:", len(X_train_domain))
    print("Testing URLs:", len(X_test_domain))
    print("Training Domains:", len(train_domains))
    print("Testing Domains:", len(test_domains))
    print("Domain Overlap:", len(train_domains & test_domains))
    print("\nTraining Class Distribution:")
    print(y_train_domain.value_counts())
    print("\nTesting Class Distribution:")
    print(y_test_domain.value_counts())
    return (
        X_train_domain,
        X_test_domain,
        y_train_domain,
        y_test_domain
    )
if __name__ == "__main__":
    test_urls = [
        "https://www.gov.ls",
        "https://www.qld.gov.au",
        "https://www.tas.gov.au",
        "https://www.kalisz.pl",
        "https://www.bedzin.pl",
        "https://google.com",
        "http://http://comodozeropoint.com/test.exe",
        "https://login.qld.gov.au",
        "https://portal.qld.gov.au",
        "https://mail.gov.ls",
        "https://login.example.com",
        "https://www.example.com"
    ]
    for url in test_urls:
        print("\nURL:", url)
        try:
            parsed = urlparse(url)
            hostname = parsed.hostname
            print("Hostname:", hostname)
            if hostname:
                result = extractor(hostname)
                print("Subdomain:", result.subdomain)
                print("Domain:", result.domain)
                print("Suffix:", result.suffix)
                print("Final Group:", extract_domain(url))
        except Exception as e:
            print("ERROR:", repr(e))
print("\n" + "=" * 50)
print("FULL DATASET DOMAIN SPLIT")
print("=" * 50)
df = load_and_clean_data()
create_domain_split(df)            