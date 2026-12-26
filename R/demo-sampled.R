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

two_pred_rec <- recipe(class ~ ., data = two_pred_train)

add_sampling_step <-
  list(
    Downsampled = function(rec) step_downsample(rec, class),
    SMOTE = function(rec) step_smote(rec, class),
    ROSE = function(rec) step_rose(rec, class, over_ratio = 0.98),
    `Near Miss` = function(rec) step_nearmiss(rec, class),
    Tomek = function(rec) step_tomek(rec, class)
  )

# The themis steps pick their random seed when they are added to the recipe, so
# the seed has to be set before that.
resample_rows <- function(add_step) {
  set.seed(322)
  two_pred_rec |>
    add_step() |>
    prep() |>
    bake(new_data = NULL)
}

imbalanced_sampled <-
  c(list(Original = two_pred_train), map(add_sampling_step, resample_rows)) |>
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

fit_icl <- function(dat) {
  set.seed(515)
  workflow(
    class ~ spherical_equivalent_refraction + vitreous_chamber_depth,
    tabular_icl(mode = "classification")
  ) |>
    fit(dat)
}

# Number of myopic children in the original training set predicted to be myopic
num_captured <- function(fit) {
  fit |>
    augment(new_data = two_pred_train |> filter(class == "yes")) |>
    filter(.pred_class == "yes") |>
    nrow()
}

imbalanced_icl <-
  imbalanced_sampled |>
  group_nest(Data) |>
  mutate(
    fits = map(data, fit_icl),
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
