# Motor Insurance Pricing: A Frequency–Severity Model in R

**Objective:** Estimate the expected claim cost per policy-year (pure premium) using motor insurance policy data and generalized linear models (GLMs).

\[
\text{Pure Premium} =
\text{Expected Claim Frequency}
\times
\text{Expected Claim Severity}
\]

This project demonstrates a standard actuarial frequency–severity pricing workflow: exploratory analysis, model fitting, out-of-sample pricing validation, risk segmentation and interpretation of rating-factor relativities.

## Dataset

- **Source:** `dataCar` dataset from the R package [`insuranceData`](https://cran.r-project.org/package=insuranceData).
- **Size:** 67,856 policy observations and 11 variables.
- **Missing values:** None in the supplied dataset.
- **Overall claim frequency:** 0.1552476 claims per policy-year.
- **Average cost per claim:** 1,886.693 (in the dataset's cost units).

The dataset includes vehicle value, exposure, claim indicators and counts, claim cost, vehicle body type and age, driver gender, area and driver age category, plus an observation-status field.

The fitted models use four categorical rating factors: driver age category, area, vehicle age and gender. `veh_value` and `veh_body` are available in the dataset but are not included in this model specification.

## Methodology

1. **Data checks:** Inspect the data structure and missing values; retain policies with positive exposure.
2. **Exploratory analysis:** Examine observed claim frequency by driver age category and the distribution of positive claim costs.
3. **Train/test split:** Randomly allocate 80% of policies to training and 20% to testing, using `set.seed(42)`.
4. **Frequency model — Poisson GLM:** Model claim counts with a log link and `log(exposure)` as an offset.
5. **Frequency comparator — Negative Binomial GLM:** Fit a Negative Binomial model to compare against Poisson, given the observed Poisson dispersion.
6. **Severity model — Gamma GLM:** Model average claim cost for policies with at least one claim, using a log link and claim-count weights.
7. **Pure premium:** Multiply predicted annual claim frequency by predicted average claim severity.
8. **Validation:** Evaluate test-set pricing using MAE, RMSE and the ratio of total predicted cost to total actual cost. Group test policies into five predicted-risk bands and compare predicted with observed cost per policy-year.
9. **Interpretation:** Exponentiate model coefficients to obtain multiplicative rating-factor relativities against the reference categories.

Reference categories are driver age category 3 and area C. Vehicle age and gender are treated as categorical factors.

## Results

### Dataset baseline

| Measure | Value |
|---|---:|
| Policies | 67,856 |
| Variables | 11 |
| Missing values | 0 |
| Claim frequency per policy-year | 0.1552476 |
| Average cost per claim | 1,886.693 |

### Frequency model comparison

The training-set AIC values were:

| Model | AIC |
|---|---:|
| Poisson | 27,912.53 |
| Negative Binomial | 27,871.84 |

The Negative Binomial model has the lower training AIC. The Poisson model's Pearson dispersion was approximately 1.377, indicating mild overdispersion relative to the Poisson assumption.

On the held-out test set, aggregate claim frequency was:

| Measure | Value |
|---|---:|
| Actual | 0.152535 |
| Poisson predicted | 0.1561675 |
| Negative Binomial predicted | 0.1565065 |

### Test-set pure-premium validation

| Metric | Poisson | Negative Binomial |
|---|---:|---:|
| MAE | 253.8349 | 254.1129 |
| RMSE | 1,146.902 | 1,146.924 |
| Predicted / actual aggregate cost | 0.9765892 | 0.9789089 |

The two models produce very similar test-set pricing results. Poisson is retained as the primary frequency model because its test-set pricing metrics are marginally better, while Negative Binomial remains a useful comparator because it has the lower training AIC. The differences are small and should not be interpreted as decisive evidence that one model is universally superior.

### Risk-band calibration

The test policies are split into five approximately equal-sized bands using the Poisson pure-premium predictions. Predicted cost per policy-year increases from the lowest to the highest band, showing that the model separates policies into different predicted risk levels.

Calibration is not uniform across the bands: the model under-predicts observed cost in bands 1 and 2 and over-predicts it in bands 4 and 5. This is an important limitation and is shown in `validation.png`.

### Rating-factor interpretation

Exponentiated coefficients are reported by the R script as multiplicative relativities relative to each model's reference categories. For example, the youngest driver category has an estimated frequency relativity of approximately 1.23 and a severity relativity of approximately 1.37, relative to driver age category 3, holding the other included factors constant.

These are model associations in this dataset, not causal effects or recommendations for real-world rating decisions.

## Visualisations

The R script generates the following PNG files in its working directory:

| File | Description |
|---|---|
| `frequency_by_age.png` | Observed claim frequency by driver age category |
| `claim_cost.png` | Histogram of positive claim costs on a log scale |
| `validation.png` | Predicted versus actual cost per policy-year across five test-set risk bands |

### Claim frequency by driver age

![Claim frequency by driver age](frequency_by_age.png)

### Claim cost distribution

![Claim cost distribution](claim_cost.png)

### Test-set calibration

![Predicted versus actual cost by risk band](validation.png)

## How to run

1. Install [R](https://www.r-project.org/) (RStudio is optional).
2. Open the repository folder as the working directory.
3. Run `insurance_claims_pricing.R`.

The script installs `insuranceData` and `MASS` if they are not already available. It then fits the models, prints the validation results and model relativities, and creates the three PNG charts in the working directory.

## Limitations

- Results are based on one random 80/20 train/test split; performance may vary with a different split.
- Risk-band calibration is uneven, especially in the lower and upper bands.
- The model uses a limited set of rating factors. Vehicle value and vehicle body type are not included.
- The analysis does not include expenses, commissions, profit margin, reinsurance, taxes or future claims inflation. The output is a **pure premium estimate**, not a complete commercial premium.
- Gender is included as an explanatory factor for this dataset. Its use in insurance pricing is subject to jurisdiction-specific regulation and fairness considerations.
- The results are educational and analytical; the model is not presented as production-ready pricing.

## Repository structure

```text
insurance-claims-pricing/
├── README.md
├── insurance_claims_pricing.R
├── frequency_by_age.png
├── claim_cost.png
└── validation.png
```

## Acknowledgement

The analysis uses the `dataCar` dataset distributed with the R package `insuranceData`.
