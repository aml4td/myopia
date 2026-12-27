# Model results for the myopia data (class imbalances).
#
#   make                 # build all missing / out-of-date results (serial)
#   make plain           # one group: plain sampling cost demos
#   make compares        # model comparisons (R/compare-<key>.R)
#   make results/myopia_rf_res.RData   # one model
#   make data            # rebuild processed-data/
#   make env             # install packages from rproj.lock (rig proj sync)
#   make check           # naming / size checks (R/qc_names.R)
#   make packages        # save + print the packages in rproj.lock (R/lock-packages.R)
#   make list            # show keys, scripts, and result files
#
# * Packages come from the rig project library (.rvenv/lib, see rproj.toml).
#   The committed .Renviron points R at it, so R CMD BATCH uses it too.
# * Scripts live in R/ and run from the repo root. Each script's .Rout log is
#   written to results/ (processed-data/ for the data script).
# * A model key maps to R/model-<key with hyphens>.R and
#   results/myopia_<key>_res.RData (or _res_set.RData for the keys in
#   SET_KEYS). Demos map to R/demo-<key>.R and results/myopia_<key>.RData.
#   Comparisons map to R/compare-<key>.R and results/myopia_<key>_compare.RData.
# * Serial on purpose (.NOTPARALLEL): each script starts its own mirai daemons.
# * processed-data/myopia_data.RData depends on R/myopia_data.R, and every result
#   depends on it, so editing that script rebuilds everything. After a cosmetic
#   edit: make --old-file=processed-data/myopia_data.RData
# * After a cosmetic edit to R/setup.R: make --old-file=R/setup.R
# * Each run appends start, end, elapsed time, and exit status to timings.log.
#   When a script fails, the end of its log is printed and added to failures.log.

# The project's R wrapper (from rig proj sync) pins the R version in rproj.toml;
# plain `R` is whatever version is the system default
R_BIN ?= .rvenv/bin/R
RSCRIPT ?= .rvenv/bin/Rscript
R_CMD ?= $(R_BIN) CMD BATCH --no-save --no-restore

# Lines of the .Rout log to show when a script fails
TAIL_LINES ?= 30

RESULTS := results

DATA := processed-data/myopia_data.RData

# Written by R/compare-plain.R along with its comparison
PLAIN_RESULTS := $(RESULTS)/myopia_plain_results.RData

# Written by R/lock-packages.R
PACKAGES := $(RESULTS)/myopia_packages.RData

# ------------------------------------------------------------------------------
# Keys

PLAIN    := glmnet mlp lgb rf rbe rbe_threshold tabicl
SAMPLING := rbe_sampling tabicl_sampling
COST     := rbe_cost
DEMOS    := boundary fda sampled
COMPARES := plain sampling

MODEL_KEYS := $(PLAIN) $(SAMPLING) $(COST)

# Keys whose script saves a workflow set (myopia_<key>_res_set)
SET_KEYS := rbe_sampling tabicl_sampling

# Scripts that source R/specs-glmnet.R or R/specs-lgb.R
GLMNET_KEYS := glmnet
LGB_KEYS    := lgb

# Scripts that source R/specs-rbe.R (R/model-rbe.R has its own specification)
RBE_KEYS    := rbe_threshold rbe_sampling rbe_cost

# Results that use the rbe or tabby packages
RBE_FILES   = $(call model_files,rbe $(RBE_KEYS))
TABBY_FILES = $(call model_files,tabicl tabicl_sampling) $(call demo_files,boundary sampled)

# Models each comparison script loads
COMPARE_plain    := glmnet mlp lgb rf rbe tabicl
COMPARE_sampling := rbe tabicl rbe_sampling tabicl_sampling

