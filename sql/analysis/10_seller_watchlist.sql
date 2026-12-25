-- Q10. Which high-volume sellers have the worst customer experience?
-- Sellers with 100+ delivered orders, ranked by average review, with late rate
-- compared to the platform average.
-- Skills: multi-step CTE, HAVING, CROSS JOIN to a benchmark, ROW_NUMBER.
WITH seller_orders AS (
    -- one row per seller per order, so multi-item orders are not double counted
    SELECT DISTINCT seller_id, order_id, is_late, review_score
    FROM analytics.item_facts
    WHERE order_status = 'delivered' AND in_window
),
seller_stats AS (
    SELECT seller_id,
           COUNT(*)                                AS delivered_orders,
           ROUND(AVG(review_score), 2)             AS avg_review,
           ROUND(100.0 * AVG(is_late::int), 1)     AS late_pct
    FROM seller_orders
    GROUP BY seller_id
    HAVING COUNT(*) >= 100
),
platform AS (
    SELECT ROUND(AVG(review_score), 2)         AS platform_review,
           ROUND(100.0 * AVG(is_late::int), 1) AS platform_late_pct
    FROM seller_orders
)
SELECT ROW_NUMBER() OVER (ORDER BY s.avg_review, s.seller_id) AS worst_rank,
       LEFT(s.seller_id, 8) || '…'                            AS seller,
       s.delivered_orders,
       s.avg_review,
       p.platform_review,
       s.late_pct,
       p.platform_late_pct
FROM seller_stats s
CROSS JOIN platform p
ORDER BY s.avg_review, s.seller_id
LIMIT 10;
