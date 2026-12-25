source("R/setup.R")
source("R/specs-lgb.R")

mirai::daemons(parallel::detectCores() - 2)

# ------------------------------------------------------------------------------

set.seed(820)
myopia_lgb_res <-
  workflow(class ~ ., lgb_spec) |>
  tune_grid(
    resamples = myopia_rs,
    grid = lgb_grid,
    metrics = cls_mtr,
    control = ctrl_grid
  )

save_results("myopia_lgb_res")

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
