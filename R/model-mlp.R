source("R/setup.R")

mirai::daemons(parallel::detectCores() - 2)

# ------------------------------------------------------------------------------

mlp_rec <-
  bare_rec |>
  step_dummy(all_factor_predictors(), one_hot = TRUE) |>
  step_zv(all_predictors()) |>
  step_normalize(all_predictors())

mlp_spec <-
  mlp(
    hidden_units = tune(),
    penalty = tune(),
    learn_rate = tune(),
    epochs = 20,
    activation = "relu"
  ) |>
  set_engine(
    "brulee",
    stop_iter = 5,
    optimizer = "SGD",
    verbose = FALSE,
    batch_size = tune(),
    momentum = tune()
  ) |>
  set_mode("classification")

mlp_wflow <- workflow(mlp_rec, mlp_spec)

mlp_param <-
  mlp_wflow |>
  extract_parameter_set_dials() |>
  update(
    momentum = momentum(c(0.8, 0.99)),
    hidden_units = hidden_units(c(2, 50)),
    penalty = penalty(c(-10, -1)),
    learn_rate = learn_rate(c(-4, -1))
  )

set.seed(820)
myopia_mlp_res <-
  mlp_wflow |>
  tune_grid(
    resamples = myopia_rs,
    grid = 5,
    param_info = mlp_param,
    metrics = cls_mtr,
    control = ctrl_grid
  )

save_results("myopia_mlp_res")

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
