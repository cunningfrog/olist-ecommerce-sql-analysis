-- Q2. How is revenue growing month over month?
-- Monthly GMV, orders and AOV with MoM and YoY growth and a 3-month moving average.
-- Skills: CTE, LAG window function, moving average with a ROWS frame.
WITH monthly AS (
    SELECT purchase_month,
           COUNT(*)          AS orders,
           SUM(order_value)  AS gmv
    FROM analytics.order_facts
    WHERE is_valid AND in_window
    GROUP BY purchase_month
)
SELECT
    TO_CHAR(purchase_month, 'YYYY-MM')                                  AS month,
    orders,
    ROUND(gmv, 0)                                                       AS gmv_brl,
    ROUND(gmv / orders, 2)                                              AS aov_brl,
    ROUND(100 * (gmv / LAG(gmv) OVER w - 1), 1)                         AS gmv_mom_pct,
    ROUND(100 * (gmv / LAG(gmv, 12) OVER w - 1), 1)                     AS gmv_yoy_pct,
    ROUND(AVG(gmv) OVER (w ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 0) AS gmv_3m_avg_brl
FROM monthly
WINDOW w AS (ORDER BY purchase_month)
ORDER BY purchase_month;
