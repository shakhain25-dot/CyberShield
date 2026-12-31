import numpy as np
import torch
import torch.nn as nn
from pathlib import Path
from torch.utils.data import TensorDataset, DataLoader
from sklearn.model_selection import GroupShuffleSplit
from sklearn.metrics import (
    precision_score,
    recall_score,
    f1_score,
    average_precision_score,
    roc_auc_score,
    confusion_matrix
)
from data_preprocessing import load_and_clean_data
from domain_split import create_domain_split,extract_domain
from tokenizer import prepare_sequences
from cnn_model import PhishingCNN
BATCH_SIZE = 128
RANDOM_STATE = 42
EPOCHS = 15
LEARNING_RATE = 0.001
PATIENCE = 3
DEVICE = torch.device("cpu")
def prepare_training_data():
    df = load_and_clean_data()
    X_train, X_test, y_train, y_test = create_domain_split(df)
    tokenizer, X_train_padded, X_test_padded = prepare_sequences(
        X_train,
        X_test
    )
    # 0 = Phishing -> 1
    # 1 = Legitimate -> 0
    y_train = (np.asarray(y_train) == 0).astype(np.float32)
    y_test = (np.asarray(y_test) == 0).astype(np.float32)
    train_domains = np.array([
        extract_domain(url) for url in X_train
    ])
    if any(domain is None for domain in train_domains):
        raise ValueError("Missing domains found in training URLs.")
    splitter = GroupShuffleSplit(
        n_splits=1,
        test_size=0.10,
        random_state=RANDOM_STATE
    )
    train_idx, val_idx = next(
        splitter.split(
            X_train_padded,
            y_train,
            groups=train_domains
        )
    )
    X_train_final = X_train_padded[train_idx]
    X_val = X_train_padded[val_idx]
    y_train_final = y_train[train_idx]
    y_val = y_train[val_idx]
    # Convert to PyTorch tensors
    X_train_tensor = torch.tensor(
        X_train_final,
        dtype=torch.long
    )
    X_val_tensor = torch.tensor(
        X_val,
        dtype=torch.long
    )
    X_test_tensor = torch.tensor(
        X_test_padded,
        dtype=torch.long
    )
    y_train_tensor = torch.tensor(
        y_train_final,
        dtype=torch.float32
    )
    y_val_tensor = torch.tensor(
        y_val,
        dtype=torch.float32
    )
    y_test_tensor = torch.tensor(
        y_test,
        dtype=torch.float32
    )
    # DataLoaders
    train_dataset = TensorDataset(
        X_train_tensor,
        y_train_tensor
    )
    val_dataset = TensorDataset(
        X_val_tensor,
        y_val_tensor
    )
    train_loader = DataLoader(
        train_dataset,
        batch_size=BATCH_SIZE,
        shuffle=True
    )
    val_loader = DataLoader(
        val_dataset,
        batch_size=BATCH_SIZE,
        shuffle=False
    )
    # Verify domain isolation
    train_domain_set = set(train_domains[train_idx])
    val_domain_set = set(train_domains[val_idx])
    test_domains = np.array([
    extract_domain(url) for url in X_test
])
    if any(domain is None for domain in test_domains):
        raise ValueError("Missing domains found in testing URLs.")
    test_domain_set = set(test_domains)
    assert train_domain_set.isdisjoint(val_domain_set)
    assert train_domain_set.isdisjoint(test_domain_set)
    assert val_domain_set.isdisjoint(test_domain_set)
    print("Train/Validation overlap:", len(train_domain_set & val_domain_set))
    print("Train/Test overlap:", len(train_domain_set & test_domain_set))
    print("Validation/Test overlap:", len(val_domain_set & test_domain_set))
    print("\nTRAINING DATA PREPARATION")
    print("=" * 40)
    print("Training:", X_train_tensor.shape)
    print("Validation:", X_val_tensor.shape)
    print("Testing:", X_test_tensor.shape)
    print("\nPhishing in training:", int(y_train_tensor.sum().item()))
    print("Legitimate in training:", len(y_train_tensor) - int(y_train_tensor.sum().item()))
    print("Phishing in validation:", int(y_val_tensor.sum().item()))
    print("Legitimate in validation:", len(y_val_tensor) - int(y_val_tensor.sum().item()))
    print("Domain overlap:", len(train_domain_set & val_domain_set))
    return (
        tokenizer,
        train_loader,
        val_loader,
        X_test_tensor,
        y_test_tensor
    )
def evaluate_model(model, data_loader, criterion):
    model.eval()
    total_loss = 0
    all_labels = []
    all_probabilities = []
    with torch.no_grad():
        for X_batch, y_batch in data_loader:
            X_batch = X_batch.to(DEVICE)
            y_batch = y_batch.to(DEVICE)
            outputs = model(X_batch).squeeze(1)
            loss = criterion(outputs, y_batch)
            total_loss += loss.item() * len(y_batch)
            probabilities = torch.sigmoid(outputs)
            all_labels.extend(y_batch.cpu().numpy())
            all_probabilities.extend(probabilities.cpu().numpy())
    avg_loss = total_loss / len(data_loader.dataset)
    all_labels = np.array(all_labels)
    all_probabilities = np.array(all_probabilities)
    predictions = (all_probabilities >= 0.5).astype(int)
    precision = precision_score(
        all_labels,
        predictions,
        zero_division=0
    )
    recall = recall_score(
        all_labels,
        predictions,
        zero_division=0
    )
    f1 = f1_score(
        all_labels,
        predictions,
        zero_division=0
    )
    pr_auc = average_precision_score(
        all_labels,
        all_probabilities
    )
    roc_auc = roc_auc_score(
        all_labels,
        all_probabilities
    )
    return avg_loss, precision, recall, f1, pr_auc, roc_auc
