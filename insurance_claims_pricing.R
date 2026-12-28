# =========================================================================
# MOTOR INSURANCE PRICING: FREQUENCY-SEVERITY MODELLING IN R
# Pure Premium = Expected Claim Frequency x Expected Claim Severity
# Dataset: dataCar from the insuranceData package
# =========================================================================

# 1. Load data -------------------------------------------------------------
if (!requireNamespace("insuranceData", quietly = TRUE)) {
  install.packages("insuranceData", repos = "https://cloud.r-project.org")
}
if (!requireNamespace("MASS", quietly = TRUE)) {
  install.packages("MASS", repos = "https://cloud.r-project.org")
}

library(insuranceData)
library(MASS)

data(dataCar, package = "insuranceData")
df <- dataCar

# 2. Data checks and preparation ------------------------------------------
cat("\\n--- Dataset overview ---\\n")
cat("Rows:", nrow(df), "\\n")
cat("Variables:", ncol(df), "\\n")
cat("Missing values:", sum(is.na(df)), "\\n")
print(colSums(is.na(df)))

cat("\\n--- Dataset baseline ---\\n")
cat("Total policies:", nrow(df), "\\n")
cat("Overall claim frequency per policy-year:",
    sum(df$numclaims) / sum(df$exposure), "\\n")
cat("Average cost per claim:",
    sum(df$claimcst0) / sum(df$numclaims), "\\n")

# Keep policies with positive exposure so log(exposure) is defined.
df <- subset(df, exposure > 0)

# Treat rating factors as categorical variables.
# Reference levels: agecat 3 and area C.
df$agecat  <- relevel(factor(df$agecat), ref = "3")
df$veh_age <- factor(df$veh_age)
df$area    <- relevel(factor(df$area), ref = "C")
df$gender  <- factor(df$gender)

# veh_value and veh_body are present in the dataset but are not included
# in this model specification.
cat("\\nPolicies retained after positive-exposure filter:", nrow(df), "\\n")

# 3. Exploratory data analysis --------------------------------------------
frequency_by_group <- function(group) {
  tapply(df$numclaims, group, sum) / tapply(df$exposure, group, sum)
}

png("frequency_by_age.png", width = 900, height = 550, res = 120)
barplot(
  frequency_by_group(df$agecat)[as.character(1:6)],
  xlab = "Driver age band (1 = youngest)",
  ylab = "Claims per policy-year",
  main = "Claim frequency by driver age",
  col = "grey80",
  border = "grey25"
)
dev.off()

png("claim_cost.png", width = 900, height = 550, res = 120)
hist(
  log(df$claimcst0[df$claimcst0 > 0]),
  breaks = 40,
  main = "Claim cost (log scale)",
  xlab = "log(cost)",
  col = "grey80",
  border = "white"
)
dev.off()

# 4. Train/test split ------------------------------------------------------
set.seed(42)
train_index <- sample(seq_len(nrow(df)), size = floor(0.8 * nrow(df)))
train <- df[train_index, ]
test  <- df[-train_index, ]

cat("\\nTraining policies:", nrow(train), "\\n")
cat("Test policies:", nrow(test), "\\n")

# 5. Poisson frequency model ----------------------------------------------
# The offset adjusts for each policy's time at risk (exposure).
freq_poisson <- glm(
  numclaims ~ agecat + area + veh_age + gender +
    offset(log(exposure)),
  family = poisson(link = "log"),
  data = train
)

cat("\\n--- Poisson frequency model ---\\n")
print(summary(freq_poisson))

poisson_dispersion <- sum(
  residuals(freq_poisson, type = "pearson")^2
) / df.residual(freq_poisson)

cat("Poisson dispersion:", round(poisson_dispersion, 3), "\\n")

# 6. Negative Binomial frequency model ------------------------------------
# Included as a comparator because the Poisson dispersion is above 1.
freq_nb <- glm.nb(
  numclaims ~ agecat + area + veh_age + gender +
    offset(log(exposure)),
  data = train
)

cat("\\n--- Frequency model AIC comparison ---\\n")
cat("Poisson AIC:", AIC(freq_poisson), "\\n")
cat("Negative Binomial AIC:", AIC(freq_nb), "\\n")
cat("\\n--- Negative Binomial model ---\\n")
print(summary(freq_nb))

# 7. Gamma severity model --------------------------------------------------
# Model average cost per claim for policies with at least one claim.
# Claim-count weights account for the number of claims behind each average.
sev_gamma <- glm(
  claimcst0 / numclaims ~ agecat + area + veh_age + gender,
  family = Gamma(link = "log"),
  weights = numclaims,
  data = subset(train, numclaims > 0)
)

cat("\\n--- Gamma severity model ---\\n")
print(summary(sev_gamma))

# 8. Frequency validation on the test set ---------------------------------
test$predicted_claims_poisson <- predict(
  freq_poisson, newdata = test, type = "response"
)
test$predicted_claims_nb <- predict(
  freq_nb, newdata = test, type = "response"
)

