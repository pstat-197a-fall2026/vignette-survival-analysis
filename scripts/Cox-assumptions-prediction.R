# Checking the Cox Model's Assumptions and Predicting When Customers Cancel

# Questions:
# 1. Is the Cox model from cox_regression.R trustworthy? It assumes
#    "proportional hazards": a hazard ratio stays the same at every tenure
# 2. If the assumption fails, how do we fix it?
# 3. Once the model is fixed, how do we predict WHEN a given customer is
#    likely to cancel, and how well do those predictions hold up on
#    customers the model has never seen?

library(survival)
library(survminer)
library(ggplot2)

telco <- readRDS("data/processed/telco_clean.rds")

# Reference levels alr set in data_cleaning.R:
# Contract = Month-to-month, InternetService = No,
# PaymentMethod = Mailed check, SeniorCitizen = No
levels(telco$Contract)

# Colors for the three contract types 
# Plots also use line types and labels, so color is never the only cue
contract_cols <- c("Month-to-month" = "#257de0",
                   "One year"       = "#f47230",
                   "Two year"       = "#00b894")

dir.create("figure", showWarnings = FALSE)


# ----- 1. Refit the Cox model from cox_regression.R -----

# Same model as cox_regression.R, so every section is talking about same model
churn_cox <- coxph(
  Surv(tenure, event) ~ Contract + InternetService +
    PaymentMethod + SeniorCitizen,
  data = telco
)
churn_cox

# Reminder from the Cox section: the two-year contract hazard ratio is 0.022
# That number is only meaningful IF the ratio is the SAME in month 1, month 24 and month 70
# That is the proportional hazards (PH) assumption.


# ----- 2. Visual check: log(-log) survival curves -----

# If hazards are proportional, plotting log(-log(S(t))) against log(t) for each group gives roughly 
# PARALLEL curves. Curves that converge,diverge or cross mean the hazard ratio is changing over time.
km_contract <- survfit(Surv(tenure, event) ~ Contract, data = telco)

p_loglog <- ggsurvplot(
  km_contract, data = telco,
  fun = "cloglog",                       # plots log(-log(S(t))) vs log(t)
  palette = unname(contract_cols),
  linetype = c("solid", "dashed", "dotted"),
  censor = FALSE,
  legend.title = "Contract", legend.labs = levels(telco$Contract),
  xlab = "Months subscribed (log scale)",
  ylab = "log(-log(survival))",
  title = "Log-log check: are the contract curves parallel?",
  ggtheme = theme_bw()
)
p_loglog

# The curves are clearly NOT parallel
# The month-to-month curve is far above the others early on, and the one-year and two-year curves 
# climb steeply later and close the gap

#So contract type matters most early and less as tenure grows: the hazard ratio is not constant.

# The raw cancellation counts show why:
table(telco$Contract[telco$event == 1],
      cut(telco$tenure[telco$event == 1], breaks = c(0, 12, 24, 36, 48, 60, 72)))

# Month-to-month customers cancel mostly in their first year (1,024 of 1,655)
# Two-year customers have ZERO cancellations in the first 24 months 
# They are locked in by the contract, and their cancellations only show up later

# One-year customers' cancellations grow over time instead of shrinking
# A single hazard ratio cannot describe that pattern


# ----- 3. Formal check: Schoenfeld residual test -----

# cox.zph() tests, for each variable, whether its effect drifts over time
# H0: the hazard ratio is constant over time (PH holds)
# A small p-value means the variable violates PH
# GLOBAL tests all variables at once
ph_test <- cox.zph(churn_cox)
ph_test

# Contract:        chisq = 106.9, p < 2e-16  -> strong violation
# InternetService: chisq =  23.4, p = 8e-06  -> violation
# PaymentMethod:   chisq =  50.0, p = 8e-11  -> violation
# SeniorCitizen:   chisq =   0.6, p = 0.44   -> fine
# GLOBAL:          p < 2e-16

