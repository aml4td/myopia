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
  step_smote(class)

rose_rec <-
  bare_rec |>
  step_rose(class)

nm_rec <-
  bare_rec |>
  step_nearmiss(class)

# ------------------------------------------------------------------------------

myopia_tabicl_sampling_res_set <-
  workflow_set(
    preproc = list(
      Downsample = down_rec,
      SMOTE = smote_rec,
      ROSE = rose_rec,
      `Near Miss` = nm_rec
    ),
    models = list(tabicl = tabular_icl(mode = "classification"))
  ) |>
  workflow_map(
    "fit_resamples",
    resamples = myopia_rs,
    metrics = cls_mtr,
    control = ctrl_rs,
    seed = 837,
    verbose = TRUE
  )

save_results("myopia_tabicl_sampling_res_set")

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
