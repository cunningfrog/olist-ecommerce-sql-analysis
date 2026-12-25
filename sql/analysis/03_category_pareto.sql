-- Q3. Which product categories drive revenue? (Pareto / 80-20 analysis)
-- Skills: aggregation, RANK, running total with SUM() OVER, share of total.
WITH cat AS (
    SELECT category,
           COUNT(DISTINCT order_id)    AS orders,
           SUM(price)                  AS revenue,
           ROUND(AVG(review_score), 2) AS avg_review
    FROM analytics.item_facts
    WHERE is_valid AND in_window
    GROUP BY category
),
ranked AS (
    SELECT *,
           RANK() OVER (ORDER BY revenue DESC)                        AS revenue_rank,
           100 * revenue / SUM(revenue) OVER ()                       AS share_pct,
           100 * SUM(revenue) OVER (ORDER BY revenue DESC, category)
               / SUM(revenue) OVER ()                                 AS cumulative_pct
    FROM cat
)
SELECT revenue_rank,
       category,
       orders,
       ROUND(revenue, 0)        AS revenue_brl,
       ROUND(share_pct, 2)      AS share_pct,
       ROUND(cumulative_pct, 2) AS cumulative_pct,
       avg_review
FROM ranked
ORDER BY revenue_rank, category;
