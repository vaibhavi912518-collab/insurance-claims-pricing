# Motor Insurance Pricing: A Frequency-Severity Model in R

What should each policy cost to cover its expected claims for a year? This project estimates that **pure premium** using two generalized linear models (GLMs).

$$\text{Pure Premium} = \text{Expected Claim Frequency} \times \text{Expected Claim Severity}$$

## Key Findings
- Claim frequency is 0.155 per policy-year, and the average claim costs about 1,887.
- Compared with age band 3, the youngest drivers claim about 23% more often, and each claim costs about 37% more (model estimates).
- On test data, total predicted cost was about 98% of actual cost.

## Data
`dataCar` from the R package `insuranceData`: 67,856 one-year vehicle insurance policies.

The models use driver age band, area, vehicle age band and gender. Vehicle value and body type are not used.

## Method
1. Check for missing values and prepare the rating factors.
2. Split the data into 80% training and 20% test sets.
3. **Frequency:** Poisson GLM with a log link and log(exposure) as an offset.
4. **Severity:** Gamma GLM with a log link, fitted to policies with claims and weighted by claim count.
5. **Validation:** group test policies into five risk bands and compare predicted with actual cost.

## Results

### Claim frequency by driver age
![Claim frequency by driver age](frequency_by_age.png)

Observed frequency falls from about 0.20 in the youngest band to about 0.125 in bands 5 and 6.

### Claim cost distribution
![Claim cost on a log scale](claim_cost.png)

Claim costs remain right-skewed even on a log scale. There are two sharp spikes, at roughly 180-220 and 330-400. Their cause has not been verified, and a single Gamma model may not capture them well.

### Predicted vs actual
![Predicted vs actual cost by risk band](validation.png)

The highest predicted band also has the highest actual cost. However, actual cost does not rise steadily across bands: the model under-predicts bands 1 and 2 and over-predicts bands 4 and 5.

## Limitations
- The model separates risk only modestly.
- Results come from a single random train/test split.
- Gender is included for analysis, but many markets restrict its use in pricing.
- Expenses, profit margin and claims inflation are excluded.

## How to Run
Run `insurance_claims_pricing.R` in R. It installs the data package if needed and saves the three charts.
