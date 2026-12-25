-- Q11. How do customers pay, and do installments go with bigger baskets?
-- Skills: GROUPING SETS for subtotals, CASE bucketing.
WITH paid AS (
    SELECT main_payment_type,
           CASE
               WHEN main_payment_type <> 'credit_card' THEN 'n/a'
               WHEN installments <= 1  THEN '1 (paid in full)'
               WHEN installments <= 3  THEN '2-3'
               WHEN installments <= 6  THEN '4-6'
               ELSE                         '7+'
           END AS installments_bucket,
           order_value
    FROM analytics.order_facts
    WHERE is_valid AND in_window AND main_payment_type IS NOT NULL
      AND main_payment_type <> 'not_defined'
)
SELECT COALESCE(main_payment_type, 'ALL')        AS payment_type,
       COALESCE(installments_bucket, 'all')      AS installments,
       COUNT(*)                                  AS orders,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM paid), 1) AS share_pct,
       ROUND(AVG(order_value), 2)                AS avg_order_value_brl
FROM paid
GROUP BY GROUPING SETS ((main_payment_type), (main_payment_type, installments_bucket), ())
HAVING NOT (main_payment_type <> 'credit_card' AND installments_bucket IS NOT NULL)
ORDER BY GROUPING(main_payment_type), payment_type,
         GROUPING(installments_bucket) DESC, installments;
