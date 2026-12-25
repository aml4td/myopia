source("R/setup.R")

mirai::daemons(parallel::detectCores() - 2)

# ------------------------------------------------------------------------------

rf_spec <-
  rand_forest(
    trees = 2000,
    min_n = tune(),
    mtry = tune()
  ) |>
  set_mode("classification")

set.seed(820)
myopia_rf_res <-
  workflow(class ~ ., rf_spec) |>
  tune_grid(
    resamples = myopia_rs,
    grid = 25,
    metrics = cls_mtr,
    control = ctrl_grid
  )

save_results("myopia_rf_res")

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
