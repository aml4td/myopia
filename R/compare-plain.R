# Compares the models that don't adjust for the imbalance

source("R/setup.R")
library(tidyposterior)

# ------------------------------------------------------------------------------

load("results/myopia_glmnet_res.RData")
load("results/myopia_mlp_res.RData")
load("results/myopia_lgb_res.RData")
load("results/myopia_rf_res.RData")
load("results/myopia_rbe_res.RData")
load("results/myopia_tabicl_res.RData")

# The book uses the best ridge model and not the numerically best candidate (see
# best_ridge() in R/specs-glmnet.R), so only keep the results without a lasso
# penalty.
ridge_only <- function(x) {
  map(x, ~ filter(.x, mixture == 0))
}

# Assign the columns, since mutate() would drop the tune_results class
ridge_res <- myopia_glmnet_res
ridge_res$.metrics <- ridge_only(ridge_res$.metrics)
ridge_res$.predictions <- ridge_only(ridge_res$.predictions)

myopia_plain_results <-
  as_workflow_set(
    `Logistic Regression (glmnet)` = ridge_res,
    MLP = myopia_mlp_res,
    Boosting = myopia_lgb_res,
    TabICL = myopia_tabicl_res,
    `Random Forest` = myopia_rf_res,
    RuleFit = myopia_rbe_res
  )

save_results("myopia_plain_results")

# ------------------------------------------------------------------------------

set.seed(64182)
plain_compare_res <-
  myopia_plain_results |>
  perf_mod(
    metric = "brier_class",
    refresh = 0,
    iter = 2000,
    cores = 5,
    chains = 5
  ) |>
  compare_to_leader()

plain_compare_res

save_results("plain_compare_res", file_stem = "myopia_plain_compare")

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
