# Creates the data split and resamples used by every other script (via
# R/setup.R). Run from the repo root with `make data`.
#
# The data are from the myopia study in Section 1.6.6 of Hosmer, Lemeshow, and
# Sturdivant (2013), Applied Logistic Regression, via the aplore3 package.

library(tidymodels)

# ------------------------------------------------------------------------------

tidymodels_prefer()
options(pillar.advice = FALSE, pillar.min_title_chars = Inf)

# ------------------------------------------------------------------------------

data(myopia, package = "aplore3")

myopia_df <-
  myopia |>
  as_tibble() |>
  select(-id) |>
  rename(
    year = studyyear,
    class = myopic,
    female = gender,
    spherical_equivalent_refraction = spheq,
    axial_length = al,
    anterior_chamber_depth = acd,
    lens_thickness = lt,
    vitreous_chamber_depth = vcd,
    hours_sports = sporthr,
    hours_reading = readhr,
    hours_gaming = comphr,
    hours_studying = studyhr,
    hours_tv = tvhr,
    near_work_activities = diopterhr,
    mother_myopic = mommy,
    father_myopic = dadmy
  ) |>
  mutate(
    class = factor(tolower(class), levels = c("yes", "no")),
    female = as.numeric(female == "Female"),
    mother_myopic = as.numeric(mother_myopic == "Yes"),
    father_myopic = as.numeric(father_myopic == "Yes")
  ) |>
  relocate(class)

# ------------------------------------------------------------------------------
# Do not change these seeds: the split and resamples are the ones in the book.

set.seed(3571)
myopia_split <- initial_split(myopia_df, strata = class)
myopia_train <- training(myopia_split)
myopia_test <- testing(myopia_split)

set.seed(538)
myopia_rs <- vfold_cv(myopia_train, repeats = 5)

myopia_split
myopia_rs

myopia_train |> count(class)
myopia_test |> count(class)

# ------------------------------------------------------------------------------

save(
  myopia_df,
  myopia_split,
  myopia_train,
  myopia_test,
  myopia_rs,
  file = "processed-data/myopia_data.RData",
  compress = "xz"
)

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
