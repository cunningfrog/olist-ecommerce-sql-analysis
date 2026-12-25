-- Q4. Do customers come back? Monthly acquisition-cohort retention.
-- A cohort is the month of a customer's first purchase; retention is the share
-- of the cohort that ordered again N months later (N = 1..6).
-- Skills: MIN() OVER (PARTITION BY), date arithmetic, cohort pivot with FILTER.
WITH orders AS (
    SELECT customer_unique_id,
           purchase_month,
           MIN(purchase_month) OVER (PARTITION BY customer_unique_id) AS cohort_month
    FROM analytics.order_facts
    WHERE is_valid AND in_window
),
activity AS (
    SELECT DISTINCT
           customer_unique_id,
           cohort_month,
           (EXTRACT(YEAR FROM AGE(purchase_month, cohort_month)) * 12
            + EXTRACT(MONTH FROM AGE(purchase_month, cohort_month)))::int AS month_n
    FROM orders
),
cohorts AS (
    SELECT cohort_month,
           COUNT(DISTINCT customer_unique_id) FILTER (WHERE month_n = 0) AS cohort_size,
           COUNT(DISTINCT customer_unique_id) FILTER (WHERE month_n = 1) AS m1,
           COUNT(DISTINCT customer_unique_id) FILTER (WHERE month_n = 2) AS m2,
           COUNT(DISTINCT customer_unique_id) FILTER (WHERE month_n = 3) AS m3,
           COUNT(DISTINCT customer_unique_id) FILTER (WHERE month_n = 4) AS m4,
           COUNT(DISTINCT customer_unique_id) FILTER (WHERE month_n = 5) AS m5,
           COUNT(DISTINCT customer_unique_id) FILTER (WHERE month_n = 6) AS m6,
           MAX(month_n) AS max_n
    FROM activity
    GROUP BY cohort_month
)
SELECT TO_CHAR(cohort_month, 'YYYY-MM') AS cohort,
       cohort_size,
       -- NULL where the cohort is too young for that month to exist in the data
       CASE WHEN cohort_month + INTERVAL '1 month' < '2018-09-01' THEN ROUND(100.0 * m1 / cohort_size, 2) END AS m1_pct,
       CASE WHEN cohort_month + INTERVAL '2 month' < '2018-09-01' THEN ROUND(100.0 * m2 / cohort_size, 2) END AS m2_pct,
       CASE WHEN cohort_month + INTERVAL '3 month' < '2018-09-01' THEN ROUND(100.0 * m3 / cohort_size, 2) END AS m3_pct,
       CASE WHEN cohort_month + INTERVAL '4 month' < '2018-09-01' THEN ROUND(100.0 * m4 / cohort_size, 2) END AS m4_pct,
       CASE WHEN cohort_month + INTERVAL '5 month' < '2018-09-01' THEN ROUND(100.0 * m5 / cohort_size, 2) END AS m5_pct,
       CASE WHEN cohort_month + INTERVAL '6 month' < '2018-09-01' THEN ROUND(100.0 * m6 / cohort_size, 2) END AS m6_pct
FROM cohorts
ORDER BY cohort_month;
