from collections import Counter
import numpy as np
from data_preprocessing import load_and_clean_data
from domain_split import create_domain_split
MAX_LENGTH = 128
class CharacterTokenizer:
    def __init__(self, oov_token="<OOV>"):
        self.oov_token = oov_token
        self.word_index = {}
    def fit_on_texts(self, texts):
        counts = Counter()
        first_seen = {}
        for text in texts:
            for char in text:
                if char not in first_seen:
                    first_seen[char] = len(first_seen)
                counts[char] += 1
        sorted_chars = sorted(
            counts,
            key=lambda char: (
                -counts[char],
                first_seen[char]
            )
        )
        self.word_index = {self.oov_token: 1}
        for index, char in enumerate(sorted_chars, start=2):
            self.word_index[char] = index
    def texts_to_sequences(self, texts):
        sequences = []
        for text in texts:
            sequence = [
                self.word_index.get(char, 1)
                for char in text
            ]
            sequences.append(sequence)
        return sequences
def prepare_sequences(X_train, X_test):
    tokenizer_domain = CharacterTokenizer(
        oov_token="<OOV>"
    )
    # Fit only on training URLs
    tokenizer_domain.fit_on_texts(X_train)
    X_train_sequences = tokenizer_domain.texts_to_sequences(
        X_train
    )
    X_test_sequences = tokenizer_domain.texts_to_sequences(
        X_test
    )
    # Post-padding and post-truncation
    X_train_padded = np.zeros(
        (len(X_train_sequences), MAX_LENGTH),
        dtype=np.int32
    )
    X_test_padded = np.zeros(
        (len(X_test_sequences), MAX_LENGTH),
        dtype=np.int32
    )
    for i, sequence in enumerate(X_train_sequences):
        sequence = sequence[:MAX_LENGTH]
        X_train_padded[i, :len(sequence)] = sequence
    for i, sequence in enumerate(X_test_sequences):
        sequence = sequence[:MAX_LENGTH]
        X_test_padded[i, :len(sequence)] = sequence
    print("\nTOKENIZER RESULTS")
    print("=" * 40)
    print(
        "Vocabulary Size:",
        len(tokenizer_domain.word_index) + 1
    )
    print("Maximum Sequence Length:", MAX_LENGTH)
    print("Training Shape:", X_train_padded.shape)
    print("Testing Shape:", X_test_padded.shape)
    return tokenizer_domain, X_train_padded, X_test_padded
if __name__ == "__main__":
    df = load_and_clean_data()
    X_train, X_test, y_train, y_test = create_domain_split(df)
    tokenizer_domain, X_train_padded, X_test_padded = (
        prepare_sequences(X_train, X_test)
    )