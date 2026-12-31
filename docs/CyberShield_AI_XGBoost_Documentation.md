# CyberShield AI --- XGBoost Transaction Fraud Detection

## 1. Module overview

This module is the transaction-fraud detection component of
**CyberShield AI -- Banking Phishing Detection and Transaction Fraud
Detection**.

It uses the PaySim mobile-money transaction dataset and an XGBoost
binary classifier to estimate whether a transaction is potentially
fraudulent.

The model is a research and academic project component. It is **not
connected to a real bank**, does not access bank accounts, and must not
be used to automatically block real transactions.

## 2. Dataset

**Dataset:** PaySim\
**Raw file:**
`datasets/transactions/raw/PS_20174392719_1491204439457_log.csv`

The full dataset inspection identified:

-   Total transactions: 6,362,620
-   Normal transactions (`isFraud = 0`): 6,354,407
-   Fraudulent transactions (`isFraud = 1`): 8,213
-   Fraud proportion: approximately 0.129%

The project created a smaller sample because of local memory
constraints.

**Sample file:**
`datasets/transactions/processed/transaction_sample.csv`

  Class       Meaning     Sample records
  ----------- --------- ----------------
  0           Normal              99,866
  1           Fraud                  131
  **Total**                   **99,997**

The sample preserves approximately the original class imbalance. The
sample is not a balanced dataset.

## 3. Input features and preprocessing

The preprocessing pipeline:

1.  Loads the selected PaySim columns.
2.  Removes rows containing missing values.
3.  Engineers two balance-change features.
4.  Separates the target (`isFraud`) from the input features.
5.  One-hot encodes the transaction type.

The following columns are used as model inputs:

  Feature                        Description
  ------------------------------ --------------------------------------
  `step`                         Simulation time step
  `amount`                       Transaction amount
  `oldbalanceOrg`                Sender balance before transaction
  `newbalanceOrig`               Sender balance after transaction
  `oldbalanceDest`               Recipient balance before transaction
  `newbalanceDest`               Recipient balance after transaction
  `origin_balance_change`        `oldbalanceOrg - newbalanceOrig`
  `destination_balance_change`   `newbalanceDest - oldbalanceDest`
  `type_CASH_IN`                 One-hot transaction type
  `type_CASH_OUT`                One-hot transaction type
  `type_DEBIT`                   One-hot transaction type
  `type_PAYMENT`                 One-hot transaction type
  `type_TRANSFER`                One-hot transaction type

The target column is `isFraud`.

The columns `nameOrig` and `nameDest` are identifiers and are not used
as model features. `isFlaggedFraud` is also excluded because it is an
existing flag and could introduce information leakage.

## 4. Train/test split and class imbalance

The sample is divided using a stratified train/test split:

-   Test size: 20%
-   Random state: 42
-   Training records: 79,997
-   Testing records: 20,000
-   Fraud cases in the test set: 26

Because fraud cases are rare, the model uses XGBoost's
`scale_pos_weight`, calculated from the training data:

`scale_pos_weight = number of normal training records / number of fraud training records`

Observed value: **760.8762**.

Stratification preserves approximately the same class proportion in both
partitions.

## 5. XGBoost configuration

The model is created in `src/transactions/xgboost_model.py` with these
settings:

  Parameter                                      Value
  -------------------- -------------------------------
  `n_estimators`                                   100
  `max_depth`                                        6
  `learning_rate`                                 0.05
  `tree_method`                                 `hist`
  `scale_pos_weight`     Calculated from training data
  `eval_metric`                                `aucpr`
  `random_state`                                    42
  `n_jobs`                                           4

The model is trained using the training partition and evaluated on the
held-out test partition.

## 6. Evaluation results

Observed results from the 99,997-record sample at the default prediction
threshold of 0.5:

  Metric                                  Result
  ---------------------------- -----------------
  Fraud precision                0.3077 (30.77%)
  Fraud recall                   0.9231 (92.31%)
  Fraud F1-score                          0.4615
  PR-AUC / Average Precision              0.9148
  ROC-AUC                                 0.9993
  Test records                            20,000
  Fraud cases in test set                     26

Confusion matrix (rows = actual class; columns = predicted class):

                    Predicted normal   Predicted fraud
  --------------- ------------------ -----------------
  Actual normal          19,920 (TN)           54 (FP)
  Actual fraud                2 (FN)           24 (TP)

The model detected 24 of the 26 fraud cases in this test partition,
while incorrectly flagging 54 normal transactions.

**Interpretation:** Accuracy is not a sufficient metric for this highly
imbalanced problem. Precision, recall, F1-score, PR-AUC, and the
confusion matrix are more informative. The observed recall is high, but
the precision indicates that many flagged transactions are not fraud.

## 7. Threshold analysis

The predicted fraud scores were evaluated at several classification
thresholds.

    Threshold   Precision   Recall   F1-score   TP    FP   FN       TN
  ----------- ----------- -------- ---------- ---- ----- ---- --------
          0.1      0.1289   0.9615     0.2273   25   169    1   19,805
          0.2      0.1894   0.9615     0.3165   25   107    1   19,867
          0.3      0.2475   0.9615     0.3937   25    76    1   19,898
          0.4      0.2857   0.9231     0.4364   24    60    2   19,914
          0.5      0.3077   0.9231     0.4615   24    54    2   19,920

