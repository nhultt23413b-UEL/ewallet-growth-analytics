-- Q1: Activation và thời gian đến giao dịch đầu (03_q1_activation.sql)

USE ewallet_analytics;
GO

WITH first_txn AS (
    SELECT user_id, MIN(txn_time) AS first_txn_time
    FROM transactions
    WHERE status = 'success'
    GROUP BY user_id
),
cohort AS (
    SELECT * FROM users WHERE signup_date <= '2026-07-31'
)
SELECT
    COUNT(c.user_id)                                             AS total_users,
    COUNT(f.user_id)                                             AS activated_users,
    ROUND(100.0 * COUNT(f.user_id) / COUNT(c.user_id), 2)        AS activation_rate_pct,
    ROUND(AVG(DATEDIFF(HOUR, c.signup_date, f.first_txn_time) / 24.0), 2)
                                                                 AS avg_days_to_first_txn
FROM cohort c
LEFT JOIN first_txn f ON c.user_id = f.user_id;
