# Tunes the probability threshold for the best RuleFit model from R/model-rbe.R

source("R/setup.R")
source("R/specs-rbe.R")

mirai::daemons(parallel::detectCores() - 2)

# ------------------------------------------------------------------------------

load("results/myopia_rbe_res.RData")
rbe_best <- select_best(myopia_rbe_res, metric = "brier_class")
rbe_best

# ------------------------------------------------------------------------------

thresholds <- seq(0.0, 0.40, by = 0.02)[-1]

rbe_tlr <-
  tailor() |>
  adjust_probability_threshold(threshold = tune())

rbe_spec <-
  rule_fit(
    mtry = !!rbe_best$mtry,
    trees = 50,
    min_n = 5,
    tree_depth = !!rbe_best$tree_depth,
    learn_rate = !!rbe_best$learn_rate,
    penalty = tune()
  ) |>
  set_mode("classification") |>
  set_engine(
    "rule_ensemble",
    method = !!rbe_best$method,
    path_values = !!rbe_path
  )

# Use two penalties and pick the appropriate
# value afterwards
rbe_grid <- crossing(
  penalty = c(rbe_path[1], rbe_best$penalty),
  threshold = thresholds
)

set.seed(820)
myopia_rbe_threshold_res <-
  workflow(class ~ ., rbe_spec, rbe_tlr) |>
  tune_grid(
    resamples = myopia_rs,
    grid = rbe_grid,
    metrics = cls_mtr,
    control = ctrl_grid
  )

save_results("myopia_rbe_threshold_res")

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
