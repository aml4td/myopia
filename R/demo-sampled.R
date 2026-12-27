# Data for the book's shinylive app: what the sampling and synthesis methods do
# to two of the predictors, and the resulting TabICL class boundaries. The object
# names are the ones that the app uses.

source("R/setup.R")
library(themis)
library(tabby)

# ------------------------------------------------------------------------------

two_pred_train <-
  myopia_train |>
  select(class, spherical_equivalent_refraction, vitreous_chamber_depth)

# SMOTE, Near Miss, and Tomek use distances between points, so the predictors
# are put in the same units before the sampling step.
two_pred_rec <-
  recipe(class ~ ., data = two_pred_train) |>
  step_normalize(all_numeric_predictors())

# The app shows the predictors in their original units.
undo_normalize <- function(dat, stats) {
  for (pred in unique(stats$terms)) {
    pred_stats <- stats[stats$terms == pred, ]
    pred_mean <- pred_stats$value[pred_stats$statistic == "mean"]
    pred_sd <- pred_stats$value[pred_stats$statistic == "sd"]
    dat[[pred]] <- dat[[pred]] * pred_sd + pred_mean
  }
  dat
}

add_sampling_step <-
  list(
    Downsampled = function(rec) step_downsample(rec, class),
    `SMOTE (default)` = function(rec) step_smote(rec, class),
    # Every other minority-class point is a candidate neighbor, which avoids the
    # tight clusters produced by the default of five neighbors.
    `SMOTE (All NN)` = function(rec) {
      step_smote(rec, class, neighbors = sum(two_pred_train$class == "yes") - 1)
    },
    ROSE = function(rec) step_rose(rec, class, over_ratio = 0.98),
    `Near Miss` = function(rec) step_nearmiss(rec, class),
    Tomek = function(rec) step_tomek(rec, class)
  )

# The themis steps pick their random seed when they are added to the recipe, so
# the seed has to be set before that.
make_sampling_rec <- function(add_step) {
  set.seed(322)
  add_step(two_pred_rec)
}

sampling_recs <- map(add_sampling_step, make_sampling_rec)

# The sampled and synthesized points only exist in the normalized units, so they
# are converted back for the app.
resample_rows <- function(rec) {
  prepped <- prep(rec)

  prepped |>
    bake(new_data = NULL) |>
    undo_normalize(tidy(prepped, number = 1))
}

imbalanced_sampled <-
  c(list(Original = two_pred_train), map(sampling_recs, resample_rows)) |>
  map(~ relocate(.x, class)) |>
  list_rbind(names_to = "Data") |>
  relocate(Data, .after = last_col())

imbalanced_sampled |> count(Data, class)

# ------------------------------------------------------------------------------

ser_rng <- range(two_pred_train$spherical_equivalent_refraction)
vcd_rng <- range(two_pred_train$vitreous_chamber_depth)

two_pred_grid <-
  crossing(
    spherical_equivalent_refraction = seq(
      ser_rng[1],
      ser_rng[2],
      length.out = 100
    ),
    vitreous_chamber_depth = seq(vcd_rng[1], vcd_rng[2], length.out = 100)
  )

# The recipe is part of the workflow, so the training set and the grid are given
# in their original units and the predictions are attached to the grid as-is.
fit_icl <- function(rec) {
  set.seed(515)
  workflow(rec, tabular_icl(mode = "classification")) |>
    fit(two_pred_train)
}

# Number of myopic children in the original training set predicted to be myopic
num_captured <- function(fit) {
  fit |>
    augment(new_data = two_pred_train |> filter(class == "yes")) |>
    filter(.pred_class == "yes") |>
    nrow()
}

all_recs <- c(list(Original = two_pred_rec), sampling_recs)

imbalanced_icl <-
  tibble(Data = names(all_recs), rec = all_recs) |>
  arrange(Data) |>
  mutate(
    fits = map(rec, fit_icl),
    grid = map(fits, ~ augment(.x, new_data = two_pred_grid)),
    num_hits = map_int(fits, num_captured)
  )

imbalanced_grid <-
  imbalanced_icl |>
  select(Data, grid) |>
  unnest(grid) |>
  select(-.pred_class, -.pred_no) |>
  filter(!is.na(.pred_yes)) |>
  relocate(Data, .after = last_col())

imbalanced_hits <- imbalanced_icl$num_hits
names(imbalanced_hits) <- imbalanced_icl$Data

imbalanced_hits

# ------------------------------------------------------------------------------

# The app reads this file with load(url()), which can't read the xz compression
# that save_results() uses, so save it with the default (gzip).
save(
  imbalanced_sampled,
  imbalanced_grid,
  imbalanced_hits,
  file = file.path(results_dir, "myopia_sampled.RData")
)

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
