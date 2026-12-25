source("R/setup.R")
library(tabby)

# Each worker loads its own copy of the network, so use fewer of them
mirai::daemons(3)

# ------------------------------------------------------------------------------

icl_spec <- tabular_icl(mode = "classification")

set.seed(820)
myopia_tabicl_res <-
  icl_spec |>
  fit_resamples(
    class ~ .,
    resamples = myopia_rs,
    metrics = cls_mtr,
    control = ctrl_rs
  )

save_results("myopia_tabicl_res")

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
