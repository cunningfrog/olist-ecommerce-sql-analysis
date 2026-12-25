-- Q13. When do customers shop? Orders by weekday and time of day.
-- Skills: EXTRACT, pivot with FILTER, window share.
SELECT
    TO_CHAR(purchase_ts, 'ID')  AS weekday_n,
    TO_CHAR(purchase_ts, 'Dy')  AS weekday,
    COUNT(*)                                                         AS orders,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)               AS share_pct,
    COUNT(*) FILTER (WHERE EXTRACT(HOUR FROM purchase_ts) BETWEEN 0 AND 5)   AS night_00_06,
    COUNT(*) FILTER (WHERE EXTRACT(HOUR FROM purchase_ts) BETWEEN 6 AND 11)  AS morning_06_12,
    COUNT(*) FILTER (WHERE EXTRACT(HOUR FROM purchase_ts) BETWEEN 12 AND 17) AS afternoon_12_18,
    COUNT(*) FILTER (WHERE EXTRACT(HOUR FROM purchase_ts) BETWEEN 18 AND 23) AS evening_18_24
FROM analytics.order_facts
WHERE is_valid AND in_window
GROUP BY 1, 2
ORDER BY 1;
