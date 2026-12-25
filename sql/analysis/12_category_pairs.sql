-- Q12. Which categories are bought together? (market-basket analysis)
-- Pairs of different categories in the same order, with support and lift
-- (lift > 1 means bought together more often than chance).
-- Skills: self-join with a < condition to avoid duplicate pairs, lift calculation.
WITH order_cats AS (
    SELECT DISTINCT order_id, category
    FROM analytics.item_facts
    WHERE is_valid AND in_window AND category <> 'unknown'
),
n AS (SELECT COUNT(DISTINCT order_id)::numeric AS orders FROM order_cats),
cat_freq AS (
    SELECT category, COUNT(*) AS orders FROM order_cats GROUP BY category
),
pairs AS (
    SELECT a.category AS category_a, b.category AS category_b, COUNT(*) AS together
    FROM order_cats a
    JOIN order_cats b ON a.order_id = b.order_id AND a.category < b.category
    GROUP BY a.category, b.category
)
SELECT p.category_a,
       p.category_b,
       p.together                                         AS orders_together,
       ROUND(100 * p.together / n.orders, 3)              AS support_pct,
       ROUND(p.together * n.orders / (fa.orders * fb.orders), 2) AS lift,
       ROUND(100.0 * p.together / SUM(p.together) OVER (), 1) AS share_of_all_pairs_pct
FROM pairs p
CROSS JOIN n
JOIN cat_freq fa ON fa.category = p.category_a
JOIN cat_freq fb ON fb.category = p.category_b
ORDER BY orders_together DESC, category_a, category_b
LIMIT 10;
