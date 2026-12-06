-- Q2: Retention D7 và D30 theo nhóm A/B (04_q2_retention.sql)
USE ewallet_analytics;
GO

WITH cohort AS (
    SELECT user_id, signup_date, ab_group
    FROM users
    WHERE signup_date <= '2026-07-31'
),
flags AS (
    SELECT
        c.user_id,
        c.ab_group,
        MAX(CASE WHEN t.txn_time >= DATEADD(DAY, 7, c.signup_date)
                  AND t.txn_time <  DATEADD(DAY, 8, c.signup_date)
                 THEN 1 ELSE 0 END) AS d7,
        MAX(CASE WHEN t.txn_time >= DATEADD(DAY, 30, c.signup_date)
                  AND t.txn_time <  DATEADD(DAY, 31, c.signup_date)
                 THEN 1 ELSE 0 END) AS d30
    FROM cohort c
    LEFT JOIN transactions t
           ON t.user_id = c.user_id AND t.status = 'success'
    GROUP BY c.user_id, c.ab_group
)
SELECT
    ab_group,
    COUNT(*)                      AS users,
    ROUND(100.0 * AVG(d7 * 1.0), 2)  AS d7_retention_pct,
    ROUND(100.0 * AVG(d30 * 1.0), 2) AS d30_retention_pct
FROM flags
GROUP BY ab_group;
