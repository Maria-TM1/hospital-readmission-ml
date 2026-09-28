# ============================================================================
# Figures for the hospital readmission comparison.
# Reads results/metrics.json and results/test_predictions.csv (from R/analysis.R).
#
# Run:  Rscript R/figures.R      (from the repository root)
# ============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(ggplot2)
  library(yardstick)
  library(jsonlite)
})

m     <- fromJSON("results/metrics.json")
preds <- utils::read.csv("results/test_predictions.csv") |>
  mutate(readmitted = factor(readmitted, levels = c("No", "Yes")))
tbl   <- as_tibble(m$models)

theme_set(theme_minimal(base_size = 12))
navy <- "#0e1a2b"; teal <- "#14b8a6"; amber <- "#f59e0b"; grey <- "#94a3b8"

# 1. Test AUC with bootstrap 95% CI --------------------------------------------
p1 <- tbl |>
  mutate(model = reorder(model, test_auc)) |>
  ggplot(aes(test_auc, model)) +
  geom_vline(xintercept = 0.5, linetype = "dashed", colour = "grey50") +
  geom_errorbar(aes(xmin = auc_low, xmax = auc_high), width = 0.25,
                colour = "grey55", orientation = "y") +
  geom_point(size = 3.2, colour = teal) +
  annotate("text", x = 0.502, y = 0.6, label = "chance", hjust = 0, colour = "grey45", size = 3.5) +
  labs(title = "Test ROC AUC with 95% bootstrap intervals",
       subtitle = "All models land in the same narrow band just above chance",
       x = "ROC AUC (test set, 2,001 patients)", y = NULL)
ggsave("results/auc_comparison.png", p1, width = 8.5, height = 4.8, dpi = 150, bg = "white")

# 2. ROC curves ------------------------------------------------------------------
roc_df <- preds |>
  filter(model != "Majority class") |>
  group_by(model) |>
  roc_curve(readmitted, .pred_Yes, event_level = "second")
p2 <- ggplot(roc_df, aes(1 - specificity, sensitivity, colour = model)) +
  geom_abline(linetype = "dashed", colour = "grey60") +
  geom_path(linewidth = 0.8) +
  coord_equal() +
  labs(title = "ROC curves on the test set", colour = NULL)
ggsave("results/roc_curves.png", p2, width = 8, height = 6.2, dpi = 150, bg = "white")

# 3. The accuracy trap ------------------------------------------------------------
trap <- tbl |>
  filter(model != "Majority class") |>
  transmute(model,
            `Accuracy · threshold 0.5`        = accuracy_0.5,
            `Sensitivity · threshold 0.5`     = sens_0.5,
            `Sensitivity · threshold at 27%`  = sens_thr,
            `Specificity · threshold at 27%`  = spec_thr) |>
  pivot_longer(-model) |>
  mutate(name  = factor(name, levels = c("Accuracy · threshold 0.5", "Sensitivity · threshold 0.5",
                                         "Sensitivity · threshold at 27%", "Specificity · threshold at 27%")),
         model = factor(model, levels = rev(tbl$model[tbl$model != "Majority class"])))

p3 <- ggplot(trap, aes(value, model, fill = name)) +
  geom_col(width = 0.72) +
  geom_text(aes(label = sprintf("%.2f", value)), hjust = -0.15, size = 3.1) +
  facet_wrap(~name, nrow = 1) +
  scale_fill_manual(values = c(navy, amber, teal, grey), guide = "none") +
  scale_x_continuous(limits = c(0, 1.08), breaks = c(0, 0.5, 1)) +
  labs(title = "The accuracy trap",
       subtitle = paste0("At the default 0.5 threshold every model reaches 73% accuracy by predicting 'No' for everyone ",
                         "and detects 0% of readmissions.\nFlagging the 27% highest-risk patients detects 34–54% of them."),
       x = NULL, y = NULL) +
  theme(strip.text = element_text(face = "bold", size = 9.5), panel.spacing = unit(1.2, "lines"))
ggsave("results/accuracy_trap.png", p3, width = 12, height = 4.8, dpi = 150, bg = "white")

cat("Figures saved to results/\n")
