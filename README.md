# Motor Insurance Pricing using a Two-Part Frequency-Severity (Pure Premium) Model

This project implements a standard actuarial two-part framework (Pure Premium = Claim Frequency × Claim Severity) to price motor insurance policies using generalized linear models (GLMs).

## Project Overview
An insurance company wants to calculate the fair cost of coverage (the **pure premium** or **burning cost**) for each policy. To do this, we model two distinct processes:
1. **Claim Frequency**: How often a policyholder makes a claim per unit of exposure (modeled using a **Poisson GLM** with a log link and policy exposure as an offset).
2. **Claim Severity**: The average financial cost of a claim when a claim does occur (modeled using a **Gamma GLM** with a log link, trained strictly on positive-claim records with weights equal to the number of claims).

Combined, the expected cost (Pure Premium) for an individual policy is calculated as:
$$\text{Pure Premium} = \text{Expected Claim Frequency} \times \text{Expected Claim Severity}$$

## Dataset
We utilize the `dataCar` dataset from the R package `insuranceData`. It contains 67,856 one-year vehicle insurance policies with the following key attributes:
* `exposure`: The fraction of a year the policy was active ($>0$).
* `numclaims`: Number of claims filed.
* `claimcst0`: Total claim cost (0 if no claims).
* `veh_value`: Vehicle value in tens of thousands of dollars.
* `veh_body`: Vehicle body type (categorical factor).
* `veh_age`: Vehicle age group.
* `gender`: Driver's gender (M/F).
* `area`: Residential area of the policyholder (A through F).
* `agecat`: Driver's age category (1 through 6, where 1 is the youngest).

## Project Structure
* **Step 1 & 2: Load, Inspect and Clean**: Read the data, handle missing values, subset policies with positive exposure, and convert predictors to factors.
* **Step 3: Exploratory Data Analysis**: Analyze empirical baseline parameters and plot distributions of claim frequency by age and the log-transformed distribution of claim costs.
* **Step 4: Train/Test Split**: Split the dataset randomly (80% train, 20% test) to prevent overfitting and validate predictive power.
* **Step 5: Frequency Model**: Fit a Poisson regression model to predict the claim rate.
* **Step 6: Severity Model**: Fit a Gamma regression model to predict the average claim severity.
* **Step 7: Pure Premium Calculation**: Forecast the annualized pure premium on test data by standardizing exposure to 1.
* **Step 8: Model Validation (Lift Analysis)**: Group the unseen policies into 5 distinct risk bands based on their predicted premium, evaluating actual vs. predicted loss per policy-year.
* **Step 9: Model Relativities**: Extract multiplicative risk factors relative to the baseline levels.
