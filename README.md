# vignette-survival-analysis

Vignette on survival analysis of customer churn using Kaplan-Meier curves, the log-rank test and Cox proportional hazards models in R, with telecom customer data.

## Contributors

- Abigaile Co
- Isaac Luna
- Khoi Huynh
- Pranavi Gandikota

## Vignette Abstract

Finish later

## Repository Contents

```         
vignette-survial-analysis
|-- data
|   |-- raw
|       |-- WA_Fn-UseC_-Telco-Customer-Churn.csv
|   |-- processed
|       |-- telco_clean.rds
|
|-- figure
|   |-- fig-km-contract.png
|   |-- fig-km-internet.png
|   |-- fig-km-overall.png
|   |-- fig-km-payment.png
|   |-- fig-km-senior.png
|
|-- scripts
|   |-- cox_regression.R
|   |-- data_cleaning.R
|   |-- kaplan-meier.R
|   |-- Log-rank-test.R
|
|-- vignette-survival-analysis.qmd
|-- vignette-survival-analysis.Rproj
|
|-- README.md
|-- LICENSE
|-- .gitignore
```

## References

1.  GraphPad. *Ultimate Guide to Survival Analysis*. <https://www.graphpad.com/guides/survival-analysis> A plain-language overview of survival curves, hazard functions, the Kaplan-Meier estimator and Cox proportional hazards models.
2.  Rickert, J. (2017, September 25). Survival Analysis with R. *R Views*. <https://rviews.rstudio.com/2017/09/25/survival-analysis-with-r/> A worked R tutorial using the `survival` package, including Kaplan-Meier curves and Cox models.
3.  Denfeld, Q. E., Burger, D., & Lee, C. S. (2023). Survival analysis 101: an easy start guide to analyzing time-to-event data. *European Journal of Cardiovascular Nursing*, 22(3), 332–337. <https://pmc.ncbi.nlm.nih.gov/articles/PMC10957029/> A ten-step beginner's guide to planning and running a time-to-event analysis.
4.  Kleinbaum, D. G., & Klein, M. (2012). *Survival Analysis: A Self-Learning Text* (3rd ed.). Springer. <https://doi.org/10.1007/978-1-4419-6646-9> A textbook covering Kaplan-Meier curves, the log-rank test, the Cox model and checking the proportional hazards assumption in depth.
5.  Telco Customer Churn dataset (IBM sample data), available on Kaggle: <https://www.kaggle.com/datasets/blastchar/telco-customer-churn> Source of the example data.
