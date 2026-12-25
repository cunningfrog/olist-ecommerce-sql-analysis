-- Q1. What does the business look like at a glance?
-- Headline KPIs for Jan 2017 - Aug 2018 (valid = not canceled/unavailable).
-- Skills: conditional aggregation with FILTER, scalar subqueries.
SELECT
    COUNT(*)                                                  AS orders,
    COUNT(DISTINCT customer_unique_id)                        AS customers,
    (SELECT COUNT(DISTINCT seller_id)
       FROM analytics.item_facts WHERE is_valid AND in_window) AS active_sellers,
    ROUND(SUM(order_value), 0)                                AS gmv_brl,
    ROUND(AVG(order_value), 2)                                AS avg_order_value_brl,
    ROUND(AVG(item_count), 2)                                 AS avg_items_per_order,
    ROUND(AVG(review_score), 2)                               AS avg_review_score,
    ROUND(100.0 * AVG((NOT is_late)::int)
          FILTER (WHERE delivered_ts IS NOT NULL), 1)         AS on_time_delivery_pct,
    ROUND(AVG(delivery_days), 1)                              AS avg_delivery_days,
    ROUND(100.0 * AVG((item_count >= 2)::int), 1)             AS multi_item_order_pct,
    (SELECT ROUND(100.0 * AVG((n_cat >= 2)::int), 1)
       FROM (SELECT order_id, COUNT(DISTINCT category) AS n_cat
               FROM analytics.item_facts
              WHERE is_valid AND in_window
              GROUP BY order_id) c)                          AS multi_category_order_pct
FROM analytics.order_facts
WHERE is_valid AND in_window;
