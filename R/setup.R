# Shared setup for the model, demo, and comparison scripts. Source it from the
# repo root: source("R/setup.R"). Parallel processing (mirai daemons) is
# configured per script, not here.

library(tidymodels)

# ------------------------------------------------------------------------------

tidymodels_prefer()
theme_set(theme_bw())
options(pillar.advice = FALSE, pillar.min_title_chars = Inf)

# ------------------------------------------------------------------------------

# Contains myopia_df, myopia_split, myopia_train, myopia_test, and myopia_rs.
# Every model must use these exact resamples or the comparisons in
# R/compare-*.R are invalid.
load("processed-data/myopia_data.RData")

results_dir <- "results"
dir.create(results_dir, showWarnings = FALSE)

# ------------------------------------------------------------------------------

# Save objects (named as strings) to <results_dir>/<file_stem>.RData. Model
# scripts save one object, so the file is named after it.
save_results <- function(objects, file_stem = objects[[1]]) {
  file <- file.path(results_dir, paste0(file_stem, ".RData"))
  save(list = objects, envir = parent.frame(), file = file, compress = "xz")
  cli::cli_inform("Saved {.file {file}}.")
  invisible(file)
}

# ------------------------------------------------------------------------------

cls_mtr <- metric_set(
  brier_class,
  roc_auc,
  pr_auc,
  kap,
  mn_log_loss,
  accuracy,
  sensitivity,
  specificity
)

ctrl_grid <- control_grid(
  save_pred = TRUE,
  parallel_over = "everything",
  save_workflow = TRUE
)
ctrl_rs <- control_resamples(save_pred = TRUE, save_workflow = TRUE)

# ------------------------------------------------------------------------------

bare_rec <- recipe(class ~ ., data = myopia_train)
