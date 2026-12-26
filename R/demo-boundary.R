# TabICL class boundary for two predictors

source("R/setup.R")
library(tabby)

# ------------------------------------------------------------------------------

two_pred_train <-
  myopia_train |>
  select(class, spherical_equivalent_refraction, axial_length)

two_pred_grid <-
  crossing(
    spherical_equivalent_refraction = seq(-1, 5, length.out = 100),
    axial_length = seq(20, 25, length.out = 100)
  )

# ------------------------------------------------------------------------------

set.seed(515)
boundary_fit <-
  tabular_icl(mode = "classification") |>
  fit(class ~ ., data = two_pred_train)

boundary_pred <- augment(boundary_fit, new_data = two_pred_grid)

# Number of myopic children in the training set predicted to be myopic
boundary_capture <-
  boundary_fit |>
  augment(new_data = two_pred_train) |>
  filter(.pred_yes >= 0.5 & class == "yes") |>
  nrow()

boundary_capture

# ------------------------------------------------------------------------------

save_results(
  c("boundary_pred", "boundary_capture"),
  file_stem = "myopia_boundary"
)

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
