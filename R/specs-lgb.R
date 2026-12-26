# The model and grid shared by the lightgbm scripts. Source it after R/setup.R.

library(bonsai)

lgb_spec <-
  boost_tree(
    trees = 1000,
    tree_depth = tune(),
    min_n = tune(),
    mtry = tune(),
    learn_rate = tune(),
    stop_iter = 10
  ) |>
  set_engine("lightgbm") |>
  set_mode("classification")

lgb_grid <-
  lgb_spec |>
  extract_parameter_set_dials() |>
  update(mtry = mtry(c(1, ncol(myopia_train) - 1))) |>
  grid_space_filling(size = 25)
