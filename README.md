# Customer Churn Analysis: SQL, Python & Power BI

End-to-end analysis of a telecom customer base: which customers leave, why, how much revenue it costs, and who to contact first.

**Tools:** Python (pandas, numpy) · MySQL · Power BI (DAX, Power Query)
**Dataset:** [Telco Customer Churn](https://www.kaggle.com/datasets/blastchar/telco-customer-churn) (7,043 customers, 21 columns)

![Overview](images/page1_overview.png)

## Business question
Churn costs the company recurring revenue. Which customers are most likely to leave, what drives it, and where should the retention team act first?

## Headline results

| Metric | Value |
|---|---|
| Customers | 7,043 |
| Churned | 1,869 (**26.5%**) |
| Monthly revenue lost | **$139,131** (30.5% of total) |
| Annualised revenue lost | **$1.67M** |

**What drives churn**

| Factor | Highest-risk group | Churn | Lowest-risk group | Churn |
|---|---|---|---|---|
| Contract | Month-to-month | 42.7% | Two year | 2.8% |
| Tenure | 0-12 months | 47.4% | 60+ months | 6.6% |
| Payment | Electronic check | 45.3% | Credit card (auto) | 15.2% |
| Internet | Fiber optic | 41.9% | No internet | 7.4% |

- Month-to-month customers are about 89% of all churners.
- 55% of churners leave in their first 12 months.
- Customers without Tech Support or Online Security churn at about 42%, versus about 15% with them. Streaming services make little difference.
- First-year month-to-month customers churn at 51.4% and account for $68.3K a month (49%) of lost revenue.
- Gender has almost no effect (26.9% vs 26.2%).

**Retention targets:** a simple 0-5 risk score (month-to-month, first year, electronic check, fiber, no tech support) separates churners well (AUC about 0.82). Customers scoring 4-5 are 23.5% of the base but 55% of churners. **628 active customers** fall in that group, worth **$49.6K a month ($595K a year)**.

## Recommendations
1. Offer incentives to move month-to-month customers onto 1-2 year contracts.
2. Run onboarding check-ins at months 1, 3 and 6.
3. Encourage automatic payment (credit for switching from electronic check).
4. Bundle Tech Support and Online Security with fiber plans.
5. Start outreach with the 628-customer priority list.

## Project workflow

| Step | File | What it does |
|---|---|---|
| 1. Clean | `notebooks/01_data_cleaning.ipynb` | Fixes `TotalCharges` (11 blanks, all new customers with tenure 0), adds `TenureGroup`, `ChargeGroup`, `ChurnStatus` |
| 2. Explore | `notebooks/02_eda_pandas_numpy.ipynb` | EDA with pandas and numpy only: segment churn, lift, Cramér's V, risk score, retention pool |
| 3. Query | `sql/customer_churn_analysis.sql` | 15+ business questions in MySQL: CTEs, window functions, segment and risk analysis |
| 4. Visualise | `powerbi/` | 4-page interactive dashboard, DAX measures and Power Query code |

## Dashboard pages

| Overview | Churn Drivers |
|---|---|
| ![Overview](images/page1_overview.png) | ![Drivers](images/page2_drivers.png) |

| Segments & Revenue | Retention Targets |
|---|---|
| ![Segments](images/page3_segments.png) | ![Retention](images/page4_retention.png) |

## Repository structure
```
customer-churn-analysis/
├── data/
│   ├── raw/                 original Kaggle file
│   └── processed/           cleaned_customer_churn.csv
├── notebooks/               cleaning + EDA
├── sql/                     MySQL analysis script
├── powerbi/                 .pbix, DAX, Power Query, build notes
├── images/                  dashboard screenshots
├── requirements.txt
└── README.md
```

## How to reproduce
1. `pip install -r requirements.txt`
2. Run the notebooks in `notebooks/` in order (paths are relative to that folder).
3. SQL: create the database and table with the script in `sql/`, then load `data/processed/cleaned_customer_churn.csv`.
4. Power BI: open `powerbi/customer_churn_dashboard.pbix`, or rebuild it using `powerbi/BUILD_GUIDE.md`.

## Limitations
- The data is a single snapshot, so there are no churn dates and no trend analysis.
- Findings are correlations, not causes. For example, fiber customers also pay more and lean towards month-to-month contracts.
- The risk score is rule-based and hasn't been validated on held-out data. A logistic regression or tree model would be the next step.

## Author
**Your Name** · [LinkedIn](https://www.linkedin.com/) · [Email](mailto:you@example.com)
