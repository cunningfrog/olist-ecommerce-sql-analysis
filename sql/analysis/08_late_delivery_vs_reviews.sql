-- Q8. How much does a late delivery hurt customer satisfaction?
-- Review score by how early or late the order arrived against the promised date.
-- Skills: CASE bucketing, ordered buckets, conditional percentages.
WITH bucketed AS (
    SELECT review_score,
           CASE
               WHEN days_late <= -10 THEN 1
               WHEN days_late <= -1  THEN 2
               WHEN days_late  =  0  THEN 3
               WHEN days_late <=  3  THEN 4
               WHEN days_late <=  7  THEN 5
               WHEN days_late <= 14  THEN 6
               ELSE                       7
           END AS bucket_order,
           CASE
               WHEN days_late <= -10 THEN '10+ days early'
               WHEN days_late <= -1  THEN '1-9 days early'
               WHEN days_late  =  0  THEN 'on the promised day'
               WHEN days_late <=  3  THEN '1-3 days late'
               WHEN days_late <=  7  THEN '4-7 days late'
               WHEN days_late <= 14  THEN '8-14 days late'
               ELSE                       '15+ days late'
           END AS delivery_vs_promise
    FROM analytics.order_facts
    WHERE order_status = 'delivered' AND delivered_ts IS NOT NULL
      AND review_score IS NOT NULL AND in_window
)
SELECT delivery_vs_promise,
       COUNT(*)                                          AS orders,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS share_of_orders_pct,
       ROUND(AVG(review_score), 2)                       AS avg_review,
       ROUND(100.0 * AVG((review_score = 1)::int), 1)    AS one_star_pct,
       ROUND(100.0 * AVG((review_score >= 4)::int), 1)   AS four_plus_star_pct
FROM bucketed
GROUP BY bucket_order, delivery_vs_promise
ORDER BY bucket_order;
