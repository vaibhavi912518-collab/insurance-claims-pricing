# insurance-claims-pricing
# Motor insurance claims pricing (R)

## Business problem
What should each policy be charged to cover its expected claims for one year?

## Data
`dataCar` from the R package `insuranceData`: 67,856 one-year vehicle policies.

## Method
- Pure premium = expected claim frequency x expected claim severity
- Frequency: Poisson GLM, log link, log(exposure) offset
- Severity: Gamma GLM, log link, weighted by number of claims
- 80/20 train/test split (seed 42)

## Key findings
- Claim frequency: 0.155 per policy-year; average cost per claim: about 1,887
- Against age band 3, the youngest drivers claim about 23% more often, with about 37% higher cost per claim
- On test data, total predicted cost was about 98% of actual cost

![Claim frequency by age](frequency_by_age.png)
![Predicted vs actual](validation.png)

## Limitations
- The model separates risk only modestly: actual cost does not rise steadily across the five risk bands
- Severity estimates are noisy because claim costs are heavily skewed
- Gender is included for analysis; many markets restrict its use in pricing
- No expenses, profit margin or claims inflation, so this is not a final premium
