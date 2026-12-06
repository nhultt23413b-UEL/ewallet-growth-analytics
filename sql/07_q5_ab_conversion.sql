
-- Q5: A/B test, chuyển đổi trong 7 ngày đầu (07_q5_ab_conversion.sql)
USE ewallet_analytics;
GO

WITH cohort AS (
    SELECT user_id, signup_date, ab_group
    FROM users
    WHERE signup_date <= '2026-07-31'
),
conv AS (
    SELECT
        c.user_id,
        c.ab_group,
        MAX(CASE WHEN t.txn_time >= c.signup_date
                  AND t.txn_time <  DATEADD(DAY, 7, c.signup_date)
                 THEN 1 ELSE 0 END) AS converted_7d
    FROM cohort c
    LEFT JOIN transactions t
           ON t.user_id = c.user_id AND t.status = 'success'
    GROUP BY c.user_id, c.ab_group
)
SELECT
    ab_group,
    COUNT(*)                          AS users,
    SUM(converted_7d)                 AS converted,
    ROUND(AVG(converted_7d * 1.0), 4) AS conversion_rate
FROM conv
GROUP BY ab_group;
