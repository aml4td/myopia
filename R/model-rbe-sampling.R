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
  step_smote(class)

rose_rec <-
  bare_rec |>
  step_rose(class)

nm_rec <-
  bare_rec |>
  step_nearmiss(class)

# ------------------------------------------------------------------------------

myopia_rbe_sampling_res_set <-
  workflow_set(
    preproc = list(
      Downsample = down_rec,
      SMOTE = smote_rec,
      ROSE = rose_rec,
      `Near Miss` = nm_rec
    ),
    models = list(rbe = rbe_spec)
  ) |>
  option_add(grid = rbe_grid) |>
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
