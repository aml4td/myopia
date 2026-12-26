source("R/setup.R")
library(rbe)

mirai::daemons(parallel::detectCores() - 2)

# ------------------------------------------------------------------------------

# ------------------------------------------------------------------------------

# default penalty parameter candidates
penalties <- penalty(c(-5, -1)) |> value_seq(10)

rbe_spec <-
  rule_fit(
    mtry = tune(),
    trees = 50,
    min_n = 5,
    tree_depth = tune(),
    learn_rate = tune(),
    penalty = tune()
  ) |>
  set_mode("classification") |>
  set_engine("rule_ensemble", method = tune(), path_values = !!penalties)

rbe_param <-
  rbe_spec |>
  extract_parameter_set_dials() |>
  update(tree_depth = tree_depth(c(1, 6)))

rbe_grid <-
  rbe_param |>
  filter(id != "method") |>
  grid_hybrid(
    reg_parameters = c(penalty),
    reg_levels = 10,
    sfd_size = 20
  ) |>
  crossing(method = values_boosting_method)

set.seed(820)
myopia_rbe_res <-
  rbe_spec |>
  tune_grid(
    class ~ .,
    resamples = myopia_rs,
    grid = rbe_grid,
    param_info = rbe_param,
    metrics = cls_mtr,
    control = control_grid(
      save_pred = TRUE,
      save_workflow = TRUE,
      parallel_over = "everything"
    )
  )

save_results("myopia_rbe_res")

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
