-- Q1. What is the overall churn rate?
SELECT
    COUNT(*) AS total_customers,
    SUM(ChurnStatus) AS churned_customers,
    COUNT(*) - SUM(ChurnStatus) AS retained_customers,
    ROUND(SUM(ChurnStatus) * 100.0 / COUNT(*), 2) AS churn_rate_pct
FROM customers;

-- Q2. How much monthly revenue has been lost to churn?
SELECT
    ROUND(SUM(MonthlyCharges), 2) AS total_monthly_revenue,
    ROUND(SUM(CASE WHEN ChurnStatus = 1 THEN MonthlyCharges ELSE 0 END), 2) AS monthly_revenue_lost,
    ROUND(SUM(CASE WHEN ChurnStatus = 1 THEN MonthlyCharges ELSE 0 END)
          * 100.0 / SUM(MonthlyCharges), 2) AS revenue_lost_pct,
    ROUND(SUM(CASE WHEN ChurnStatus = 1 THEN MonthlyCharges ELSE 0 END) * 12, 2) AS annualised_revenue_lost
FROM customers;

-- Q3. Which contract type has the highest churn rate?
SELECT
    Contract,
    COUNT(*) AS total_customers,
    SUM(ChurnStatus) AS churned_customers,
    ROUND(SUM(ChurnStatus) * 100.0 / COUNT(*), 2) AS churn_rate_pct,
    ROUND(SUM(ChurnStatus) * 100.0
          / (SELECT SUM(ChurnStatus) FROM customers), 2) AS share_of_all_churn_pct
FROM customers
GROUP BY Contract
ORDER BY churn_rate_pct DESC;

-- Q4. Which payment method has the highest churn rate?
SELECT
    PaymentMethod,
    COUNT(*) AS total_customers,
    SUM(ChurnStatus) AS churned_customers,
    ROUND(SUM(ChurnStatus) * 100.0 / COUNT(*), 2) AS churn_rate_pct
FROM customers
GROUP BY PaymentMethod
ORDER BY churn_rate_pct DESC;

-- Q5. Which tenure group has the highest churn rate?
SELECT
    TenureGroup,
    COUNT(*) AS total_customers,
    SUM(ChurnStatus) AS churned_customers,
    ROUND(SUM(ChurnStatus) * 100.0 / COUNT(*), 2) AS churn_rate_pct
FROM customers
GROUP BY TenureGroup
ORDER BY churn_rate_pct DESC;

-- Q6. Does internet service type influence churn?
SELECT
    InternetService,
    COUNT(*) AS total_customers,
    SUM(ChurnStatus) AS churned_customers,
    ROUND(SUM(ChurnStatus) * 100.0 / COUNT(*), 2) AS churn_rate_pct,
    ROUND(AVG(MonthlyCharges), 2) AS avg_monthly_charges
FROM customers
GROUP BY InternetService
ORDER BY churn_rate_pct DESC;

-- Q7. Churn among senior citizens vs. non-seniors
SELECT
    CASE WHEN SeniorCitizen = 1 THEN 'Senior Citizen' ELSE 'Non-Senior Citizen' END AS customer_category,
    COUNT(*) AS total_customers,
    SUM(ChurnStatus) AS churned_customers,
    ROUND(SUM(ChurnStatus) * 100.0 / COUNT(*), 2) AS churn_rate_pct
FROM customers
GROUP BY customer_category
ORDER BY churn_rate_pct DESC;

-- Q8. Churned vs. retained customers: charges and tenure
SELECT
    Churn,
    COUNT(*) AS total_customers,
    ROUND(AVG(MonthlyCharges), 2) AS avg_monthly_charges,
    ROUND(AVG(TotalCharges), 2) AS avg_total_charges,
    ROUND(AVG(tenure), 2) AS avg_tenure_months
FROM customers
GROUP BY Churn;

-- Q9. Which segments generate the most monthly revenue from ACTIVE customers?
SELECT
    Contract,
    InternetService,
    COUNT(*) AS active_customers,
    ROUND(SUM(MonthlyCharges), 2) AS monthly_revenue,
    ROUND(SUM(MonthlyCharges) * 100.0 /
          (SELECT SUM(MonthlyCharges) FROM customers WHERE ChurnStatus = 0), 2) AS pct_of_active_revenue
FROM customers
WHERE ChurnStatus = 0
GROUP BY Contract, InternetService
ORDER BY monthly_revenue DESC;

-- Q9b. Top 10 individual active customers by monthly charge
SELECT customerID, Contract, InternetService, tenure, MonthlyCharges
FROM customers
WHERE ChurnStatus = 0
ORDER BY MonthlyCharges DESC, tenure DESC
LIMIT 10;

-- Q10. Segments with BOTH above-average churn AND above-average charges
SELECT
    Contract,
    TenureGroup,
    COUNT(*) AS total_customers,
    ROUND(AVG(MonthlyCharges), 2) AS avg_monthly_charges,
    ROUND(SUM(ChurnStatus) * 100.0 / COUNT(*), 2) AS churn_rate_pct,
    ROUND(SUM(CASE WHEN ChurnStatus = 1 THEN MonthlyCharges ELSE 0 END), 2) AS monthly_revenue_lost
FROM customers
GROUP BY Contract, TenureGroup
HAVING COUNT(*) >= 30
   AND AVG(MonthlyCharges) > (SELECT AVG(MonthlyCharges) FROM customers)
   AND SUM(ChurnStatus) * 1.0 / COUNT(*) > (SELECT AVG(ChurnStatus) FROM customers)
ORDER BY monthly_revenue_lost DESC;

