source("R/setup.R")
source("R/specs-glmnet.R")

mirai::daemons(parallel::detectCores() - 2)

# ------------------------------------------------------------------------------

glmn_spec <-
  logistic_reg(penalty = tune(), mixture = tune()) |>
  set_engine("glmnet", path_values = !!glmn_path)

glmn_grid <- crossing(mixture = round((0:3) / 3, 2), penalty = glmn_path)

myopia_glmnet_res <-
  workflow(glmn_rec, glmn_spec) |>
  tune_grid(
    resamples = myopia_rs,
    grid = glmn_grid,
    metrics = cls_mtr,
    control = ctrl_grid
  )

save_results("myopia_glmnet_res")

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
