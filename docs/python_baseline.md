# Python baseline

The file python/baseline_logistic.py provides an interpretable reference model:

- median imputation inside a scikit-learn pipeline;
- standardisation of numeric predictors;
- logistic regression with class weighting;
- stratified train/test split;
- ROC-AUC and precision-recall AUC.

It is a teaching baseline, not a clinically validated model. The R analysis remains the main multi-model comparison.
