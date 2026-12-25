-- Q7. Where is delivery slow and shipping expensive?
-- Delivery time, late rate and freight burden by customer state (states with 500+ orders).
-- Skills: GROUP BY + HAVING, ratio metrics, DENSE_RANK.
SELECT
    customer_state,
    COUNT(*)                                                 AS delivered_orders,
    ROUND(AVG(delivery_days), 1)                             AS avg_delivery_days,
    ROUND(100.0 * AVG(is_late::int), 1)                      AS late_pct,
    ROUND(100 * SUM(freight_value) / SUM(items_value), 1)    AS freight_pct_of_price,
    ROUND(AVG(review_score), 2)                              AS avg_review,
    DENSE_RANK() OVER (ORDER BY AVG(delivery_days) DESC)     AS slowest_rank
FROM analytics.order_facts
WHERE order_status = 'delivered' AND delivered_ts IS NOT NULL AND in_window
GROUP BY customer_state
HAVING COUNT(*) >= 500
ORDER BY avg_delivery_days DESC, customer_state;
