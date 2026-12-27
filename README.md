# myopia

This repository contains the analyses of the myopia data in the class imbalance chapter of [_Applied Machine Learning for Tabular Data_](https://aml4td.org/). These files are consumed by the [main book repo](https://github.com/aml4td/website/).

The data are from the myopia study described in Section 1.6.6 of Hosmer, Lemeshow, and Sturdivant (2013), _Applied Logistic Regression_, and come from the [aplore3](https://cran.r-project.org/package=aplore3) package. The outcome is whether a child became nearsighted during follow-up.

These analyses are created using pinned versions of R, R packages, and torch via [rig](https://rig.r-lib.org/), and their compilation is configured to run via a Makefile.

To get started:

1. [Install rig](https://rig.r-lib.org/install.html) (version >= 0.11.0). If `rig --version` shows an older version, check `which -a rig` for a second copy.
2. Open a terminal and run `make env`. This sets up the required software.
3. `make env` installs catboost only on macOS. On other systems, [install it yourself](https://catboost.ai/docs/en/installation/r-installation-binary-installation) before building the `rbe` model.
4. In the same terminal, use `make [target]` where the target is the analysis that you want to create.

## List of make targets

| Command | What it does |
|---|---|
| `make` | Builds everything that is missing or out of date: models, demos, and comparisons. |
| `make models` | Builds all of the models, without the comparisons. |
| `make plain` | Builds the models that make no adjustment for the imbalance, and their comparison. |
| `make sampling` | Builds the models that use downsampling, SMOTE, ROSE, and Near Miss, and their comparison to the plain models. |
| `make cost` | Builds the cost-sensitive models. |
| `make demos` | Builds the two-predictor examples. |
| `make compares` | Builds all of the model comparisons, plus any models they need. |
| `make results/<file>.RData` | Builds one result, such as `make results/myopia_rf_res.RData`. Use `make list` to find the file name. |

### Setup and helper commands

| Command | What it does |
|---|---|
| `make env` | Installs the R packages used by the project. |
| `make data` | Recreates the data file in `processed-data/`. |
| `make check` | Checks that scripts and result files follow the project's naming and size rules. It does not run any models. |
| `make packages` | Saves and prints the package versions used by the project. |
| `make list` | Lists each model, demo, and comparison with its script and result file. |
| `make help` | Prints a short reminder of the main commands. |

Scripts run one at a time. Each one's log is written to `results/` as a `.Rout` file and its run time is added to `timings.log`. If a script fails, the end of its log is printed and added to the gitignored `failures.log`. `make -k` keeps going after a failure.

### TabICL weights

The TabICL model needs a one-time download of its weights, and `make` can't ask for permission to do that. If you haven't used the model on your computer before, start R in the top folder of this repository and run:

```r
brulee:::tab_icl_download_weights(task = "classification")
```

## Analyses

| Script | Contents |
|---|---|
| `R/model-glmnet.R` | Penalized logistic regression with all two-way interactions |
| `R/model-mlp.R` | Single-layer neural network |
| `R/model-lgb.R` | Boosted trees (lightgbm) |
| `R/model-rf.R` | Random forest |
| `R/model-rbe.R` | RuleFit (rule-based ensembles via the rbe package), using xgboost, lightgbm, or catboost to make the rules |
| `R/model-rbe-threshold.R` | The best RuleFit model, tuned over the probability threshold |
| `R/model-rbe-sampling.R` | RuleFit (rules from xgboost, lightgbm, or catboost) with four sampling and synthesis methods |
| `R/model-tabicl-sampling.R` | TabICL with four sampling and synthesis methods |
| `R/model-rbe-cost.R` | RuleFit (rules from xgboost, lightgbm, or catboost) with class weights from 1 to 16 |
| `R/model-tabicl.R` | TabICL |
| `R/demo-boundary.R` | TabICL class boundary for two predictors |
| `R/demo-fda.R` | Flexible discriminant class boundaries for two predictors, with and without class weights |
| `R/demo-sampled.R` | Data for the book's shinylive app: sampling methods and TabICL class boundaries for two predictors |
| `R/compare-plain.R` | Bayesian comparison of the plain models' Brier scores |
| `R/compare-sampling.R` | Bootstrap intervals for the change in ROC AUC due to sampling |

## Repository layout

| Path | Contents |
|---|---|
| `R/myopia_data.R` | Data split and resamples → `processed-data/myopia_data.RData` |
| `R/setup.R` | Sourced by every model, demo, and comparison script: packages, data, metrics, `save_results()` |
| `R/specs-glmnet.R`, `R/specs-lgb.R`, `R/specs-rbe.R` | Specifications and grids shared by several scripts |
| `R/model-<key>.R` | One analysis each → `results/myopia_<key>_res.RData` (or `_res_set`) |
| `R/demo-<key>.R` | Non-model outputs used in the book → `results/myopia_<key>.RData` |
| `R/compare-<key>.R` | Model comparisons → `results/myopia_<key>_compare.RData` |
| `R/qc_names.R` | Naming and file-size checks |
| `R/lock-packages.R` | `lock_packages()`: the packages in `rproj.lock` as a data frame; `make packages` prints a table |
| `processed-data/` | Data used by all scripts |
| `results/` | Results, plus each script's `.Rout` log |
| `timings.log` | Run times appended by `make` |
| `rproj.toml`, `rproj.lock`, `.Renviron`, `.rvenvlib/` | rig project: dependencies, pinned versions, library setup |

Naming rules, the script template, and how to add a model are in [CONVENTIONS.md](CONVENTIONS.md).

## Adding packages

rig reads dependencies only from `rproj.toml`; it doesn't scan the scripts. Add a package with `rig proj add`, which updates `rproj.toml` and `rproj.lock` and installs it:

```sh
rig proj add --no-sync kernlab            # CRAN
rig proj add --no-sync tidymodels/tabby   # GitHub; add @ref for a branch, tag, or commit
rig proj remove kernlab
```

Use `rig proj add --no-sync`, then `make env`. Without `--no-sync`, `rig proj add` syncs the library and removes catboost (it isn't in the lock file); `make env` puts it back.

Commit `rproj.toml` and `rproj.lock` together. `rproj.lock` keeps every version it has pinned until asked to change:

```sh
rig proj lock -P tabby          # re-resolve some packages (new branch commits, newer CRAN versions)
rig proj lock --upgrade         # re-resolve everything
make env                        # install what changed
```

Results made before an update used the old versions; rerun the affected models if that matters.
