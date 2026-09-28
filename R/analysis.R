# ============================================================================
# Hospital readmission within 30 days — an honest model comparison
#
# Question: how much can we predict 30-day readmission from admission data,
# and does model complexity help?
#
# Protocol
#   - Stratified 80/20 train/test split (seed 2026); the test set is used once.
#   - 5-fold stratified cross-validation on the training set for tuning.
#   - Same preprocessing recipe for every model (fitted inside each fold).
#   - Primary metric: ROC AUC with the positive class explicitly set to "Yes".
#   - Uncertainty: 2,000 stratified bootstrap resamples of the test set.
#
# Run:  Rscript R/analysis.R && Rscript R/figures.R      (from the repository root)
# ============================================================================

suppressPackageStartupMessages({
  library(tidymodels)
  library(jsonlite)
})
# (tidymodels_prefer() omitted: it depends on a package blocked by Windows Smart App Control on this machine)
set.seed(2026)

dir.create("results", showWarnings = FALSE)

# ---------------------------------------------------------------- data
raw <- utils::read.csv("data/readmission_dataset.csv", stringsAsFactors = FALSE) |> as_tibble()

df <- raw |>
  select(-patient_id,
         -days_to_readmission) |>           # only known after readmission -> leakage
  mutate(
    readmitted = factor(if_else(readmitted_within_30days == 1, "Yes", "No"),
                        levels = c("No", "Yes")),
    across(c(gender, admission_type, primary_diagnosis_code,
             discharge_disposition, insurance_type), as.factor),
    hospital_id     = factor(hospital_id),
    has_comorbidity = factor(has_comorbidity)
  ) |>
  select(-readmitted_within_30days)

prevalence <- mean(df$readmitted == "Yes")
cat(sprintf("Rows: %d | predictors: %d | readmission rate: %.1f%%\n",
            nrow(df), ncol(df) - 1, 100 * prevalence))

split <- initial_split(df, prop = 0.8, strata = readmitted)
train <- training(split)
test  <- testing(split)
folds <- vfold_cv(train, v = 5, strata = readmitted)

# ---------------------------------------------------------------- recipe
rec <- recipe(readmitted ~ ., data = train) |>
  step_impute_median(all_numeric_predictors()) |>      # num_lab_procedures, num_medications
  step_dummy(all_nominal_predictors()) |>
  step_zv(all_predictors()) |>
  step_normalize(all_numeric_predictors())

# ---------------------------------------------------------------- models
models <- list(
  "Majority class"      = null_model() |> set_engine("parsnip") |> set_mode("classification"),
  "Logistic regression" = logistic_reg() |> set_engine("glm"),
  "Lasso logistic"      = logistic_reg(penalty = tune(), mixture = 1) |> set_engine("glmnet"),
  "Decision tree"       = decision_tree(cost_complexity = tune(), tree_depth = tune()) |>
                            set_engine("rpart") |> set_mode("classification"),
  "Random forest"       = rand_forest(mtry = tune(), min_n = tune(), trees = 500) |>
                            set_engine("ranger") |> set_mode("classification"),
  "XGBoost"             = boost_tree(trees = 300, tree_depth = tune(), learn_rate = tune(),
                                     min_n = tune()) |>
                            set_engine("xgboost") |> set_mode("classification"),
  "KNN"                 = nearest_neighbor(neighbors = tune(), weight_func = "rectangular") |>
                            set_engine("kknn") |> set_mode("classification"),
  "SVM (RBF)"           = svm_rbf(cost = tune(), rbf_sigma = tune()) |>
                            set_engine("kernlab") |> set_mode("classification"),
  "Neural network"      = mlp(hidden_units = tune(), penalty = tune(), epochs = 200) |>
                            set_engine("nnet", MaxNWts = 5000) |> set_mode("classification")
)

grids <- list(
  "Lasso logistic" = grid_regular(penalty(range = c(-4, -1)), levels = 10),
  "Decision tree"  = grid_regular(cost_complexity(range = c(-4, -1)), tree_depth(range = c(2, 10)), levels = 4),
  "Random forest"  = grid_regular(mtry(range = c(2, 12)), min_n(range = c(5, 50)), levels = 3),
  "XGBoost"        = grid_regular(tree_depth(range = c(2, 6)), learn_rate(range = c(-2.5, -1)),
                                  min_n(range = c(5, 40)), levels = 3),
  "KNN"            = tibble(neighbors = c(15, 31, 51, 101, 151)),
  "SVM (RBF)"      = grid_regular(cost(range = c(-2, 2)), rbf_sigma(range = c(-3, -1)), levels = 3),
  "Neural network" = grid_regular(hidden_units(range = c(2, 10)), penalty(range = c(-3, 0)), levels = 3)
)

