import torch
import torch.nn as nn
class PhishingCNN(nn.Module):
    def __init__(self, vocab_size, embedding_dim=64):
        super(PhishingCNN, self).__init__()
        self.embedding = nn.Embedding(
            num_embeddings=vocab_size,
            embedding_dim=embedding_dim
        )
        self.conv1 = nn.Conv1d(
            in_channels=embedding_dim,
            out_channels=128,
            kernel_size=3
        )
        self.pool = nn.MaxPool1d(kernel_size=2)
        self.conv2 = nn.Conv1d(
            in_channels=128,
            out_channels=64,
            kernel_size=3
        )
        self.global_pool = nn.AdaptiveMaxPool1d(1)
        self.fc1 = nn.Linear(64, 64)
        self.dropout = nn.Dropout(0.5)
        self.fc2 = nn.Linear(64, 1)
        self.relu = nn.ReLU()
    def forward(self, x):
        x = self.embedding(x)
        # (batch, sequence, embedding)
        # to (batch, embedding, sequence)
        x = x.transpose(1, 2)
        x = self.relu(self.conv1(x))
        x = self.pool(x)
        x = self.relu(self.conv2(x))
        x = self.global_pool(x)
        x = x.squeeze(-1)
        x = self.relu(self.fc1(x))
        x = self.dropout(x)
        x = self.fc2(x)
        return x
if __name__ == "__main__":
    vocab_size = 83
    model = PhishingCNN(vocab_size)
    print("PyTorch CNN Architecture")
    print("=" * 40)
    print(model)
    total_params = sum(
        p.numel() for p in model.parameters()
    )
    print("\nTotal Parameters:", total_params)