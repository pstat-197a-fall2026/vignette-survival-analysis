# Setup
library(dplyr)
library(readr)

# ----- 1. Loading Raw Data -----
raw_path <- "data/raw/WA_Fn-UseC_-Telco-Customer-Churn.csv"
telco_raw <- read_csv(raw_path, show_col_types = FALSE) # read csv into a tibble

glimpse(telco_raw)


# ----- 2. Inspect Missing Values -----

colSums(is.na(telco_raw)) # checking for missing values

telco_raw |>
  filter(is.na(TotalCharges)) |>
  select(customerID, tenure, Churn, TotalCharges)

## Implies that all customers with tenure == 0 signed up but have not paid the bill for the month yet, so nothing has been charged.

# ----- 3. Clean and Recoding -----
telco <- telco_raw |>
  filter(tenure > 0) |> # removing the 11 observations that have missing TotalCharges values
# two survival variables
mutate(
  time = tenure,
  event = if_else(Churn == "Yes", 1L, 0L) # 1 = churned, 0 = censored
  
) |>

# Tidy up predictors

mutate(
  SeniorCitizen = if_else(SeniorCitizen == 1, "Yes", "No"),
  across(c(OnlineSecurity, OnlineBackup, DeviceProtection,
           TechSupport, StreamingTV, StreamingMovies),
         ~ if_else(.x == "No internet service", "No", .x)),
  MultipleLines = if_else(MultipleLines == "No phone service", "No", MultipleLines),
  across(where(is.character) & !customerID, as.factor),
  Contract = relevel(Contract, ref = "Month-to-month"),
  InternetService = relevel(InternetService, ref = "No"),
  PaymentMethod = relevel(PaymentMethod, ref = "Mailed check")
) |>
  select(customerID, tenure, event, everything(), -Churn)

# making sure everything works

# if anything of these fails then something went wrong, it passed, so good
stopifnot(
  nrow(telco) == 7032,
  !anyNA(telco),
  all(telco$event %in% c(0,1)),
  all(telco$tenure >= 1)
)


summary(telco$tenure)
table(telco$event)
mean(telco$event) #26% churned

# ----- 4. Saving -----

dir.create("data/processed", showWarnings = FALSE, recursive = TRUE)
saveRDS(telco, "data/processed/telco_clean.rds") # should load this (group)



