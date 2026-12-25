# Bootstrap intervals for the change in the area under the ROC curve when the
# sampling and synthesis methods are used

source("R/setup.R")
source("R/specs-glmnet.R")

# ------------------------------------------------------------------------------

load("results/myopia_glmnet_res.RData")
load("results/myopia_glmnet_threshold_res.RData")
load("results/myopia_lgb_res.RData")
load("results/myopia_sampling_res_set.RData")

model_labels <- c(
  logistic_reg = "Logistic Regression",
  boost_tree = "Boosted Tree"
)
as_model <- function(x) {
  factor(unname(model_labels[x]), levels = unname(model_labels))
}

# ------------------------------------------------------------------------------
# Out-of-sample predictions without sampling

glmn_best <- best_ridge(myopia_glmnet_res)

# The probability estimates are the same for every threshold, so use one of them
glmn_threshold <-
  myopia_glmnet_threshold_res |>
  collect_metrics(type = "wide") |>
  filter(penalty == glmn_best$penalty & specificity >= 0.8) |>
  slice_max(sensitivity, with_ties = FALSE) |>
  pluck("threshold")

glmn_plain_pred <-
  myopia_glmnet_threshold_res |>
  collect_predictions(summarize = TRUE) |>
  filter(penalty == glmn_best$penalty & threshold == glmn_threshold) |>
  select(.row, plain = .pred_yes) |>
  mutate(model = as_model("logistic_reg"))

lgb_plain_pred <-
  myopia_lgb_res |>
  collect_predictions(
    parameters = select_best(myopia_lgb_res, metric = "brier_class"),
    summarize = TRUE
  ) |>
  select(.row, plain = .pred_yes) |>
  mutate(model = as_model("boost_tree"))

plain_pred <- bind_rows(glmn_plain_pred, lgb_plain_pred)

# ------------------------------------------------------------------------------
# Out-of-sample predictions for the best candidate of each sampling method

best_sampling <-
  myopia_sampling_res_set |>
  collect_metrics() |>
  filter(.metric == "roc_auc") |>
  mutate(
    model = as_model(model),
    sampling = sub("_.*", "", wflow_id)
  ) |>
  slice_max(mean, by = c(sampling, model), with_ties = FALSE) |>
  select(wflow_id, .config, model, sampling, roc_auc = mean)

best_sampling

best_predictions <- function(wflow_id, .config, model, sampling, ...) {
  myopia_sampling_res_set |>
    extract_workflow_set_result(id = wflow_id) |>
    collect_predictions(summarize = TRUE) |>
    filter(.config == !!.config) |>
    select(class, .pred_yes, .row) |>
    mutate(model = !!model, sampling = !!sampling)
}

plain_sampling_pred <-
  best_sampling |>
  pmap(best_predictions) |>
  list_rbind() |>
  pivot_wider(
    id_cols = c(class, .row, model),
    names_from = sampling,
    values_from = .pred_yes
  ) |>
  full_join(plain_pred, by = c(".row", "model"))

# ------------------------------------------------------------------------------

# Differences are (plain - sampling): positive values mean that the AUC was
# higher *without* sampling.
sampling_roc_auc <- function(split) {
  methods <- c("Downsample", "SMOTE", "ROSE", "Near Miss")
  dat <- analysis(split)
  plain_roc <- roc_auc_vec(dat$class, dat$plain)
  sampling_roc <- map_dbl(methods, ~ roc_auc_vec(dat$class, dat[[.x]]))
  tibble(term = methods, estimate = plain_roc - sampling_roc)
}

bootstrap_model <- function(label) {
  set.seed(518)
  plain_sampling_pred |>
    filter(model == label) |>
    bootstraps(times = 2000) |>
    mutate(stats = map(splits, sampling_roc_auc)) |>
    int_pctl(stats, alpha = 0.1) |>
    mutate(model = factor(label, levels = unname(model_labels)))
}

sampling_roc_reps <-
  unname(model_labels) |>
  map(bootstrap_model) |>
  list_rbind()

sampling_roc_reps

# ------------------------------------------------------------------------------

save_results(
  c("sampling_roc_reps", "best_sampling"),
  file_stem = "myopia_sampling_compare"
)

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