script_name = $(subst _,-,$(1))
model_suffix = $(if $(filter $(1),$(SET_KEYS)),res_set,res)
model_file = $(RESULTS)/myopia_$(1)_$(model_suffix).RData
demo_file = $(RESULTS)/myopia_$(1).RData
compare_file = $(RESULTS)/myopia_$(1)_compare.RData
model_files = $(foreach k,$(1),$(call model_file,$(k)))
demo_files = $(foreach k,$(1),$(call demo_file,$(k)))
compare_files = $(foreach k,$(1),$(call compare_file,$(k)))

# ------------------------------------------------------------------------------
# Package versions
#
# versions/<package> has the installed version and commit. It's only rewritten
# when these change, so updating rbe or tabby rebuilds the results that use it.
# Other packages aren't tracked.

TRACKED_PKGS := rbe tabby

version_file = versions/$(1)
update_version = $(shell \
  desc=.rvenv/lib/$(1)/DESCRIPTION; out=versions/$(1); \
  if [ -f $$desc ]; then \
    mkdir -p versions; \
    new=$$(grep -E '^(Version|RemoteSha):' $$desc); \
    if [ "$$new" != "$$(cat $$out 2>/dev/null)" ]; then echo "$$new" > $$out; fi; \
  fi)
$(foreach p,$(TRACKED_PKGS),$(call update_version,$(p)))

# ------------------------------------------------------------------------------
# Running a script

# $(1) = the R script, $(2) = its .Rout log. Only timestamped start/finish
# lines are printed; R's output goes to the .Rout.
STAMP := date "+%Y-%m-%d %H:%M:%S"

define timed_run
@start=$$(date +%s); \
start_dt=$$($(STAMP)); \
echo "$$start_dt starting $(notdir $(1))"; \
mkdir -p $(dir $(2)); \
$(R_CMD) $(1) $(2); \
status=$$?; \
end_dt=$$($(STAMP)); \
elapsed=$$(($$(date +%s) - start)); \
hms=$$(printf '%02d:%02d:%02d' $$((elapsed / 3600)) $$((elapsed % 3600 / 60)) $$((elapsed % 60))); \
printf '%s  %s  %s  exit=%d  %s\n' "$$start_dt" "$$end_dt" "$$hms" $$status "$(1)" >> timings.log; \
if [ $$status -ne 0 ]; then \
  echo "$$end_dt FAILED $(notdir $(1)) after $$hms; last $(TAIL_LINES) lines of $(2):"; \
  tail -n $(TAIL_LINES) $(2) | sed 's/^/  | /'; \
  { echo "=== $$end_dt  $(1)  exit=$$status  log: $(2)"; tail -n $(TAIL_LINES) $(2); echo; } >> failures.log; \
  exit $$status; \
fi; \
echo "$$end_dt finished $(notdir $(1)) in $$hms"
endef

rout = $(RESULTS)/$(notdir $(1:.R=.Rout))
DATA_RUN = $(call timed_run,R/myopia_data.R,processed-data/myopia_data.Rout)

# ------------------------------------------------------------------------------
# Targets

.PHONY: all models plain sampling cost demos compares \
  data env check packages list help

all: models demos compares $(PACKAGES)
models: $(call model_files,$(MODEL_KEYS))

# The plain and sampling groups also build their comparison
plain: $(call model_files,$(PLAIN)) $(call compare_file,plain) $(PLAIN_RESULTS)
sampling: $(call model_files,$(SAMPLING)) $(call compare_file,sampling)
cost: $(call model_files,$(COST))
demos: $(call demo_files,$(DEMOS))
compares: $(call compare_files,$(COMPARES)) $(PLAIN_RESULTS)

data:
	$(DATA_RUN)

$(DATA): R/myopia_data.R
	$(DATA_RUN)

# catboost isn't on CRAN. Its macOS binary fails R's staged-install path check,
# and rig has no way to pass --no-staged-install, so it's installed here rather
# than through rproj.toml (macOS only; only R/model-rbe.R needs it). --inexact
# keeps rig from removing it, since it's not in rproj.lock.
CATBOOST_URL := https://github.com/catboost/catboost/releases/download/v1.2.10/catboost-R-darwin-universal2-1.2.10.tgz
CATBOOST_SHA256 := 92a94161882df6b17ad00df888a65812c77e73f2e7084682870538efca8ed790

