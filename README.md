Vignette on survival analysis of customer churn using Kaplan-Meier curves, the log-rank test and Cox proportional hazards models in R, with telecom customer data.

# vignette-survival-analysis

## Contributors

- Abigaile Co
- Isaac Luna
- Khoi Huynh
- Pranavi Gandikota

## Vignette Abstract

Survival analysis models the time until an event happens, even when some subjects haven't experienced the event yet (censoring). Our example data is the IBM Telco Customer Churn dataset: 7,032 customers, of whom 1,869 (26.6%) cancelled, with tenure measured in months (1–72). Customers who were still subscribed at the end of the data are treated as censored.

We start with Kaplan-Meier curves. About 84% of customers are still subscribed after one year, and month-to-month customers cancel much faster than one- and two-year contract customers (median time to cancel: 35 months). Log-rank tests confirm that survival differs by contract type, internet service, payment method and senior status (all p < 0.001). A Cox proportional hazards model then estimates each factor's effect while adjusting for the others. Two-year contracts have about 98% lower churn hazard than month-to-month, fiber optic customers have about 1.9 times the hazard of customers without internet, and automatic payments roughly halve the hazard. The model's C-index is 0.82.

Checking the proportional hazards assumption shows that contract type violates it, because contracts delay cancellation rather than lowering risk by a constant amount. Stratifying by contract fixes this and leaves the other hazard ratios nearly unchanged. Finally, we use the stratified model to predict survival curves for individual customers, including their predicted median time to cancel. On a held-out test set, it correctly ranks which customer cancels first 81% of the time.

## Repository Contents

```         
vignette-survival-analysis
|-- data
|   |-- raw
|       |-- WA_Fn-UseC_-Telco-Customer-Churn.csv
|   |-- processed
|       |-- telco_clean.rds
|
|-- figure
|   |-- fig-cox-loglog-contract.png
|   |-- fig-cox-predicted-profiles.png
|   |-- fig-cox-schoenfeld.png
|   |-- fig-cox-test-riskgroups.png
|   |-- fig-km-contract.png
|   |-- fig-km-internet.png
|   |-- fig-km-overall.png
|   |-- fig-km-payment.png
|   |-- fig-km-senior.png
|
|-- scripts
|   |-- cox_regression.R
|   |-- Cox-assumptions-prediction.R
|   |-- data_cleaning.R
|   |-- kaplan-meier.R
|   |-- Log-rank-test.R
|   |-- replication-script.R
|
|
|-- vignette-survival-analysis.html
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
