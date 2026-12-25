# Tunes the probability threshold for the ridge model chosen from
# R/model-glmnet.R

source("R/setup.R")
source("R/specs-glmnet.R")

mirai::daemons(parallel::detectCores() - 2)

# ------------------------------------------------------------------------------

load("results/myopia_glmnet_res.RData")

glmn_best <- best_ridge(myopia_glmnet_res)

# ------------------------------------------------------------------------------

thresholds <- seq(0.0, 0.40, by = 0.02)[-1]

glmn_tlr <-
  tailor() |>
  adjust_probability_threshold(threshold = tune())

glmn_spec <-
  logistic_reg(penalty = tune(), mixture = !!glmn_best$mixture) |>
  set_engine("glmnet", path_values = !!glmn_path)

# Using a single penalty causes an error. We'll use two and pick the appropriate
# value afterwards
glmn_grid <- crossing(
  penalty = c(0.001, glmn_best$penalty),
  threshold = thresholds
)

myopia_glmnet_threshold_res <-
  workflow(glmn_rec, glmn_spec, glmn_tlr) |>
  tune_grid(
    resamples = myopia_rs,
    grid = glmn_grid,
    metrics = cls_mtr,
    control = ctrl_grid
  )

save_results("myopia_glmnet_threshold_res")

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