A lower threshold detects more fraud cases in this test set but also
increases false positives. A threshold of 0.5 produced the highest
F1-score among the five tested thresholds. Threshold 0.3 detected one
additional fraud case, at the cost of 22 additional false positives
compared with 0.5.

No threshold is declared production-optimal. The final choice requires a
larger and more representative validation set and a clear cost trade-off
between missed fraud and false alerts.

## 8. Feature importance

The feature-importance output from the trained XGBoost model was:

  Feature                          Importance
  ------------------------------ ------------
  `origin_balance_change`            0.597270
  `step`                             0.090096
  `amount`                           0.073333
  `type_PAYMENT`                     0.051325
  `newbalanceDest`                   0.047063
  `newbalanceOrig`                   0.042521
  `destination_balance_change`       0.029223
  `type_TRANSFER`                    0.027138
  `type_CASH_OUT`                    0.023292
  `oldbalanceOrg`                    0.010955
  `oldbalanceDest`                   0.007785
  `type_CASH_IN`                     0.000000
  `type_DEBIT`                       0.000000

`origin_balance_change` has the largest reported importance in this
model. Feature importance describes how the fitted model used features;
it does not establish causation or prove that a feature is universally
predictive. Zero importance means no importance was assigned to that
feature by this fitted model's reported importance measure.

## 9. Prediction test

The saved model was loaded in `src/transactions/predict.py` and tested
with a manually constructed synthetic transaction.

Observed output:

-   Fraud score: 0.0036
-   Predicted result at threshold 0.5: Normal transaction

This verifies that the saved model can be loaded and used to produce a
prediction. The input was synthetic, not a real banking transaction. The
score should not be interpreted as a calibrated real-world fraud
probability.

## 10. Saved model and project files

The trained model is saved at:

`models/transactions/xgboost_fraud_model.json`

The preserved baseline copy is:

`models/transactions/xgboost_fraud_baseline.json`

Relevant source files:

-   `src/transactions/preprocessing.py` --- data loading and
    preprocessing
-   `src/transactions/sample_data.py` --- creation of the sampled
    dataset
-   `src/transactions/xgboost_model.py` --- XGBoost model configuration
-   `src/transactions/train.py` --- training, evaluation, threshold
    analysis, and model saving
-   `src/transactions/feature_importance.py` --- feature-importance
    report
-   `src/transactions/predict.py` --- synthetic single-transaction
    prediction test
-   `src/transactions/evaluate_saved_model.py` --- evaluation of the
    saved model on the recreated held-out test split

Run scripts from the project root with the virtual environment
activated:

``` powershell
python src/transactions/train.py
python src/transactions/feature_importance.py
python src/transactions/predict.py
python src/transactions/evaluate_saved_model.py
```

Running `train.py` trains the model again and overwrites
`xgboost_fraud_model.json`. The separate baseline file should be
preserved.

## 11. Limitations and remaining validation

The current results are preliminary, not final evidence of real-world
performance.

1.  **Small fraud test count:** The test partition contains only 26
    fraud cases. A change of one or two predictions materially changes
    the reported fraud metrics.
2.  **Sample-size limitation:** Training and evaluation were performed
    on a 99,997-record sample, not the complete 6.36-million-record
    dataset.
3.  **Synthetic dataset:** PaySim is a simulated mobile-money dataset.
    Results may not transfer to real banking environments.
4.  **Validation design:** The current random stratified split is not a
    temporal or external validation. Future evaluation should use a
    suitable time-based or independent test set where possible.
5.  **Threshold selection:** Thresholds were compared on the test set
    for exploration. A final threshold should be selected using a
    separate validation set, then evaluated once on an untouched test
    set.
6.  **Probability calibration:** Predicted scores have not been
    calibrated or validated as real-world probabilities.
7.  **Feature analysis:** Feature importance is model-specific and does
    not prove causation.

### Recommended future work

-   Perform larger-sample or full-dataset validation when adequate
    memory and compute resources are available.
-   Use a separate validation set for threshold selection.
-   Report precision-recall curves and inspect false-positive and
    false-negative examples.
-   Consider time-based evaluation to test performance on later
    transactions.
-   Document the final selected threshold and its operational
    trade-offs.
-   Do not present the model as production-ready without independent
    validation.

## 12. Conclusion

The XGBoost transaction-fraud module has completed its initial
implementation: preprocessing, feature engineering, model training,
evaluation, threshold comparison, feature-importance analysis, model
saving, and prediction-pipeline testing.

On the current sampled test set, the model achieved 92.31% fraud recall
and 30.77% fraud precision at threshold 0.5. These results are promising
for an academic prototype but remain preliminary because the test set
contains only 26 fraud cases and the data is simulated.

The module should be described as an **initial academic prototype**,
pending larger and more representative validation.
