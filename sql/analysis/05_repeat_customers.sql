-- Q5. How valuable are repeat customers, and how long until they return?
-- Skills: ROW_NUMBER and LEAD windows, PERCENTILE_CONT, CTE chain.
WITH customer_orders AS (
    SELECT customer_unique_id,
           purchase_ts,
           order_value,
           ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY purchase_ts, order_id) AS order_n,
           LEAD(purchase_ts) OVER (PARTITION BY customer_unique_id ORDER BY purchase_ts, order_id) AS next_purchase_ts
    FROM analytics.order_facts
    WHERE is_valid AND in_window
),
per_customer AS (
    SELECT customer_unique_id,
           COUNT(*)         AS n_orders,
           SUM(order_value) AS lifetime_value
    FROM customer_orders
    GROUP BY customer_unique_id
),
second_purchase AS (
    SELECT EXTRACT(EPOCH FROM next_purchase_ts - purchase_ts) / 86400 AS days_to_second
    FROM customer_orders
    WHERE order_n = 1 AND next_purchase_ts IS NOT NULL
)
SELECT
    COUNT(*)                                                         AS customers,
    COUNT(*) FILTER (WHERE n_orders >= 2)                            AS repeat_customers,
    ROUND(100.0 * COUNT(*) FILTER (WHERE n_orders >= 2) / COUNT(*), 2) AS repeat_rate_pct,
    ROUND(100 * SUM(lifetime_value) FILTER (WHERE n_orders >= 2)
          / SUM(lifetime_value), 2)                                  AS repeat_revenue_share_pct,
    ROUND(AVG(lifetime_value) FILTER (WHERE n_orders = 1), 2)        AS avg_ltv_one_time_brl,
    ROUND(AVG(lifetime_value) FILTER (WHERE n_orders >= 2), 2)       AS avg_ltv_repeat_brl,
    (SELECT ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY days_to_second)::numeric, 1)
       FROM second_purchase)                                         AS median_days_to_2nd_order,
    (SELECT ROUND(100.0 * AVG((days_to_second < 1)::int), 1)
       FROM second_purchase)                                         AS pct_2nd_order_same_day,
    -- same-day "second orders" are mostly split checkouts, so also show the
    -- gap for customers who genuinely came back on a later day
    (SELECT ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY days_to_second)::numeric, 1)
       FROM second_purchase WHERE days_to_second >= 1)               AS median_days_to_return_excl_same_day
FROM per_customer;
