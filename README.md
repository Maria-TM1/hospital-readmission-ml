# Hospital Readmission · An Honest Model Comparison

**Nine models, one clean protocol: how much can 30-day hospital readmission really be predicted, and does model complexity help?**
Master's in Artificial Intelligence · UDIT · Mathematics & Statistics applied to AI · 2026

![R](https://img.shields.io/badge/R-4.6-276DC3?logo=r&logoColor=white)
![tidymodels](https://img.shields.io/badge/tidymodels-recipes%20%C2%B7%20tune-1F65A6)
![Statistics](https://img.shields.io/badge/Bootstrap%20CI%20%C2%B7%20permutation-475569)

> 🇪🇸 **Resumen:** comparación honesta de 9 modelos (regresión logística, Lasso, árbol, random forest, XGBoost, KNN, SVM, red neuronal) para predecir el reingreso hospitalario a 30 días, con el mismo protocolo de validación para todos. Ningún modelo complejo mejora de forma significativa a una regresión logística simple: el conjunto de datos tiene poca señal predictiva, y así se demuestra con bootstrap e intervalos de confianza.

---

## The question

A synthetic hospital dataset (10,000 admissions, 27.1% readmitted within 30 days) with age, admission type, diagnosis category, prior admissions, time in hospital, lab procedures, medication count, comorbidity, discharge disposition and insurance type. Does a complex model beat a simple one? Is there real signal at all?

## Protocol

- **Split:** stratified 80/20 (7,999 train / 2,001 test), test set touched once.
- **Tuning:** 5-fold stratified cross-validation on the training set, grid or regular search per model.
- **Same recipe everywhere:** median imputation, dummy encoding, zero-variance filter, normalisation — fitted inside every fold, never on the full data.
- **Primary metric:** ROC AUC, explicitly computed against `readmitted = "Yes"` as the positive class.
- **Uncertainty:** 2,000 stratified bootstrap resamples of the test set → 95% confidence intervals.
- `days_to_readmission` was dropped: it is only known *after* a readmission happens, so keeping it would leak the outcome.

## Result: every model lands in the same narrow band

| Model | CV AUC | Test AUC | 95% CI |
|---|---:|---:|---:|
| **Lasso logistic** | 0.568 | **0.592** | 0.565 – 0.620 |
| Logistic regression | 0.557 | 0.589 | 0.560 – 0.617 |
| XGBoost | 0.573 | 0.585 | 0.557 – 0.612 |
| Decision tree | 0.566 | 0.584 | 0.559 – 0.608 |
| Random forest | 0.566 | 0.580 | 0.553 – 0.608 |
| Neural network | 0.556 | 0.580 | 0.553 – 0.609 |
| SVM (RBF) | 0.532 | 0.538 | 0.511 – 0.566 |
| KNN | 0.538 | 0.529 | 0.502 – 0.558 |
| Majority-class baseline | 0.500 | 0.500 | — |

<p align="center">
  <img src="results/auc_comparison.png" width="85%" alt="Test ROC AUC with 95% bootstrap intervals">
</p>

**Does the best model (Lasso) really beat plain logistic regression?** Paired bootstrap on the test set: ΔAUC = +0.003, 95% CI **[−0.010, +0.016]** — the interval crosses zero. No, not detectably. Every tree- and kernel-based model tried here adds complexity without adding predictive power on this dataset.

<p align="center">
  <img src="results/roc_curves.png" width="70%" alt="ROC curves on the test set">
</p>

## The accuracy trap

At the standard 0.5 probability threshold, **every single model reaches 73% accuracy — and detects 0% of readmissions.** With this class imbalance (27% positive), "always predict No" already scores 73% accuracy; accuracy alone hides complete failure on the class that matters.

Moving the threshold to flag the top 27% highest-risk patients (matching the readmission rate) is far more informative: sensitivity ranges from 28% (SVM) to 54% (decision tree), at the cost of specificity.

<p align="center">
  <img src="results/accuracy_trap.png" width="95%" alt="Accuracy vs sensitivity at two thresholds">
</p>

## A classic bug, shown deliberately

Computing AUC against the *wrong* factor level (`event_level = "first"` instead of `"second"`) turns the logistic regression's AUC from **0.589 into 0.411** — an AUC below 0.5, which is impossible to interpret as "the model is bad": it means the positive class was mislabelled in the calculation, not that the model is worse than chance. Always state, and check, which class AUC is computed against.

## Takeaways

1. **Model complexity is not a substitute for signal.** Nine algorithms, one plateau around AUC 0.55–0.59.
2. **A confidence interval, not a single point estimate, decides whether "better" is real.**
3. **Accuracy under class imbalance can be meaningless** — report sensitivity/specificity at a clinically meaningful threshold.
4. **Watch the positive-class convention** in every AUC calculation.

## Reproduce

```r
install.packages(c("tidymodels", "ranger", "kernlab", "xgboost", "kknn", "glmnet", "ggplot2", "jsonlite"))
```
```bash
Rscript R/analysis.R   # trains and tunes all 9 models, writes results/metrics.json
Rscript R/figures.R    # builds the figures in results/
```

The dataset is course material and is not published.

---

**María Tocado Murillo** · Applied AI & Data Scientist · [LinkedIn](https://www.linkedin.com/in/mar%C3%ADa-tocado-murillo/) · [GitHub](https://github.com/Maria-TM1)

© 2026 María Tocado Murillo. All rights reserved — see [LICENSE](LICENSE).
