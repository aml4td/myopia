# Flexible discriminant analysis class boundaries for two predictors, with and
# without case weights. TabICL is used for the other boundary demos, but it can't
# use case weights.

source("R/setup.R")
library(discrim)

# ------------------------------------------------------------------------------

two_pred_train <-
  myopia_train |>
  select(class, spherical_equivalent_refraction, axial_length)

two_pred_grid <-
  crossing(
    spherical_equivalent_refraction = seq(-1, 5, length.out = 100),
    axial_length = seq(20, 25, length.out = 100)
  )

fda_spec <- discrim_flexible(prod_degree = 2)

# Number of myopic children in the training set predicted to be myopic
num_captured <- function(fit) {
  fit |>
    augment(new_data = two_pred_train) |>
    filter(.pred_yes >= 0.5 & class == "yes") |>
    nrow()
}

# ------------------------------------------------------------------------------

fda_plain_fit <- fit(fda_spec, class ~ ., data = two_pred_train)
fda_plain_pred <- augment(fda_plain_fit, new_data = two_pred_grid)
fda_plain_capture <- num_captured(fda_plain_fit)

# ------------------------------------------------------------------------------
# Myopic children have 15-fold more weight

row_weights <- rep(1.0, nrow(two_pred_train))
row_weights[two_pred_train$class == "yes"] <- 15.0

fda_cost_fit <-
  workflow(class ~ ., fda_spec) |>
  add_case_weights(cls_wts) |>
  fit(
    data = two_pred_train |>
      mutate(cls_wts = importance_weights(row_weights))
  )
fda_cost_pred <- augment(fda_cost_fit, new_data = two_pred_grid)
fda_cost_capture <- num_captured(fda_cost_fit)

c(plain = fda_plain_capture, cost = fda_cost_capture)

# ------------------------------------------------------------------------------

save_results(
  c(
    "fda_plain_pred",
    "fda_plain_capture",
    "fda_cost_pred",
    "fda_cost_capture"
  ),
  file_stem = "myopia_fda"
)

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