# Important caveat: with 7,032 customers this test has a lot of power, so even
# small, harmless drifts come out "significant"
# Always look at the plot to see how BIG the drift is, not just the p-value

# To SEE the drift, refit the test with terms = FALSE so each coefficient
# (e.g. "two-year vs month-to-month") gets its own residual plot
ph_test_coef <- cox.zph(churn_cox, terms = FALSE)

# Each panel shows the estimated log hazard ratio at each tenure, beta(t),
# with a 95% band
# The red line is the single constant value the Cox model assumed
# If PH holds, the black curve stays close to the red line

plot_beta <- function(coef_name, title) {
  i <- which(names(coef(churn_cox)) == coef_name)   # position of this coefficient
  plot(ph_test_coef[i], resid = FALSE, main = title,
       xlab = "Months subscribed", ylab = "log hazard ratio, beta(t)")
  abline(h = coef(churn_cox)[coef_name], col = "red", lwd = 2)
  abline(h = 0, lty = 3, col = "grey50")
}
png("figure/fig-cox-schoenfeld.png", width = 10, height = 7, units = "in", res = 150)
par(mfrow = c(2, 2))
plot_beta("ContractTwo year",                     "Two-year vs month-to-month")
plot_beta("InternetServiceFiber optic",           "Fiber optic vs no internet")
plot_beta("PaymentMethodCredit card (automatic)", "Credit card vs mailed check")
plot_beta("SeniorCitizenYes",                     "Senior vs non-senior")
dev.off()

# Two-year vs month-to-month: beta(t) sits near -4 (HR about 0.02) for the
#   first ~30 months, then climbs past 0 by around month 60. The contract
#   protects strongly while it locks customers in, and that protection fades
#   once they are free to leave. One constant HR (the red line) misses this.
# Fiber optic and credit card: beta(t) wanders a bit in the first few months
#   but then stays near the red line, within its band. Mild drift.
# Senior: the red line stays inside the band the whole time. Fine.
# Contract is the main problem.


# ----- 4. Fixing the violation: stratify by contract -----

# Stratifying lets each contract type have its OWN baseline hazard
# (its own curve shape over time), so we no longer force a constant hazard
# ratio for contract. The other variables still get one hazard ratio each,
# shared across the three contract types.

# Trade-off: we no longer get a hazard ratio for Contract itself. That is
# fine, because the Kaplan-Meier and log-rank sections already showed how
# much contract type matters, and the log-log plot shows the effect isn't constant anyway.
churn_cox_strat <- coxph(
  Surv(tenure, event) ~ strata(Contract) + InternetService +
    PaymentMethod + SeniorCitizen,
  data = telco
)
summary(churn_cox_strat)

# Compare the hazard ratios before and after stratifying:
round(cbind(
  original   = exp(coef(churn_cox))[-(1:2)],   # drop the two Contract terms
  stratified = exp(coef(churn_cox_strat))
), 3)

# The remaining hazard ratios barely move (fiber optic 1.94 -> 1.87,
# credit card 0.47 -> 0.47). So the conclusions about internet service,
# payment method and senior status hold up even after the contract problem
# is fixed. Fiber optic customers have about 1.9 times the churn hazard of
# customers without internet, and customers on automatic payments (bank
# transfer or credit card) have about half the hazard of mailed-check payers.

cox.zph(churn_cox_strat)

# Internet service and payment method still test as "significant" (and
# senior status is borderline at p = 0.02), but the Schoenfeld plots show
# their drift is modest. With n = 7,032 we report this
# as a limitation rather than stratifying on everything. Stratifying on all
# of them would leave the model with almost nothing to estimate.


# ===== 5. Predicting WHEN a customer will cancel =====

# With the stratified model we can predict a full survival curve for any
# customer profile: S(t) = probability they are still subscribed at month t.
# From that curve we can read off three useful predictions:
#   - predicted median time to cancel (when S(t) drops to 0.5)
#   - probability of cancelling within the first year (1 - S(12))
#   - restricted mean survival time (RMST): the expected number of months
#     subscribed within the first 72 months (the longest tenure in the data)

