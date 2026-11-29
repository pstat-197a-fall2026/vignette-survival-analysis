# Cox Proportional Hazards Regression for Customer Churn

# Question: At the same number of months subscribed, do customers on
# different contracts cancel at different rates after accounting for
# internet service, payment method, and senior citizen status?

library(survival)

telco <- readRDS("data/processed/telco_clean.rds")

# Use month-to-month contracts as the comparison group.
telco$Contract <- relevel(factor(telco$Contract), ref = "Month-to-month")

# Fit Cox model using months subscribed and whether the customer canceled.
churn_cox <- coxph(
  Surv(tenure, event) ~ Contract + InternetService +
    PaymentMethod + SeniorCitizen,
  data = telco
)

print(summary(churn_cox))


# ---- Summary and interpretation ----

# The model used 7,032 customers, 1,869 canceled.

# The estimated hazard ratio for two-year vs. month-to-month contracts was 0.0216

# This corresponds to a 97.8% lower estimated churn hazard [(1 - 0.0216) * 100]

# Meaning, among customers still subscribed at the same tenure,
# those recorded as having two-year contracts had a lower estimated
# rate of cancellation. This is an association from the fitted model.

#The Cox model had a C-index of 0.817 on the data used to fit it,
#meaning it ranked the customer who canceled sooner as higher risk in about 82% of comparable pairs.

# Plot the hazard ratios and their 95% confidence intervals.
ci <- summary(churn_cox)$conf.int

dotchart(ci[, "exp(coef)"], labels = rownames(ci),
         log = "x", xlim = range(ci[, c("lower .95", "upper .95")], 1),
         xlab = "Adjusted hazard ratio",
         main = "Factors associated with customer churn")

rows <- seq_len(nrow(ci))
segments(ci[, "lower .95"], rows, ci[, "upper .95"], rows)
abline(v = 1, lty = 2)

#Each dot shows an adjusted hazard ratio, and the horizontal line shows its 95% confidence interval.
#The dashed line at 1 marks equal churn hazards.
#The estimate for two-year contracts falls well to the left of 1 (HR = 0.022, 95% CI 0.016–0.030).
#In this model, among customers still subscribed at the same tenure,
#those recorded as having two-year contracts had a lower estimated cancellation rate than those with month-to-month contracts,
#after accounting for internet service, payment method, and senior citizen status.

