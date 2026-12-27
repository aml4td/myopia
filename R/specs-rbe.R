# The RuleFit model and grid shared by the scripts that adjust for the imbalance.
# Source it after R/setup.R.
#

library(rbe)

rbe_path <- penalty(c(-5, -1)) |> value_seq(10)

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
  set_engine("rule_ensemble", method = tune(), path_values = !!rbe_path)

rbe_grid <-
  rbe_spec |>
  extract_parameter_set_dials() |>
  update(tree_depth = tree_depth(c(1, 6))) |>
  grid_hybrid(
    reg_parameters = c(penalty),
    reg_levels = 10,
    sfd_size = 20
  )