# Three example customers, from high risk to low risk:
profiles <- data.frame(
  profile         = c("A: month-to-month, fiber, e-check, senior",
                      "B: month-to-month, DSL, credit card",
                      "C: two-year, DSL, credit card"),
  Contract        = c("Month-to-month", "Month-to-month", "Two year"),
  InternetService = c("Fiber optic", "DSL", "DSL"),
  PaymentMethod   = c("Electronic check", "Credit card (automatic)",
                      "Credit card (automatic)"),
  SeniorCitizen   = c("Yes", "No", "No")
)
# Match the factor levels used to fit the model.
for (v in c("Contract", "InternetService", "PaymentMethod", "SeniorCitizen")) {
  profiles[[v]] <- factor(profiles[[v]], levels = levels(telco[[v]]))
}

# survfit() on a Cox model + newdata = one predicted curve per profile.
# Because the model is stratified, each profile uses its own contract's
# baseline curve.
pred_curves <- survfit(churn_cox_strat, newdata = profiles)

# Median time to cancel and RMST up to 72 months:
pred_table <- summary(pred_curves, rmean = 72)$table
pred_table[, c("median", "0.95LCL", "0.95UCL", "rmean")]

# Probability of cancelling within 12 months = 1 - S(12):
s12 <- summary(pred_curves, times = 12)
round(1 - s12$surv, 3)

# Results:
# A: median time to cancel 24 months (95% CI 21-29), 37% cancel within a
#    year, expected 30.3 of the first 72 months subscribed.
# B: median 65 months (95% CI 58-69), 17% cancel within a year,
#    expected 49.5 months.
# C: median never reached (95% still subscribed at month 72), 0% cancel in
#    the first year, expected 71.6 months, i.e. almost the whole period.
#
# Profile A and B have the same contract, so the 41-month gap in their
# medians comes entirely from internet service, payment method and senior
# status.

# Plot the three predicted curves.
# pred_curves[i] pulls out profile i's curve. Add a starting point of
# S(0) = 1 to each, then stack them into one data frame for ggplot.
pred_df <- do.call(rbind, lapply(seq_len(nrow(profiles)), function(i) {
  ci <- pred_curves[i]
  data.frame(time = c(0, ci$time), surv = c(1, ci$surv),
             lower = c(1, ci$lower), upper = c(1, ci$upper),
             profile = profiles$profile[i])
}))

profile_cols <- setNames(unname(contract_cols), profiles$profile)
label_df <- do.call(rbind, lapply(split(pred_df, pred_df$profile), tail, 1))
label_df$label <- substr(label_df$profile, 1, 1)   # "A", "B", "C"

p_pred <- ggplot(pred_df, aes(time, surv, colour = profile, fill = profile)) +
  geom_ribbon(aes(ymin = lower, ymax = upper), alpha = 0.15, colour = NA) +
  geom_step(aes(linetype = profile), linewidth = 0.8) +
  geom_hline(yintercept = 0.5, linetype = "dashed", colour = "grey60") +
  geom_text(data = label_df, aes(label = label), hjust = -0.6,
            colour = "grey20", fontface = "bold", show.legend = FALSE) +
  scale_colour_manual(values = profile_cols) +
  scale_fill_manual(values = profile_cols) +
  scale_linetype_manual(values = setNames(c("solid", "dashed", "dotted"),
                                          profiles$profile)) +
  scale_x_continuous(breaks = seq(0, 72, 12), limits = c(0, 76)) +
  scale_y_continuous(limits = c(0, 1)) +
  labs(x = "Months subscribed", y = "Predicted probability still subscribed",
       colour = NULL, fill = NULL, linetype = NULL,
       title = "Predicted survival curves for three example customers") +
  theme_bw() +
  theme(legend.position = "bottom", legend.direction = "vertical")
p_pred
ggsave("figure/fig-cox-predicted-profiles.png", p_pred,
       width = 8, height = 6, dpi = 150)

