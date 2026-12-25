# Cost-sensitive boosting: the class weight is a tuning parameter

source("R/setup.R")
source("R/specs-lgb.R")

mirai::daemons(parallel::detectCores() - 2)

# ------------------------------------------------------------------------------

lgb_cost_spec <-
  lgb_spec |>
  set_engine("lightgbm", scale_pos_weight = tune())

# lightgbm treats the second class ("no") as the positive class, so values below
# one give the myopic children more weight: their relative weight is
# 1 / scale_pos_weight.
lgb_cost_grid <-
  lgb_grid |>
  crossing(scale_pos_weight = 2^(-10:0))

set.seed(820)
myopia_lgb_cost_res <-
  workflow(class ~ ., lgb_cost_spec) |>
  tune_grid(
    resamples = myopia_rs,
    grid = lgb_cost_grid,
    metrics = cls_mtr,
    control = ctrl_grid
  )

save_results("myopia_lgb_cost_res")

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