# torch downloads libtorch/lantern into its package directory after install.
env:
	rig proj sync --inexact
ifeq ($(shell uname -s),Darwin)
	@if ! $(RSCRIPT) -e 'quit(status = !requireNamespace("catboost", quietly = TRUE))'; then \
	  tmp=$$(mktemp -d); \
	  curl -fsSL -o $$tmp/catboost.tgz $(CATBOOST_URL) && \
	  echo "$(CATBOOST_SHA256)  $$tmp/catboost.tgz" | shasum -a 256 -c - && \
	  $(R_BIN) CMD INSTALL --no-staged-install -l .rvenv/lib $$tmp/catboost.tgz; \
	  status=$$?; rm -rf $$tmp; exit $$status; \
	fi
endif
	$(RSCRIPT) -e 'if (!torch::torch_is_installed()) { torch::install_torch() }'

check:
	$(RSCRIPT) R/qc_names.R

# Saves the full lock_packages() tibble as myopia_packages and the environment
# (OS, R version, ...) as myopia_platform in results/myopia_packages.RData, and
# prints a markdown table of the packages in rproj.toml.
packages:
	@$(RSCRIPT) R/lock-packages.R

$(PACKAGES): R/lock-packages.R rproj.lock rproj.toml
	@$(RSCRIPT) R/lock-packages.R > /dev/null

list:
	@$(foreach k,$(MODEL_KEYS),printf '%-17s R/%-27s %s\n' "$(k)" "model-$(call script_name,$(k)).R" "$(call model_file,$(k))";)
	@$(foreach k,$(DEMOS),printf '%-17s R/%-27s %s\n' "$(k)" "demo-$(call script_name,$(k)).R" "$(call demo_file,$(k))";)
	@$(foreach k,$(COMPARES),printf '%-17s R/%-27s %s\n' "$(k)" "compare-$(call script_name,$(k)).R" "$(call compare_file,$(k))";)

help:
	@sed -n '3,11p' Makefile | sed 's/^# \{0,1\}//'

.NOTPARALLEL:
.DELETE_ON_ERROR:

# One rule per model, demo, and comparison, generated from the key lists
define model_rule
$(call model_file,$(1)): R/model-$(call script_name,$(1)).R R/setup.R $(DATA)
	$$(call timed_run,$$<,$$(call rout,$$<))
endef

define demo_rule
$(call demo_file,$(1)): R/demo-$(call script_name,$(1)).R R/setup.R $(DATA)
	$$(call timed_run,$$<,$$(call rout,$$<))
endef

define compare_rule
$(call compare_file,$(1)): R/compare-$(call script_name,$(1)).R R/setup.R \
  $(call model_files,$(COMPARE_$(1))) $(DATA)
	$$(call timed_run,$$<,$$(call rout,$$<))
endef

$(foreach k,$(MODEL_KEYS),$(eval $(call model_rule,$(k))))
$(foreach k,$(DEMOS),$(eval $(call demo_rule,$(k))))
$(foreach k,$(COMPARES),$(eval $(call compare_rule,$(k))))

# Extra prerequisites
$(call model_files,$(GLMNET_KEYS)): R/specs-glmnet.R
$(call model_files,$(LGB_KEYS)): R/specs-lgb.R
$(call model_files,$(RBE_KEYS)): R/specs-rbe.R
$(RBE_FILES): $(call version_file,rbe)
$(TABBY_FILES): $(call version_file,tabby)

# The threshold is tuned for the candidate chosen from the RuleFit results
$(call model_file,rbe_threshold): $(call model_file,rbe)

# R/compare-plain.R saves this file just before its comparison, so it only needs
# a new time stamp, unless it was deleted
$(PLAIN_RESULTS): $(call compare_file,plain)
	@if [ -f $@ ]; then touch $@; else rm -f $< && $(MAKE) $<; fi