metrics_cv <- metric_set(roc_auc)   # event_level set explicitly below
ctrl <- control_grid(save_pred = FALSE, verbose = FALSE)

results <- list()
test_preds <- list()

for (name in names(models)) {
  t0 <- Sys.time()
  wf <- workflow() |> add_recipe(rec) |> add_model(models[[name]])

  if (name %in% names(grids)) {
    tuned <- tune_grid(wf, resamples = folds, grid = grids[[name]],
                       metrics = metrics_cv, control = ctrl)
    best  <- select_best(tuned, metric = "roc_auc")
    cv_auc <- show_best(tuned, metric = "roc_auc", n = 1)$mean
    wf <- finalize_workflow(wf, best)
    best_params <- best |> select(-.config) |> as.list()
  } else {
    cv <- fit_resamples(wf, resamples = folds, metrics = metrics_cv)
    cv_auc <- collect_metrics(cv)$mean
    best_params <- list()
  }

  fitted <- fit(wf, data = train)
  pred <- predict(fitted, test, type = "prob") |>
    bind_cols(predict(fitted, test)) |>
    bind_cols(test |> select(readmitted))
  test_preds[[name]] <- pred

  results[[name]] <- list(
    cv_auc      = cv_auc,
    best_params = best_params,
    seconds     = round(as.numeric(difftime(Sys.time(), t0, units = "secs")))
  )
  cat(sprintf("%-20s CV AUC = %.3f  (%ss)\n", name, cv_auc, results[[name]]$seconds))
}

# ---------------------------------------------------------------- test evaluation
auc_yes <- function(p) roc_auc_vec(p$readmitted, p$.pred_Yes, event_level = "second")

boot_ci <- function(p, B = 2000) {
  pos <- which(p$readmitted == "Yes"); neg <- which(p$readmitted == "No")
  vals <- replicate(B, {
    idx <- c(sample(pos, replace = TRUE), sample(neg, replace = TRUE))
    auc_yes(p[idx, ])
  })
  unname(quantile(vals, c(0.025, 0.975)))
}

summary_tbl <- purrr::imap_dfr(test_preds, function(p, name) {
  # Threshold chosen as the training prevalence, so every model flags ~27% of patients
  thr <- quantile(p$.pred_Yes, 1 - prevalence, names = FALSE)
  cls_thr <- factor(if_else(p$.pred_Yes >= thr, "Yes", "No"), levels = c("No", "Yes"))
  ci <- if (name == "Majority class") c(0.5, 0.5) else boot_ci(p)
  tibble(
    model        = name,
    cv_auc       = results[[name]]$cv_auc,
    test_auc     = auc_yes(p),
    auc_low      = ci[1],
    auc_high     = ci[2],
    accuracy_0.5 = accuracy_vec(p$readmitted, p$.pred_class),
    sens_0.5     = sens_vec(p$readmitted, p$.pred_class, event_level = "second"),
    bal_acc_thr  = bal_accuracy_vec(p$readmitted, cls_thr, event_level = "second"),
    sens_thr     = sens_vec(p$readmitted, cls_thr, event_level = "second"),
    spec_thr     = spec_vec(p$readmitted, cls_thr, event_level = "second"),
    brier        = mean((p$.pred_Yes - (p$readmitted == "Yes"))^2)
  )
}) |> arrange(desc(test_auc))

print(summary_tbl, width = Inf)

# The classic bug: using the wrong probability column / event level flips the AUC
lr <- test_preds[["Logistic regression"]]
flipped <- roc_auc_vec(lr$readmitted, lr$.pred_Yes, event_level = "first")

# Does the best model beat plain logistic regression? Paired bootstrap on the test set
best_name <- summary_tbl$model[summary_tbl$model != "Majority class"][1]
pb <- test_preds[[best_name]]
diffs <- replicate(2000, {
  idx <- sample(nrow(lr), replace = TRUE)
  auc_yes(pb[idx, ]) - auc_yes(lr[idx, ])
})

write_json(list(
  n_rows = nrow(df), n_train = nrow(train), n_test = nrow(test),
  readmission_rate = prevalence,
  models = summary_tbl,
  tuning = results,
  flipped_event_level_auc_logistic = flipped,
  best_vs_logistic = list(best = best_name,
                          auc_diff = mean(diffs),
                          ci = unname(quantile(diffs, c(0.025, 0.975))))
), "results/metrics.json", auto_unbox = TRUE, pretty = TRUE, digits = 4)

# ---------------------------------------------------------------- save test predictions (used by R/figures.R)
purrr::imap_dfr(test_preds, ~ mutate(.x, model = .y)) |>
  select(model, readmitted, .pred_Yes, .pred_class) |>
  utils::write.csv("results/test_predictions.csv", row.names = FALSE)

cat("\nDone. Best model:", best_name, "\n")
