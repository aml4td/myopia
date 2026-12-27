# Conventions

These rules keep scripts, result files, and object names consistent so the book (`aml4td/website`) can load results predictably and the Makefile can find them. They follow `aml4td/forested_data` and `aml4td/powerlifting_data`.

## Files and objects

| Thing | Pattern | Example |
|---|---|---|
| Model script | `R/model-<key>.R` (hyphens) | `R/model-rbe-cost.R` |
| Model result object | `myopia_<key>_res` (underscores) | `myopia_rbe_cost_res` |
| Workflow-set result | `myopia_<key>_res_set` | `myopia_rbe_sampling_res_set` |
| Model result file | `results/<object name>.RData` | `results/myopia_rbe_cost_res.RData` |
| Demo script | `R/demo-<key>.R` | `R/demo-fda.R` |
| Demo result file | `results/myopia_<key>.RData` | `results/myopia_fda.RData` |
| Comparison script | `R/compare-<key>.R` | `R/compare-plain.R` |
| Comparison result file | `results/myopia_<key>_compare.RData` | `results/myopia_plain_compare.RData` |
| Data | `processed-data/myopia_data.RData` from `R/myopia_data.R` | |

- The key in the script name, with hyphens turned into underscores, is the key in the object and file names.
- A model script saves exactly one object: its `_res` or `_res_set`. Derived objects (`_best`, `_pred`, `_mtr`, ROC curves, cost curves, ...) are computed in the book.
- `myopia_rbe_cost_res` is a tibble with one row per class weight and the tuning results in the `result` column, since each weight needs its own copy of the resamples.
- Always `.RData` (never `.Rdata`). Paths are relative to the repo root. Scripts are run from the repo root.

### Keys

| Group | Keys |
|---|---|
| Plain (no adjustment for the imbalance) | `glmnet`, `mlp`, `lgb`, `rf`, `rbe`, `rbe_threshold`, `tabicl` |
| Sampling and synthesis | `rbe_sampling`, `tabicl_sampling` |
| Cost-sensitive learning | `rbe_cost` |
| Demos | `boundary`, `fda`, `sampled` |
| Comparisons | `plain`, `sampling` |

A new model gets a short, lower-case key that doesn't collide with these. Cost-sensitive versions of a model use a `_cost` suffix.

## Script template

```r
source("R/setup.R")

mirai::daemons(parallel::detectCores() - 2)

# ------------------------------------------------------------------------------

<key>_spec <-
  <model>(...) |>
  set_mode("classification")

set.seed(<seed>)
myopia_<key>_res <-
  <key>_spec |>
  tune_grid(
    class ~ .,
    resamples = myopia_rs,
    grid = 25,
    metrics = cls_mtr,
    control = ctrl_grid
  )

save_results("myopia_<key>_res")

# ------------------------------------------------------------------------------

sessioninfo::session_info()

if (!interactive()) {
  q("no")
}
```

- `R/setup.R` loads tidymodels and the data (`myopia_train`, `myopia_rs`, ...) and defines `cls_mtr`, `ctrl_grid`, `ctrl_rs`, `bare_rec`, and `save_results()`.
- `save_results()` uses xz compression, which `load(url())` can't read. A file that a shinylive app loads from GitHub has to be saved with `save()` and its default compression, as in `R/demo-sampled.R`.
- `R/specs-glmnet.R` and `R/specs-lgb.R` hold the specifications and grids that are used by more than one script. The sampling and cost-sensitive analyses must use the same grids as each other.
- Keep existing seeds when porting. New seeds are random-looking numbers, not "special" values.
- R style: braces on every `if`/`else` branch, no inline conditionals inside another expression, cli for messages. Run `air format R/`.

## Adding a model

1. Pick a key and create `R/model-<key>.R` from the template.
2. Add the key to the right group in the `Makefile`, to `SET_KEYS` if it saves a workflow set, and to `GLMNET_KEYS` or `LGB_KEYS` if it sources a specs file.
3. To include it in a comparison, load it in `R/compare-<key>.R` and add it to the matching `COMPARE_<key>` list in the `Makefile`.
4. Run it (`make results/myopia_<key>_res.RData`) and `make check`, then commit the script and result together.