def train_model():
    torch.manual_seed(RANDOM_STATE)
    np.random.seed(RANDOM_STATE)
    (
        tokenizer,
        train_loader,
        val_loader,
        X_test_tensor,
        y_test_tensor
    ) = prepare_training_data()
    # Correct embedding vocabulary size:
    # Maximum token ID + 1
    vocab_size = max(tokenizer.word_index.values()) + 1
    print("\nMODEL CONFIGURATION")
    print("=" * 40)
    print("Vocabulary entries:", len(tokenizer.word_index))
    print("Embedding vocabulary size:", vocab_size)
    print("Device:", DEVICE)
    
    model = PhishingCNN(
        vocab_size=vocab_size,
        embedding_dim=64
    ).to(DEVICE)
    criterion = nn.BCEWithLogitsLoss()
    optimizer = torch.optim.Adam(
        model.parameters(),
        lr=LEARNING_RATE
    )
    best_val_loss = float("inf")
    patience_counter = 0
    model_dir = Path("models/phishing")
    model_dir.mkdir(parents=True, exist_ok=True)
    best_model_path = model_dir / "phishing_cnn_best.pth"
    print("\nCNN TRAINING STARTED")
    print("=" * 50)
    for epoch in range(EPOCHS):
        model.train()
        total_train_loss = 0
        for X_batch, y_batch in train_loader:
            X_batch = X_batch.to(DEVICE)
            y_batch = y_batch.to(DEVICE)
            optimizer.zero_grad()
            outputs = model(X_batch).squeeze(1)
            loss = criterion(outputs, y_batch)
            loss.backward()
            optimizer.step()
            total_train_loss += loss.item() * len(y_batch)
        train_loss = total_train_loss / len(train_loader.dataset)
        (
            val_loss,
            precision,
            recall,
            f1,
            pr_auc,
            roc_auc
        ) = evaluate_model(model, val_loader, criterion)
        print(f"\nEpoch {epoch + 1}/{EPOCHS}")
        print(f"Training Loss: {train_loss:.4f}")
        print(f"Validation Loss: {val_loss:.4f}")
        print(f"Precision: {precision:.4f}")
        print(f"Recall: {recall:.4f}")
        print(f"F1 Score: {f1:.4f}")
        print(f"PR-AUC: {pr_auc:.4f}")
        print(f"ROC-AUC: {roc_auc:.4f}")
        # Save best model
        if val_loss < best_val_loss:
            best_val_loss = val_loss
            patience_counter = 0
            torch.save(
                {
                    "model_state_dict": model.state_dict(),
                    "vocab_size": vocab_size,
                    "embedding_dim": 64,
                    "max_length": 128,
                    "word_index": tokenizer.word_index,
                    "best_val_loss": best_val_loss
                },
                best_model_path
            )
            print("Best model saved!")
        else:
            patience_counter += 1
            print(
                f"No improvement: {patience_counter}/{PATIENCE}"
            )
        # Early stopping
        if patience_counter >= PATIENCE:
            print("\nEarly stopping triggered.")
            break
    # Load best model for final test evaluation
    print("\nLOADING BEST MODEL")
    print("=" * 40)
    checkpoint = torch.load(
        best_model_path,
        map_location=DEVICE,
        weights_only=True
    )
    model.load_state_dict(checkpoint["model_state_dict"])
    test_dataset = TensorDataset(
        X_test_tensor,
        y_test_tensor
    )
    test_loader = DataLoader(
        test_dataset,
        batch_size=BATCH_SIZE,
        shuffle=False
    )
    (
        test_loss,
        precision,
        recall,
        f1,
        pr_auc,
        roc_auc
    ) = evaluate_model(model, test_loader, criterion)
    print("\nFINAL TEST RESULTS")
    print("=" * 40)
    print(f"Test Loss: {test_loss:.4f}")
    print(f"Precision: {precision:.4f}")
    print(f"Recall: {recall:.4f}")
    print(f"F1 Score: {f1:.4f}")
    print(f"PR-AUC: {pr_auc:.4f}")
    print(f"ROC-AUC: {roc_auc:.4f}")
# Confusion Matrix
    model.eval()
    all_predictions = []
    with torch.no_grad():
        for X_batch, _ in test_loader:
            outputs = model(X_batch.to(DEVICE)).squeeze(1)
            probabilities = torch.sigmoid(outputs)
            predictions = (probabilities >= 0.5).int()
            all_predictions.extend(predictions.cpu().numpy())
    cm = confusion_matrix(
        y_test_tensor.numpy(),
        all_predictions
    )    
    print("\nCONFUSION MATRIX")
    print("=" * 40)
    print("                 Predicted")
    print("                 Legitimate  Phishing")
    print("Actual Legitimate:", cm[0])
    print("Actual Phishing:  ", cm[1])
    print("\nBest model location:", best_model_path)
if __name__ == "__main__":
    train_model()