# Each curve is read like a Kaplan-Meier curve, but for one hypothetical
# customer. Where a curve crosses the dashed 0.5 line is that customer's
# predicted median time to cancel. Curve C never crosses it.


# ----- 6. Do the predictions hold up on new customers? -----

# So far the model has been judged on the same customers it was fit to,
# which is optimistic. Here we fit on 70% of customers and test on the
# other 30%.
set.seed(197)
train_rows <- sample(nrow(telco), size = round(0.7 * nrow(telco)))
train <- telco[train_rows, ]
test  <- telco[-train_rows, ]

cox_train <- coxph(
  Surv(tenure, event) ~ strata(Contract) + InternetService +
    PaymentMethod + SeniorCitizen,
  data = train
)

# Prediction for each test customer: expected months subscribed (RMST up
# to 72 months). Lower RMST = predicted to leave sooner.
# Note: the stratified model's own concordance() only compares customers
# within the same contract type, so it is not comparable to the 0.817 from
# the Cox section. Using RMST as the score lets us compare everyone.
test_curves <- survfit(cox_train, newdata = test)
test$pred_rmst <- summary(test_curves, rmean = 72)$table[, "rmean"]

# C-index on the test set. With a formula like Surv(...) ~ score,
# concordance() treats a HIGHER score as a LONGER expected survival,
# which is what RMST is, so no extra arguments are needed.
c_test <- concordance(Surv(tenure, event) ~ pred_rmst, data = test)
c_test$concordance

# Test-set C-index is 0.81: for about 81% of comparable pairs of NEW
# customers, the model correctly predicts which one cancels first.
# That's close to the in-sample 0.817 from the Cox section, so the model
# isn't overfitting. Stratifying didn't cost any ranking accuracy, and it
# makes the SHAPE of each predicted curve match its contract type.

# Visual check: split test customers into three risk groups by predicted
# RMST and draw their ACTUAL Kaplan-Meier curves. If the model is useful,
# the groups should separate in the predicted order.
test$risk_group <- cut(test$pred_rmst,
                       breaks = quantile(test$pred_rmst, c(0, 1/3, 2/3, 1)),
                       include.lowest = TRUE,
                       labels = c("High risk", "Medium risk", "Low risk"))

km_test <- survfit(Surv(tenure, event) ~ risk_group, data = test)
summary(km_test, times = c(12, 72))

p_test <- ggsurvplot(
  km_test, data = test,
  palette = unname(contract_cols),
  linetype = c("solid", "dashed", "dotted"),
  conf.int = TRUE, risk.table = TRUE, risk.table.height = 0.3,
  legend.title = "Predicted risk", legend.labs = levels(test$risk_group),
  xlab = "Months subscribed", ylab = "Actual probability still subscribed",
  break.time.by = 12,
  title = "Test set: actual survival by predicted risk group",
  ggtheme = theme_bw()
)
p_test

# The three groups separate clearly and in the right order: high-risk
# customers really did cancel soonest, low-risk customers rarely
# cancelled at all.

# ----- Save plots -----
save_plot <- function(plot, file, height = 6.5) {
  png(file, width = 8, height = height, units = "in", res = 150)
  print(plot)
  dev.off()
}
save_plot(p_loglog, "figure/fig-cox-loglog-contract.png", height = 5.5)
save_plot(p_test,   "figure/fig-cox-test-riskgroups.png")


# ----- Takeaways -----
# 1. Always check the proportional hazards assumption after fitting a Cox
#    model: use log-log plots, cox.zph() and Schoenfeld residual plots.
# 2. Contract type badly violates it: contracts delay cancellation rather
#    than lowering risk by a fixed proportion forever.
# 3. Stratifying by contract fixes the main violation, and the other hazard
#    ratios barely change, so the earlier conclusions hold.
# 4. The stratified model predicts a full survival curve for any customer,
#    giving a predicted median time to cancel, a 12-month churn probability
#    and expected months subscribed.
# 5. On held-out customers the model ranks who cancels first about 81% of
#    the time (C-index 0.81) and separates real high-risk from low-risk customers.