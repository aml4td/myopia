# Rebalances the analysis sets by downsampling, SMOTE, ROSE, or Near Miss before
# fitting RuleFit models

source("R/setup.R")
source("R/specs-rbe.R")
library(themis)

mirai::daemons(parallel::detectCores() - 2)

# ------------------------------------------------------------------------------

# R/model-rbe-sampling.R and R/model-tabicl-sampling.R use the same recipes. The
# themis steps pick their random seed when they are added to the recipe.
set.seed(29417)
down_rec <-
  bare_rec |>
  step_downsample(class)

smote_rec <-
  bare_rec |>
  step_zv(all_predictors()) |>
  step_normalize(all_numeric_predictors()) |>
  step_smote(class, neighbors = tune())

rose_rec <-
  bare_rec |>
  step_rose(class)

nm_rec <-
  bare_rec |>
  step_zv(all_predictors()) |>
  step_normalize(all_numeric_predictors()) |>
  step_nearmiss(class, neighbors = tune())

# ------------------------------------------------------------------------------

rbe_sampling_set <-
  workflow_set(
    preproc = list(
      Downsample = down_rec,
      SMOTE = smote_rec,
      ROSE = rose_rec,
      `Near Miss` = nm_rec
    ),
    models = list(rbe = rbe_spec)
  )

# rbe_grid has no column for the number of neighbors, so SMOTE and Near Miss
# get their own grids, made with the same settings as rbe_grid.
smote_param <-
  rbe_sampling_set |>
  extract_parameter_set_dials("SMOTE_rbe") |>
  update(tree_depth = tree_depth(c(1, 6)), neighbors = neighbors(c(2, 40)))

nm_param <-
  rbe_sampling_set |>
  extract_parameter_set_dials("Near Miss_rbe") |>
  update(tree_depth = tree_depth(c(1, 6)), neighbors = neighbors(c(2, 40)))

smote_grid <-
  smote_param |>
  grid_hybrid(
    reg_parameters = c(penalty),
    reg_levels = 10,
    sfd_size = 20
  )

nm_grid <-
  nm_param |>
  grid_hybrid(
    reg_parameters = c(penalty),
    reg_levels = 10,
    sfd_size = 20
  )

myopia_rbe_sampling_res_set <-
  rbe_sampling_set |>
  option_add(grid = rbe_grid) |>
  option_add(param_info = smote_param, grid = smote_grid, id = "SMOTE_rbe") |>
  option_add(param_info = nm_param, grid = nm_grid, id = "Near Miss_rbe") |>
  workflow_map(
    resamples = myopia_rs,
    metrics = cls_mtr,
    control = ctrl_grid,
    seed = 837,
    verbose = TRUE
  )

save_results("myopia_rbe_sampling_res_set")

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
