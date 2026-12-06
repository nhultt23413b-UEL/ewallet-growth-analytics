
-- Q4: Dịch vụ đầu tiên và khả năng dùng nhiều dịch vụ (06_q4_first_service.sql)
USE ewallet_analytics;
GO

WITH ordered AS (
    SELECT
        user_id,
        service,
        ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY txn_time) AS rn
    FROM transactions
    WHERE status = 'success'
),
first_service AS (
    SELECT user_id, service AS first_service
    FROM ordered
    WHERE rn = 1
),
service_count AS (
    SELECT user_id, COUNT(DISTINCT service) AS n_services
    FROM transactions
    WHERE status = 'success'
    GROUP BY user_id
)
SELECT
    f.first_service,
    COUNT(*)                                                          AS users,
    ROUND(100.0 * AVG(CASE WHEN s.n_services >= 2 THEN 1.0 ELSE 0.0 END), 1) AS multi_service_pct
FROM first_service f
JOIN service_count s ON f.user_id = s.user_id
GROUP BY f.first_service
ORDER BY multi_service_pct DESC;
