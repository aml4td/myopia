# Rebalances the analysis sets by downsampling, SMOTE, ROSE, or Near Miss before
# predicting with TabICL

source("R/setup.R")
library(tabby)
library(themis)

# Each worker loads its own copy of the network, so use fewer of them
mirai::daemons(3)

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

tabicl_sampling_set <-
  workflow_set(
    preproc = list(
      Downsample = down_rec,
      SMOTE = smote_rec,
      ROSE = rose_rec,
      `Near Miss` = nm_rec
    ),
    models = list(tabicl = tabular_icl(mode = "classification"))
  )

# TabICL has no tuning parameters, so the number of neighbors is the only one and
# only SMOTE and Near Miss have it. The range is the same as in
# R/model-rbe-sampling.R. workflow_map() resamples the other two methods without
# a grid.
neighbors_param <- parameters(neighbors(c(2, 40)))
neighbors_grid <- grid_regular(neighbors_param, levels = 10)

myopia_tabicl_sampling_res_set <-
  tabicl_sampling_set |>
  option_add(
    param_info = neighbors_param,
    grid = neighbors_grid,
    id = "SMOTE_tabicl"
  ) |>
  option_add(
    param_info = neighbors_param,
    grid = neighbors_grid,
    id = "Near Miss_tabicl"
  ) |>
  workflow_map(
    resamples = myopia_rs,
    metrics = cls_mtr,
    control = ctrl_grid,
    seed = 837,
    verbose = TRUE
  )

save_results("myopia_tabicl_sampling_res_set")

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
