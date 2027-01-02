# Reproducible MLOps layer

The repository now includes a minimal execution path that can be run locally or in a container:

1. Generate a synthetic cohort.
2. Train the logistic baseline.
3. Print ROC-AUC and PR-AUC.
4. Run leakage and range checks.
5. Repeat the same process in GitHub Actions.

The Docker image contains only synthetic data and educational code. It is not a clinical deployment and does not expose a prediction service.
