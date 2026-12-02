# Kaplan-Meier Survival Curvees for Customer Churn

# Question of interest: How long do customers usually stay before they cancel,
# and do that change depending on contract, internet service,
# payment meethod, or whether they're a senior citizen?\

library(survival)
library(survminer)

telco <- readRDS("data/processed/telco_clean.rds")

# ------ The survival object ------

# Surv () pairs each customer's months subscriped with whether they canceled
# A "+" means that customer has not cancelled yet (censored).
head(Surv(telco$tenure, telco$event), 10)

# ------ Overall Kaplan-Meier Curve ------

# "~1" means one curve for everybody
km_overall <- survfit(Surv(tenure,event) ~1, data = telco)

km_overall
summary(km_overall, times = c(1, 12, 24, 36, 48, 60, 72))

# From the summary, 380 customers cancelled in month 1 alone, so the curve drops
# right away (S(1) = 0.946).
# After one year about 84% of customers are still around (S(12) = 0.843)
# Even at 72 months about 59% are still around (S(72) = 0.593)

# The median shows up as NA because the curve never drops to 0.5
# meaning more than half of the custoemrs never canceled during the 72 months
# What we can do instead is look at earlier quantities
quantile(km_overall, probs = c(0.10, 0.25))$quantile

# This shows that 10% of customers had cancelled by month 5, and 25% by month 36

p_overall <- ggsurvplot(
  km_overall, data = telco,
  palette = "red",
  conf.int = TRUE, risk.table = TRUE,
  xlab = "Months subscribed", ylab = "Probability till subscribed",
  break.time.by = 12, legend = "none",
  title = "How long do customers stay?",
  ggtheme = theme_minimal()
)

# dashed line at 0.5 so you can see the curve never reaches it
p_overall$plot <- p_overall$plot +
  geom_hline(yintercept = 0.5, linetype = "dashed", color = "grey")

p_overall


# How to understand the graph: The curve steps down every month someone cancels
# The "+" marks the customers who has not canceled yet
# The shaded band is the 95% CI, and the table at the bottom shows how many customers are
# still being followed at each point. The band gets wider near
# 72 motnhs because there are fewer customers left.

# ----- Curves by contract type -----

km_contract <- survfit(Surv(tenure,event) ~ Contract, data = telco)
km_contract
summary(km_contract, times = c(12,72))

p_contract <- ggsurvplot(
  km_contract, data = telco,
  conf.int = TRUE, risk.table = TRUE, risk.table.height = 0.3,
  legend.title = "Contract", legend.labs = levels(telco$Contract),
  xlab = "Months subscribed", ylab = "Probability still subscribed",
  break.time.by = 12, title = "Survival by contract type",
  ggtheme = theme_bw()
)

p_contract

# This is the biggest difference of all four variables.
# Month-to-month customers cancel fast: about 30% are gone in the first year.
# and the median is 35 months (95% CI 32-38)
# One-year customers barely cancel in year one (S(12) = 0.99) and 
# two-year customers barely cancel at all (S(72) = 0.94).
# This makes sense logically because customers who are committed to plans that are one year
# or two years are more likely to not cancel (maybe some cancellation fee)

# ----- Curves by internet service -----

km_internet <- survfit(Surv(tenure, event) ~ InternetService, data = telco)
km_internet
summary(km_internet, times = c(12, 72))

p_internet <- ggsurvplot(
  km_internet, data = telco,
  conf.int = TRUE, risk.table = TRUE, risk.table.height = 0.3,
  legend.title = "Internet", legend.labs = levels(telco$InternetService),
  xlab = "Months subscribed", ylab = "Probability still subscribed",
  break.time.by = 12, title = "Survival by internet service",
  ggtheme = theme_bw()
)

p_internet

# fiber optic customers cancel the most. They are the only groups whose curve crosses 0.5
# At 72 months about 42% of fiber customers are still around, compared with 72% for DSL and 
# 90% for customers with no internet

# ----- Curves by payment method -----


km_payment <- survfit(Surv(tenure, event) ~ PaymentMethod, data = telco)
km_payment
summary(km_payment, times = c(12, 72))

p_payment <- ggsurvplot(
  km_payment, data = telco,
  conf.int = TRUE, risk.table = TRUE, risk.table.height = 0.3,
  legend.title = "Payment", legend.labs = c("Mailed check", "Bank transfer", "Credit card", "Electronic check"),
  xlab = "Months subscribed", ylab = "Probability still subscribed",
  break.time.by = 12, title = "Survival by payment method",
  ggtheme = theme_bw()
)

p_payment

# Since there is a lot of overlap with the curves, we can split the plot
# into 4 panels, one per payment method.
 
p_payment_facet <- p_payment$plot + facet_wrap(~ strata, ncol = 2)
p_payment_facet

# Electronic check customers cancel way more than everyone else (median 47 months)
# Bank transfer and credit card (both automatic) are basically on top of each other
# Mailed check customers have a big drop in month 1 and then level off

# ----- Curves by senior citizen status -----

km_senior <- survfit(Surv(tenure, event) ~ SeniorCitizen, data = telco)
km_senior
summary(km_senior, times = c(12, 72))

p_senior <- ggsurvplot(
  km_senior, data = telco,
  conf.int = TRUE, risk.table = TRUE, risk.table.height = 0.3,
  legend.title = "Senior citizen", legend.labs = levels(telco$SeniorCitizen),
  xlab = "Months subscribed", ylab = "Probability still subscribed",
  break.time.by = 12, title = "Survival by senior citizen status",
  ggtheme = theme_bw()
)
p_senior

# Senior citizens cancel more. Their curve crosses 0.5 at 65 months while the non-senior curve never does,
# and the gap gets bigger over time

# ----- Takeaways -----

# KM curves are good first look because they don't assume anything about the shape of the curve.
# However, they leave two questions open:
# 1. Are the difference between groups real or just noise? -> log-rank test
# 2. What if variables overlap (fiber customers might also be more likely to be month-to-month)?
# KM can only look at one variable at a time, so we need Cox model to look at them together

# ----- Save plots -----
dir.create("figure", showWarnings = FALSE)

save_km <- function(plot, file, height = 6.5) {
  png(file, width = 8, height = height, units = "in", res = 150)
  print(plot)
  dev.off()
}

save_km(p_overall, "figure/fig-km-overall.png", height = 6)
save_km(p_contract, "figure/fig-km-contract.png")
save_km(p_internet, "figure/fig-km-internet.png")
save_km(p_payment, "figure/fig-km-payment.png", height = 7)
save_km(p_payment_facet, "figure/fig-km-payment-facet.png", height = 7)
save_km(p_senior, "figure/fig-km-senior.png", height = 6)
