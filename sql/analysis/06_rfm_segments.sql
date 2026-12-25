-- Q6. Who are the best customers? RFM segmentation.
-- Recency and Monetary are scored 1-5 with NTILE; Frequency is scored on raw
-- order counts because 97% of customers order only once (quintiles would be noise).
-- Snapshot date = day after the last order in the window (2018-09-01).
-- Skills: NTILE, CASE-based segmentation, share of total.
WITH base AS (
    SELECT customer_unique_id,
           DATE '2018-09-01' - MAX(purchase_ts)::date AS recency_days,
           COUNT(*)                                    AS frequency,
           SUM(order_value)                            AS monetary
    FROM analytics.order_facts
    WHERE is_valid AND in_window
    GROUP BY customer_unique_id
),
scored AS (
    SELECT *,
           NTILE(5) OVER (ORDER BY recency_days DESC, customer_unique_id) AS r_score,
           CASE WHEN frequency >= 3 THEN 5 WHEN frequency = 2 THEN 4 ELSE 1 END AS f_score,
           NTILE(5) OVER (ORDER BY monetary, customer_unique_id)          AS m_score
    FROM base
),
segmented AS (
    SELECT *,
           CASE
               WHEN f_score >= 4 AND r_score >= 4                 THEN 'Loyal - active'
               WHEN f_score >= 4                                  THEN 'Loyal - lapsing'
               WHEN r_score >= 4 AND m_score >= 4                 THEN 'New high spenders'
               WHEN r_score >= 4                                  THEN 'New low spenders'
               WHEN r_score <= 2 AND m_score >= 4                 THEN 'Lost high spenders'
               WHEN r_score <= 2                                  THEN 'Lost low spenders'
               ELSE                                                    'Needs attention'
           END AS segment
    FROM scored
)
SELECT segment,
       COUNT(*)                                             AS customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)   AS customer_share_pct,
       ROUND(100 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 2) AS revenue_share_pct,
       ROUND(AVG(monetary), 2)                              AS avg_spend_brl,
       ROUND(AVG(recency_days), 0)                          AS avg_recency_days
FROM segmented
GROUP BY segment
ORDER BY revenue_share_pct DESC, segment;
