# Model card: readmission within 30 days

## Intended use

Educational and research project for comparing classification algorithms on synthetic hospital-admission data. It is not a clinical decision-support system and must not be used to prioritize or deny care.

## Target

Binary outcome: whether a patient has a second emergency/hospital visit within 30 days after an index admission.

## Data

The project uses synthetic/course data. No real patient records, identifiers, clinical notes or protected health information are included.

## Evaluation

- stratified train/test split;
- cross-validation only on the training set;
- ROC-AUC and precision-recall metrics;
- sensitivity and specificity at explicit thresholds;
- bootstrap confidence intervals;
- calibration and error analysis;
- leakage checks.

## Limitations

Performance on synthetic or course data does not estimate performance in a real hospital. Results may change with prevalence, coding practices, patient mix, access to care and measurement quality. A model score is not a diagnosis and cannot establish causality.

## Responsible interpretation

The project demonstrates why calibration, subgroup analysis, uncertainty and clinical governance are required before real-world use.
