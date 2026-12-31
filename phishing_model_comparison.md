# CyberShield AI — Phishing Detection Model Comparison

## Dataset and Evaluation
- Dataset: LegitPhish Dataset
- Evaluation method: Domain-based train/test split
- Training URLs: 80,687
- Testing URLs: 20,172
- Domain overlap: 0
- Phishing class: 1
- Legitimate class: 0

## Model 1 — CNN (PyTorch)

| Metric | Result |
|---|---:|
| Precision | 0.9913 |
| Recall | 0.9995 |
| F1-score | 0.9954 |
| PR-AUC | 1.0000 |
| ROC-AUC | 0.9999 |

Confusion Matrix:
```text
[[7364, 112],
 [   6, 12690]]
```

## Model 2 — Logistic Regression

| Metric | Result |
|---|---:|
| Precision | 0.9917 |
| Recall | 0.9960 |
| F1-score | 0.9938 |
| PR-AUC | 0.9999 |
| ROC-AUC | 0.9999 |

Confusion Matrix:
```text
[[7370, 106],
 [  51, 12645]]
```

## Next
- KNN experiment
- Decision Tree
- Random Forest
- Final model comparison and evaluation
## Model 3 — K-Nearest Neighbors (KNN)

### Configuration
- Character TF-IDF features: 20,000
- Dimensionality reduction: Truncated SVD
- Reduced dimensions: 100
- K neighbors: 5
- Distance metric: Cosine
- Neighbor weights: Distance

### Evaluation Results

| Metric | Result |
|---|---:|
| Precision | 0.9975 |
| Recall | 0.9868 |
| F1-score | 0.9921 |
| PR-AUC | 0.9959 |
| ROC-AUC | 0.9949 |

Confusion Matrix:

```text
[[7444,   32],
 [ 168, 12528]]
```

Saved files:
- `models/phishing/knn_model.joblib`
- `models/phishing/knn_vectorizer.joblib`
- `models/phishing/knn_svd.joblib`
