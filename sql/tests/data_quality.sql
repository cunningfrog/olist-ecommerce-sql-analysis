-- =====================================================================
-- data_quality.sql : checks that the load and the analytics layer are
-- sound. Prints every check, then fails (non-zero exit) if any fails.
-- =====================================================================
\set ON_ERROR_STOP on
SET client_min_messages = warning;

DROP TABLE IF EXISTS pg_temp.dq_checks;
CREATE TEMP TABLE dq_checks AS
SELECT * FROM (VALUES
    ('orders loaded (99,441 rows)',
        (SELECT COUNT(*) FROM raw.orders) = 99441),
    ('order items loaded (112,650 rows)',
        (SELECT COUNT(*) FROM raw.order_items) = 112650),
    ('payments loaded (103,886 rows)',
        (SELECT COUNT(*) FROM raw.order_payments) = 103886),
    ('reviews loaded (99,224 rows)',
        (SELECT COUNT(*) FROM raw.order_reviews) = 99224),
    ('order_facts has exactly one row per order',
        (SELECT COUNT(*) FROM analytics.order_facts) = (SELECT COUNT(*) FROM raw.orders)),
    ('every product maps to a category',
        NOT EXISTS (SELECT 1 FROM analytics.dim_products WHERE category IS NULL)),
    ('no negative prices or freight',
        NOT EXISTS (SELECT 1 FROM raw.order_items WHERE price < 0 OR freight_value < 0)),
    ('delivered orders have a delivery date (all but 8)',
        (SELECT COUNT(*) FROM raw.orders
          WHERE order_status = 'delivered' AND order_delivered_customer_date IS NULL) <= 8),
    ('payments match item value within R$1 for 99%+ of orders with items',
        (SELECT AVG((ABS(payment_value - order_value) <= 1)::int)
           FROM analytics.order_facts WHERE item_count > 0 AND payment_value IS NOT NULL) >= 0.99),
    ('purchase dates fall in Sep 2016 - Oct 2018',
        (SELECT MIN(purchase_ts) >= '2016-09-01' AND MAX(purchase_ts) < '2018-11-01'
           FROM analytics.order_facts))
) AS t(check_name, passed);

SELECT check_name, CASE WHEN passed THEN 'PASS' ELSE 'FAIL' END AS result
FROM dq_checks ORDER BY check_name;

DO $$
DECLARE n_failed int;
BEGIN
    SELECT COUNT(*) INTO n_failed FROM dq_checks WHERE NOT passed;
    IF n_failed > 0 THEN
        RAISE EXCEPTION '% data quality check(s) failed', n_failed;
    END IF;
END $$;
