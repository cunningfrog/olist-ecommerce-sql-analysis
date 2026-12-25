-- Q9. How concentrated is the marketplace, and which big sellers hurt the experience?
-- Part A: GMV share of seller tiers (top 1% / next 9% / rest).
-- Part B is in 10_seller_watchlist.sql.
-- Skills: PERCENT_RANK, tiering with CASE, share of total.
WITH seller_rev AS (
    SELECT seller_id, SUM(price) AS revenue, COUNT(DISTINCT order_id) AS orders
    FROM analytics.item_facts
    WHERE is_valid AND in_window
    GROUP BY seller_id
),
tiered AS (
    SELECT *,
           CASE
               WHEN PERCENT_RANK() OVER (ORDER BY revenue DESC, seller_id) < 0.01 THEN '1. top 1%'
               WHEN PERCENT_RANK() OVER (ORDER BY revenue DESC, seller_id) < 0.10 THEN '2. next 9%'
               WHEN PERCENT_RANK() OVER (ORDER BY revenue DESC, seller_id) < 0.50 THEN '3. next 40%'
               ELSE '4. bottom 50%'
           END AS tier
    FROM seller_rev
)
SELECT tier,
       COUNT(*)                                                    AS sellers,
       SUM(orders)                                                 AS orders,
       ROUND(SUM(revenue), 0)                                      AS revenue_brl,
       ROUND(100 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 1)    AS revenue_share_pct,
       ROUND(AVG(revenue), 0)                                      AS avg_revenue_per_seller_brl
FROM tiered
GROUP BY tier
ORDER BY tier;