-- Q11. Rank contract types by churn rate (window function)
--      and payment methods within each contract
WITH contract_analysis AS (
    SELECT
        Contract,
        COUNT(*) AS total_customers,
        SUM(ChurnStatus) AS churned_customers,
        ROUND(SUM(ChurnStatus) * 100.0 / COUNT(*), 2) AS churn_rate_pct
    FROM customers
    GROUP BY Contract
)
SELECT
    Contract, total_customers, churned_customers, churn_rate_pct,
    DENSE_RANK() OVER (ORDER BY churn_rate_pct DESC) AS churn_rank
FROM contract_analysis;

-- Q11b. Payment-method ranking inside each contract
WITH pay AS (
    SELECT
        Contract, PaymentMethod,
        COUNT(*) AS total_customers,
        ROUND(SUM(ChurnStatus) * 100.0 / COUNT(*), 2) AS churn_rate_pct
    FROM customers
    GROUP BY Contract, PaymentMethod
)
SELECT
    Contract, PaymentMethod, total_customers, churn_rate_pct,
    RANK() OVER (PARTITION BY Contract ORDER BY churn_rate_pct DESC) AS rank_in_contract
FROM pay
ORDER BY Contract, rank_in_contract;

-- Q12. Retention target list: ACTIVE customers matching the highest-risk
--      profile (month-to-month, first-year tenure)
SELECT
    customerID, tenure, Contract, InternetService, TechSupport,
    PaymentMethod, MonthlyCharges
FROM customers
WHERE ChurnStatus = 0
  AND tenure <= 12
  AND Contract = 'Month-to-month'
ORDER BY MonthlyCharges DESC, tenure ASC;

-- Q12b. Size of that at-risk pool
SELECT
    COUNT(*) AS active_at_risk_customers,
    ROUND(SUM(MonthlyCharges), 2) AS monthly_revenue_at_risk,
    ROUND(SUM(MonthlyCharges) * 12, 2) AS annual_revenue_at_risk
FROM customers
WHERE ChurnStatus = 0
  AND tenure <= 12
  AND Contract = 'Month-to-month';
  
-- Q13. Add-on service adoption and its link to churn
--      (internet customers only; "No internet service" excluded)
SELECT service_name,
       SUM(has_service) AS subscribers,
       ROUND(SUM(has_service) * 100.0 / COUNT(*), 2) AS adoption_pct,
       ROUND(SUM(CASE WHEN has_service = 1 THEN ChurnStatus END) * 100.0
             / SUM(has_service), 2) AS churn_pct_with_service,
       ROUND(SUM(CASE WHEN has_service = 0 THEN ChurnStatus END) * 100.0
             / (COUNT(*) - SUM(has_service)), 2) AS churn_pct_without_service
FROM (
    SELECT 'Online Security'   AS service_name, (OnlineSecurity   = 'Yes') AS has_service, ChurnStatus FROM customers WHERE InternetService <> 'No'
    UNION ALL
    SELECT 'Online Backup',      (OnlineBackup     = 'Yes'), ChurnStatus FROM customers WHERE InternetService <> 'No'
    UNION ALL
    SELECT 'Device Protection',  (DeviceProtection = 'Yes'), ChurnStatus FROM customers WHERE InternetService <> 'No'
    UNION ALL
    SELECT 'Tech Support',       (TechSupport      = 'Yes'), ChurnStatus FROM customers WHERE InternetService <> 'No'
    UNION ALL
    SELECT 'Streaming TV',       (StreamingTV      = 'Yes'), ChurnStatus FROM customers WHERE InternetService <> 'No'
    UNION ALL
    SELECT 'Streaming Movies',   (StreamingMovies  = 'Yes'), ChurnStatus FROM customers WHERE InternetService <> 'No'
) s
GROUP BY service_name
ORDER BY adoption_pct DESC;

-- Q14. Riskiest combinations: contract x internet x payment method
SELECT
    Contract, InternetService, PaymentMethod,
    COUNT(*) AS total_customers,
    ROUND(SUM(ChurnStatus) * 100.0 / COUNT(*), 2) AS churn_rate_pct,
    ROUND(SUM(CASE WHEN ChurnStatus = 1 THEN MonthlyCharges ELSE 0 END), 2) AS monthly_revenue_lost
FROM customers
GROUP BY Contract, InternetService, PaymentMethod
HAVING COUNT(*) >= 30
ORDER BY churn_rate_pct DESC
LIMIT 10;

-- Q15. Simple churn-risk score (0-5) and how well it separates churners
--      +1 each: month-to-month, tenure <= 12, electronic check,
--               fiber optic, no tech support (internet customers)
WITH scored AS (
    SELECT
        customerID, ChurnStatus, MonthlyCharges,
        (Contract = 'Month-to-month')
      + (tenure <= 12)
      + (PaymentMethod = 'Electronic check')
      + (InternetService = 'Fiber optic')
      + (TechSupport = 'No') AS risk_score
    FROM customers
)
SELECT
    risk_score,
    COUNT(*) AS total_customers,
    SUM(ChurnStatus) AS churned_customers,
    ROUND(SUM(ChurnStatus) * 100.0 / COUNT(*), 2) AS churn_rate_pct
FROM scored
GROUP BY risk_score
ORDER BY risk_score DESC;

-- Q15b. Active customers with a score of 4 or 5: the priority retention list
WITH scored AS (
    SELECT
        customerID, ChurnStatus, MonthlyCharges,
        (Contract = 'Month-to-month')
      + (tenure <= 12)
      + (PaymentMethod = 'Electronic check')
      + (InternetService = 'Fiber optic')
      + (TechSupport = 'No') AS risk_score
    FROM customers
)
SELECT
    COUNT(*) AS priority_customers,
    ROUND(SUM(MonthlyCharges), 2) AS monthly_revenue_at_risk
FROM scored
WHERE ChurnStatus = 0 AND risk_score >= 4;
