from xgboost import XGBClassifier
def create_xgboost_model(scale_pos_weight):
    model = XGBClassifier(
        n_estimators=100,
        max_depth=6,
        learning_rate=0.05,
        tree_method="hist",
        scale_pos_weight=scale_pos_weight,
        eval_metric="aucpr",
        random_state=42,
        n_jobs=4
    )
    return model