actual_frequency <- sum(test$numclaims) / sum(test$exposure)
poisson_frequency <- sum(test$predicted_claims_poisson) / sum(test$exposure)
nb_frequency <- sum(test$predicted_claims_nb) / sum(test$exposure)

cat("\\n--- Test-set frequency validation ---\\n")
cat("Actual frequency:", actual_frequency, "\\n")
cat("Poisson predicted frequency:", poisson_frequency, "\\n")
cat("Negative Binomial predicted frequency:", nb_frequency, "\\n")

# 9. Pure premium calculation ---------------------------------------------
# Set exposure to one to obtain annual expected claim frequency.
full_year_test <- test
full_year_test$exposure <- 1

annual_frequency_poisson <- predict(
  freq_poisson, newdata = full_year_test, type = "response"
)
annual_frequency_nb <- predict(
  freq_nb, newdata = full_year_test, type = "response"
)
predicted_severity <- predict(
  sev_gamma, newdata = full_year_test, type = "response"
)

# Pure premium is expected annual claim frequency x expected claim severity.
test$pure_premium_poisson <- annual_frequency_poisson * predicted_severity
test$pure_premium_nb <- annual_frequency_nb * predicted_severity

# Scale annual pure premium by the actual exposure for test-set cost totals.
test$predicted_cost_poisson <- test$pure_premium_poisson * test$exposure
test$predicted_cost_nb <- test$pure_premium_nb * test$exposure

# 10. Test-set pricing metrics --------------------------------------------
actual_cost <- test$claimcst0

poisson_mae <- mean(abs(actual_cost - test$predicted_cost_poisson))
nb_mae <- mean(abs(actual_cost - test$predicted_cost_nb))
poisson_rmse <- sqrt(mean((actual_cost - test$predicted_cost_poisson)^2))
nb_rmse <- sqrt(mean((actual_cost - test$predicted_cost_nb)^2))

poisson_aggregate_ratio <- sum(test$predicted_cost_poisson) / sum(actual_cost)
nb_aggregate_ratio <- sum(test$predicted_cost_nb) / sum(actual_cost)

cat("\\n--- Test-set pure premium validation ---\\n")
cat("Poisson MAE:", poisson_mae, "\\n")
cat("Negative Binomial MAE:", nb_mae, "\\n")
cat("Poisson RMSE:", poisson_rmse, "\\n")
cat("Negative Binomial RMSE:", nb_rmse, "\\n")
cat("Poisson predicted / actual aggregate cost:", poisson_aggregate_ratio, "\\n")
cat("Negative Binomial predicted / actual aggregate cost:",
    nb_aggregate_ratio, "\\n")

# 11. Risk-band calibration -----------------------------------------------
# Rank test policies by Poisson pure premium and divide them into five
# approximately equal-sized groups, from lowest to highest predicted risk.
premium_rank <- rank(test$pure_premium_poisson, ties.method = "first")

test$risk_band <- cut(
  premium_rank,
  breaks = quantile(premium_rank, probs = seq(0, 1, 0.2)),
  include.lowest = TRUE,
  labels = 1:5
)

calibration <- aggregate(
  cbind(predicted_cost_poisson, claimcst0, exposure) ~ risk_band,
  data = test,
  FUN = sum
)

calibration$predicted_cost_per_year <-
  calibration$predicted_cost_poisson / calibration$exposure
calibration$actual_cost_per_year <-
  calibration$claimcst0 / calibration$exposure
calibration$actual_to_predicted <-
  calibration$actual_cost_per_year / calibration$predicted_cost_per_year

calibration_output <- data.frame(
  risk_band = calibration$risk_band,
  predicted_cost_per_year = round(calibration$predicted_cost_per_year, 3),
  actual_cost_per_year = round(calibration$actual_cost_per_year, 3),
  actual_to_predicted = round(calibration$actual_to_predicted, 3)
)

cat("\\n--- Test-set risk-band calibration ---\\n")
print(calibration_output)

# 12. Validation plot ------------------------------------------------------
png("validation.png", width = 900, height = 550, res = 120)
matplot(
  1:5,
  calibration[, c("predicted_cost_per_year", "actual_cost_per_year")],
  type = "b",
  pch = 19,
  lty = 1,
  col = c("black", "#D94B64"),
  xlab = "Risk band (low to high)",
  ylab = "Cost per policy-year",
  main = "Predicted vs actual cost on test data"
)
legend(
  "topleft",
  legend = c("Predicted", "Actual"),
  col = c("black", "#D94B64"),
  lty = 1,
  pch = 19,
  bty = "n"
)
dev.off()

# 13. Model relativities ---------------------------------------------------
# Exponentiated coefficients are multiplicative effects relative to
# the reference category, holding other model variables constant.
cat("\\n--- Poisson frequency relativities ---\\n")
print(round(exp(coef(freq_poisson)), 3))

cat("\\n--- Gamma severity relativities ---\\n")
print(round(exp(coef(sev_gamma)), 3))

cat("\\nAnalysis complete. Three PNG charts have been saved to the working directory.\\n")
