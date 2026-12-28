# Motor insurance pricing: claim frequency x claim severity = pure premium
# Data: dataCar (one-year vehicle policies), from the R package insuranceData

# 1. Load ---------------------------------------------------------------
if (!requireNamespace("insuranceData", quietly = TRUE)) install.packages("insuranceData")
data(dataCar, package = "insuranceData")
df <- dataCar

# 2. Check and clean ----------------------------------------------------
str(df)
print(colSums(is.na(df)))
df <- subset(df, exposure > 0)
df$agecat  <- relevel(factor(df$agecat), ref = "3")    # 1 = youngest, 6 = oldest
df$veh_age <- factor(df$veh_age)
df$area    <- relevel(factor(df$area), ref = "C")
df$gender  <- factor(df$gender)

# 3. Explore ------------------------------------------------------------
cat("Policies:", nrow(df), "\n")
cat("Claim frequency per policy-year:", sum(df$numclaims) / sum(df$exposure), "\n")
cat("Average cost per claim:", sum(df$claimcst0) / sum(df$numclaims), "\n")

freq_by <- function(g) tapply(df$numclaims, g, sum) / tapply(df$exposure, g, sum)

png("frequency_by_age.png", width = 900, height = 550, res = 120)
barplot(freq_by(df$agecat)[as.character(1:6)], xlab = "Driver age band (1 = youngest)",
        ylab = "Claims per policy-year", main = "Claim frequency by driver age")
dev.off()

png("claim_cost.png", width = 900, height = 550, res = 120)
hist(log(df$claimcst0[df$claimcst0 > 0]), breaks = 40,
     main = "Claim cost (log scale)", xlab = "log(cost)")
dev.off()

# 4. Train/test split ---------------------------------------------------
set.seed(42)
idx   <- sample(nrow(df), 0.8 * nrow(df))
train <- df[idx, ]
test  <- df[-idx, ]

# 5. Frequency model: Poisson GLM, exposure as offset -------------------
freq <- glm(numclaims ~ agecat + area + veh_age + gender + offset(log(exposure)),
            family = poisson(link = "log"), data = train)
print(summary(freq))

# 6. Severity model: Gamma GLM on policies with claims ------------------
sev <- glm(claimcst0 / numclaims ~ agecat + area + veh_age + gender,
           family = Gamma(link = "log"), weights = numclaims,
           data = subset(train, numclaims > 0))
print(summary(sev))

# 7. Pure premium for one full year -------------------------------------
full_year <- transform(test, exposure = 1)
test$annual_premium <- predict(freq, full_year, type = "response") *
                       predict(sev, full_year, type = "response")
test$expected_cost  <- test$annual_premium * test$exposure

# 8. Validate on unseen policies ----------------------------------------
cat("Predicted / actual total cost:", sum(test$expected_cost) / sum(test$claimcst0), "\n")

test$band <- cut(rank(test$annual_premium, ties.method = "first"), 5, labels = 1:5)
lift <- aggregate(cbind(expected_cost, claimcst0, exposure) ~ band, data = test, FUN = sum)
lift$predicted <- lift$expected_cost / lift$exposure
lift$actual    <- lift$claimcst0 / lift$exposure
print(lift[, c("band", "predicted", "actual")])

png("validation.png", width = 900, height = 550, res = 120)
matplot(1:5, lift[, c("predicted", "actual")], type = "b", pch = 19, lty = 1, col = c(1, 2),
        xlab = "Risk band (low to high)", ylab = "Cost per policy-year",
        main = "Predicted vs actual on test data")
legend("topleft", c("Predicted", "Actual"), col = c(1, 2), lty = 1, pch = 19)
dev.off()

# 9. Relativities (multipliers against the base level) ------------------
print(round(exp(coef(freq)), 3))
print(round(exp(coef(sev)), 3))
