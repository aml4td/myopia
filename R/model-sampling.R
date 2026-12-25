# Rebalances the analysis sets by downsampling, SMOTE, ROSE, or Near Miss before
# fitting ridge logistic regression and boosted tree models

source("R/setup.R")
source("R/specs-glmnet.R")
source("R/specs-lgb.R")
library(themis)

mirai::daemons(parallel::detectCores() - 2)

# ------------------------------------------------------------------------------
# Recipes for boosting: only change the rows

# The themis steps pick their random seed when they are added to the recipe, so
# set one here to make the results reproducible.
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
# Recipes for logistic regression: change the rows, then add interactions

down_glmn_rec <-
  down_rec |>
  step_interact(~ all_predictors():all_predictors()) |>
  step_normalize(all_numeric_predictors())

smote_glmn_rec <-
  smote_rec |>
  step_zv(all_predictors()) |>
  step_interact(~ all_predictors():all_predictors())

rose_glmn_rec <-
  rose_rec |>
  step_zv(all_predictors()) |>
  step_interact(~ all_predictors():all_predictors())

nm_glmn_rec <-
  nm_rec |>
  step_zv(all_predictors()) |>
  step_interact(~ all_predictors():all_predictors())

# ------------------------------------------------------------------------------

glmn_set <-
  workflow_set(
    preproc = list(
      Downsample = down_glmn_rec,
      SMOTE = smote_glmn_rec,
      ROSE = rose_glmn_rec,
      `Near Miss` = nm_glmn_rec
    ),
    models = list(glmn = glmn_ridge_spec)
  ) |>
  option_add(grid = glmn_ridge_grid)

lgb_set <-
  workflow_set(
    preproc = list(
      Downsample = down_rec,
      SMOTE = smote_rec,
      ROSE = rose_rec,
      `Near Miss` = nm_rec
    ),
    models = list(lgb = lgb_spec)
  ) |>
  option_add(grid = lgb_grid)

myopia_sampling_res_set <-
  bind_rows(glmn_set, lgb_set) |>
  workflow_map(
    resamples = myopia_rs,
    metrics = cls_mtr,
    control = ctrl_grid,
    seed = 837,
    verbose = TRUE
  )

save_results("myopia_sampling_res_set")

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
