# Cost-sensitive ridge logistic regression: one set of tuning results for each
# weight given to the myopic children. The result is a tibble with columns
# `class_weight` and `result` (the tune_grid() results).

source("R/setup.R")
source("R/specs-glmnet.R")

mirai::daemons(parallel::detectCores() - 2)

# ------------------------------------------------------------------------------

tune_weighted <- function(class_weight) {
  row_weights <- rep(1.0, nrow(myopia_train))
  row_weights[myopia_train$class == "yes"] <- class_weight

  weighted_train <-
    myopia_train |>
    mutate(cls_wts = importance_weights(row_weights))

  # Same seed as R/myopia_data.R, so these are the same folds as myopia_rs
  set.seed(538)
  weighted_rs <- vfold_cv(weighted_train, repeats = 5)

  workflow(class ~ ., glmn_ridge_spec) |>
    add_case_weights(cls_wts) |>
    tune_grid(
      resamples = weighted_rs,
      grid = glmn_ridge_grid,
      metrics = cls_mtr,
      control = ctrl_grid
    )
}

myopia_glmnet_cost_res <-
  tibble(class_weight = 2^seq(0, 4, by = 0.5)) |>
  mutate(result = map(class_weight, tune_weighted))

save_results("myopia_glmnet_cost_res")

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
