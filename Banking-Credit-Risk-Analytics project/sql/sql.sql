CREATE DATABASE banking_risk_db
USE banking_risk_db

#1. EXECUTIVE PORTFOLIO KPIS
SELECT 
    COUNT(loan_id) AS total_applications,
    ROUND(SUM(amount), 2) AS total_loan_exposure,
    ROUND(AVG(amount), 2) AS avg_loan_amount,
    SUM(CASE WHEN `default` = 'yes' THEN 1 ELSE 0 END) AS defaulted_loans,
    ROUND(SUM(CASE WHEN `default` = 'yes' THEN 1.0 ELSE 0 END) / COUNT(*) * 100, 2) AS default_rate_pct,
    ROUND(SUM(CASE WHEN `default` = 'yes' THEN amount ELSE 0 END), 2) AS exposure_at_default
FROM german_credit_risk;


#2. DEFAULT RISK BY CHECKING ACCOUNT BALANCE
SELECT 
    checking_balance,
    COUNT(loan_id) AS total_loans,
    ROUND(SUM(amount), 2) AS total_exposure,
    SUM(CASE WHEN `default` = 'yes' THEN 1 ELSE 0 END) AS defaults,
    ROUND(SUM(CASE WHEN `default` = 'yes' THEN 1.0 ELSE 0 END) / COUNT(*) * 100, 2) AS default_rate_pct
FROM german_credit_risk
GROUP BY checking_balance
ORDER BY default_rate_pct DESC;

#3. DEFAULT RISK BY LOAN PURPOSE & AVERAGE TENURE
SELECT 
    purpose,
    COUNT(loan_id) AS total_loans,
    ROUND(AVG(months_loan_duration), 1) AS avg_duration_months,
    ROUND(SUM(amount), 2) AS total_exposure,
    ROUND(SUM(CASE WHEN `default` = 'yes' THEN 1.0 ELSE 0 END) / COUNT(*) * 100, 2) AS default_rate_pct
FROM german_credit_risk
GROUP BY purpose
ORDER BY default_rate_pct DESC;

#4. CREDIT HISTORY & SAVINGS BALANCE RISK MATRIX
SELECT 
    credit_history,
    savings_balance,
    COUNT(loan_id) AS loan_count,
    ROUND(SUM(CASE WHEN `default` = 'yes' THEN 1.0 ELSE 0 END) / COUNT(*) * 100, 2) AS default_rate_pct
FROM german_credit_risk
GROUP BY credit_history, savings_balance
ORDER BY default_rate_pct DESC;

#5. DEFAULT RATE BY AGE BRACKET (CTE + CASE BUCKETING)
WITH age_groups AS (
    SELECT 
        loan_id,
        amount,
        `default`,
        CASE 
            WHEN age < 25 THEN 'Under 25 (Young)'
            WHEN age BETWEEN 25 AND 35 THEN '25-35 (Early Career)'
            WHEN age BETWEEN 36 AND 50 THEN '36-50 (Mid Career)'
            ELSE '50+ (Senior)'
        END AS age_bracket
    FROM german_credit_risk
)
SELECT 
    age_bracket,
    COUNT(loan_id) AS total_borrowers,
    ROUND(AVG(amount), 2) AS avg_loan_size,
    ROUND(SUM(CASE WHEN `default` = 'yes' THEN 1.0 ELSE 0 END) / COUNT(*) * 100, 2) AS default_rate_pct
FROM age_groups
GROUP BY age_bracket
ORDER BY default_rate_pct DESC;

#6. TOP 3 HIGHEST-RISK / LARGEST DEFAULTED LOANS PER PURPOSE (WINDOW FUNCTION)
WITH ranked_defaults AS (
    SELECT 
        loan_id,
        purpose,
        amount,
        months_loan_duration,
        checking_balance,
        DENSE_RANK() OVER(PARTITION BY purpose ORDER BY amount DESC) AS exposure_rank
    FROM german_credit_risk
    WHERE `default` = 'yes'
)
SELECT *
FROM ranked_defaults
WHERE exposure_rank <= 3
ORDER BY purpose, exposure_rank;