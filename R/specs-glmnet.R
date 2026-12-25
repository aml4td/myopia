# The recipe, model, and grid shared by the penalized logistic regression
# scripts. Source it after R/setup.R.

glmn_rec <-
  bare_rec |>
  step_interact(~ all_predictors():all_predictors()) |>
  step_normalize(all_numeric_predictors())

glmn_path <- 10^seq(-4, -0.6, by = 0.2)

# ------------------------------------------------------------------------------
# Pure ridge models, used by the scripts that adjust for the imbalance

glmn_ridge_spec <-
  logistic_reg(penalty = tune(), mixture = 0) |>
  set_engine("glmnet", path_values = !!glmn_path)

glmn_ridge_grid <- tibble(penalty = glmn_path)

# ------------------------------------------------------------------------------

# The numerically best candidate in myopia_glmnet_res can have interactions
# without their main effects, so the book uses the best candidate that has no
# lasso penalty.
best_ridge <- function(res) {
  res |>
    show_best(metric = "brier_class", n = 50) |>
    filter(mixture < 0.1) |>
    slice_min(mean) |>
    select(mixture, penalty, .config)
}
