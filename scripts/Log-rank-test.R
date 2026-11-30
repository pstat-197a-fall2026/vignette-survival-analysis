# Log-Rank Test for Customer Churn
# Testing if the differences between groups in Kaplan-Meier curves are actually real or just random chance/noise

library(survival)
library(survminer)

telco <- readRDS("data/processed/telco_clean.rds")

# The null hypothesis H0: Every group has the identical survival curves.
# The alternative hypothesis HA: At least one group's curve is different.
# We are comparing the amount of cancellations we observed vs the number expected if the null hypothesis was true.
# We are using a significance level of 0.05, so if the p-value is lower than 0.05 we reject the null hypothesis.

log_rank_contract <- survdiff(Surv(tenure, event) ~ Contract, data = telco)
log_rank_contract

# Chisq value of 2353 and a p value of <2e-16 on 2 degrees of freedom. So we reject the null hypothesis and that means that survival differs by contract type 
# Month to Month canceled more than expected with 1655 observed and 708 expected. Also 1 year and 2 year canceled less than expected with (166 vs 471) and (48 vs 690)

log_rank_internet<- survdiff(Surv(tenure, event) ~ InternetService, data = telco)
log_rank_internet

# Chisq value of 520 and a p value of <2e-16 on 2 degrees of freedom. So we reject the null hypothesis and that means that survival differs by internet service
# Fiber optic canceled more than expected with 1297 observed and 832 expected. Also dsl and no internet canceled less than expected with (459 vs 649) and (113 vs 388)

log_rank_payment <- survdiff(Surv(tenure, event) ~ PaymentMethod, data = telco)
log_rank_payment

# Chisq value of 856 and a p value of <2e-16 on 3 degrees of freedom. So we reject the null hypothesis and that means that survival differs by payment method 
# Electronic check canceled more than expected with 1071 observed and 528 expected. Also mailed check, bank transfer, and credit card canceled less than expected with (308 vs 327) and (258 vs 512) and (232 vs 502)

log_rank_senior <- survdiff(Surv(tenure, event) ~ SeniorCitizen, data = telco)
log_rank_senior

# Chisq value of 110 and a p value of <2e-16 on 1 degree of freedom. So we reject the null hypothesis and that means that survival differs by senior status
# No senior status canceled less than expected with 1393 observed and 1560 expected. Yes senior status canceled more than expected with 476 observed and 309 expected 

pairwise_survdiff(Surv(tenure, event) ~ Contract, data = telco, p.adjust.method = "bonferroni")
pairwise_survdiff(Surv(tenure, event) ~ InternetService, data = telco, p.adjust.method = "bonferroni")

# These pairwise_survdiff confirms that all the types from Contract and InternetService are different from each other in terms of survival chance.

pairwise_survdiff(Surv(tenure, event) ~ PaymentMethod, data = telco, p.adjust.method = "bonferroni")

# This shows bank transfer and credit card are similar and we cant tell them apart from each other in terms of survival chance.


# Limitations of Log-Rank Test
# The log-rank test tells us if the curves differ but one disadvantage is that it doesn't tell us by how much. 
# The test also only looks at 1 variable at a time and can't tell if variables overlap
# The test also loses power when curves cross or converge for example with mailed checks (308 vs 327) has many early cancellations but they have fewer later ones so they cancel out.
# It only tests the total amount and doesn't take into account the shape of the curve.




