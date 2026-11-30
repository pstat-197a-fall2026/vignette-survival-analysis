# Replication script for "Survival Analysis: Predicting Customer Churn"
#
# Running this one file reproduces every result and figure in the vignette,
# start to finish, from the raw Kaggle data.
#
# How to run:
#   1. Open vignette-survival-analysis.Rproj in RStudio so the working
#      directory is the project root (all file paths are relative to it).
#   2. Install the packages once:
#      install.packages(c("survival", "survminer", "dplyr", "readr", "ggplot2"))
#   3. Run this script:  source("scripts/vignette-script.R")
#
# Each step below runs one of the annotated scripts in scripts/. Open that
# script to see the line-by-line explanation of what it does.
#
# Each script runs in its own fresh environment (local = new.env(...)), so
# objects with the same name in two scripts (e.g. telco, churn_cox) can't
# overwrite each other. Every script reads the cleaned data from
# data/processed/telco_clean.rds, which Step 1 creates.
#
# echo = TRUE prints each line of code with its output as it runs, so the
# console shows the same results discussed in the vignette.

# Stop with a clear message if this isn't run from the project root.
if (!file.exists("data/raw/WA_Fn-UseC_-Telco-Customer-Churn.csv")) {
  stop("Run this script from the project root ",
       "(open vignette-survival-analysis.Rproj first).")
}

# Helper: run one script in its own environment, with a banner in the console.
run_step <- function(step, title, file) {
  cat("\n\n==========", step, ":", title, "==========\n\n")
  source(file.path("scripts", file),
         local = new.env(parent = globalenv()),
         echo = TRUE, max.deparse.length = Inf)
}

# ----- Step 1: Clean the data -----
# Reads the raw CSV, drops the 11 customers with tenure 0, creates the
# event indicator (1 = cancelled, 0 = censored), sets factor reference
# levels, and saves data/processed/telco_clean.rds.
run_step(1, "Data cleaning", "data_cleaning.R")

# ----- Step 2: Kaplan-Meier curves -----
# Overall survival curve and curves by contract, internet service, payment
# method and senior status. Saves figure/fig-km-*.png.
run_step(2, "Kaplan-Meier curves", "kaplan-meier.R")

# ----- Step 3: Log-rank tests -----
# Tests whether the Kaplan-Meier curves from Step 2 differ significantly,
# including pairwise comparisons with a Bonferroni correction.
run_step(3, "Log-rank tests", "Log-rank-test.R")

# ----- Step 4: Cox proportional hazards regression -----
# Fits the Cox model, reports hazard ratios and the C-index, and draws the
# hazard ratio plot.
run_step(4, "Cox regression", "cox_regression.R")

# ----- Step 5: Checking assumptions and predicting churn time -----
# Checks the proportional hazards assumption, fits the model stratified by
# contract, predicts survival curves for example customers and evaluates
# predictions on a held-out test set. Saves figure/fig-cox-*.png.
run_step(5, "Cox assumptions and prediction", "Cox-assumptions-prediction.R")

cat("\n\nDone. All results reproduced; figures are in figure/.\n")
sessionInfo()   # records package versions, for reproducibility