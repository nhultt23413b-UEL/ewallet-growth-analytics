
-- Q3: Phân khúc RFM (05_q3_rfm.sql)
USE ewallet_analytics;
GO

WITH rfm_raw AS (
    SELECT
        user_id,
        DATEDIFF(DAY, CAST(MAX(txn_time) AS DATE), '2026-08-31') AS recency_days,
        COUNT(*)                                                 AS frequency,
        SUM(amount_vnd)                                          AS monetary
    FROM transactions
    WHERE status = 'success'
    GROUP BY user_id
),
scored AS (
    SELECT
        *,
        NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
        NTILE(5) OVER (ORDER BY frequency ASC)     AS f_score,
        NTILE(5) OVER (ORDER BY monetary ASC)      AS m_score
    FROM rfm_raw
),
segmented AS (
    SELECT
        *,
        CASE
            WHEN r_score >= 4 AND f_score >= 4             THEN 'Champions'
            WHEN r_score >= 3 AND f_score >= 3             THEN 'Loyal'
            WHEN r_score <= 2 AND (f_score + m_score) >= 7 THEN 'At Risk - High Value'
            WHEN r_score <= 2                              THEN 'Hibernating'
            ELSE 'Potential'
        END AS segment
    FROM scored
)
SELECT
    segment,
    COUNT(*)                  AS users,
    ROUND(AVG(monetary * 1.0), 0) AS avg_total_value_vnd,
    ROUND(AVG(frequency * 1.0), 1) AS avg_txn_count
FROM segmented
GROUP BY segment
ORDER BY users DESC;
