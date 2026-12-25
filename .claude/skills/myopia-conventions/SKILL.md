---
name: myopia-conventions
description: Rules for adding or changing model, demo, and comparison scripts in the myopia repo (naming, Makefile, checks). Use when creating or editing R/model-*.R, R/demo-*.R, R/compare-*.R, R/setup.R, R/specs-*.R, the Makefile, or anything in results/.
---

# Myopia results conventions

The full rules are in `CONVENTIONS.md` at the repo root. Read it before writing code; this file only lists the steps.

## Adding a model

1. Pick a short lower-case key that isn't in the key list in `CONVENTIONS.md` (cost-sensitive variants: `<key>_cost`).
2. Create `R/model-<key with hyphens>.R` from the template in `CONVENTIONS.md`:
   - `source("R/setup.R")` first; don't reload data or redefine `cls_mtr`.
   - Save exactly one object, `myopia_<key>_res` (or `_res_set` for a workflow set), with `save_results()`.
3. Add the key to the right group in the `Makefile` (and to `SET_KEYS`, `GLMNET_KEYS`, or `LGB_KEYS` if they apply).
4. Ask before running it (`make results/myopia_<key>_res.RData`). Read its log, `results/model-<key>.Rout`, then run `make check` and fix any errors.

## Editing existing scripts

- Keep seeds and their position relative to `tune_grid()`, so results stay reproducible.
- Don't change the seeds or resampling in `R/myopia_data.R`: every model must use the same resamples.
- A change to `R/specs-glmnet.R` or `R/specs-lgb.R` affects several results; `make` rebuilds all of them.

## R style

Braces on every `if`/`else` branch, no inline conditionals inside another expression, cli for messages, `.RData` extension, root-relative paths. Run `air format R/` and `make check` before finishing.
