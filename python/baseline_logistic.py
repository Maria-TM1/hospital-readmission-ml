"""Train an interpretable baseline on the synthetic cohort."""
# Deterministic smoke-test baseline; metrics are printed for CI verification.
from pathlib import Path
import sys
import pandas as pd
from sklearn.compose import ColumnTransformer
from sklearn.impute import SimpleImputer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import average_precision_score, roc_auc_score
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data" / "synthetic_admissions.csv"

def main() -> None:
    if not DATA.exists():
        sys.exit("Run data/generate_synthetic.py first.")
    frame = pd.read_csv(DATA)
    target = "second_visit_30d"
    X = frame.drop(columns=[target, "admission_id"])
    y = frame[target]
    numeric = list(X.columns)
    preprocessor = ColumnTransformer([
        ("numeric", Pipeline([
            ("imputer", SimpleImputer(strategy="median")),
            ("scale", StandardScaler()),
        ]), numeric)
    ])
    model = Pipeline([
        ("preprocess", preprocessor),
        ("classifier", LogisticRegression(max_iter=1000, class_weight="balanced")),
    ])
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, stratify=y, random_state=2026
    )
    model.fit(X_train, y_train)
    probabilities = model.predict_proba(X_test)[:, 1]
    print(f"ROC-AUC: {roc_auc_score(y_test, probabilities):.3f}")
    print(f"PR-AUC: {average_precision_score(y_test, probabilities):.3f}")

if __name__ == "__main__":
    main()
