-- =====================================================================
-- 03_analytics.sql : cleaned analytics layer used by every analysis query
--   analytics.dim_products  - products with English category names
--   analytics.order_facts   - one row per order with value, delivery
--                             and review metrics (the main fact table)
-- =====================================================================
SET client_min_messages = warning;
DROP SCHEMA IF EXISTS analytics CASCADE;
CREATE SCHEMA analytics;

-- Two Portuguese categories are missing from the translation file and
-- ~600 products have no category at all; handle both explicitly.
CREATE TABLE analytics.dim_products AS
SELECT
    p.product_id,
    COALESCE(
        t.product_category_name_english,
        CASE p.product_category_name
            WHEN 'pc_gamer' THEN 'pc_gamer'
            WHEN 'portateis_cozinha_e_preparadores_de_alimentos' THEN 'portable_kitchen_appliances'
        END,
        'unknown'
    ) AS category,
    p.product_weight_g
FROM raw.products p
LEFT JOIN raw.category_translation t USING (product_category_name);

ALTER TABLE analytics.dim_products ADD PRIMARY KEY (product_id);

CREATE TABLE analytics.order_facts AS
WITH items AS (
    SELECT order_id,
           COUNT(*)                  AS item_count,
           COUNT(DISTINCT seller_id) AS seller_count,
           SUM(price)                AS items_value,
           SUM(freight_value)        AS freight_value
    FROM raw.order_items
    GROUP BY order_id
),
payments AS (
    SELECT order_id,
           SUM(payment_value)        AS payment_value,
           MAX(payment_installments) AS installments,
           -- the payment type that covered most of the order value
           (ARRAY_AGG(payment_type ORDER BY payment_value DESC, payment_sequential))[1] AS main_payment_type
    FROM raw.order_payments
    GROUP BY order_id
),
reviews AS (
    -- a few orders were reviewed more than once: keep the latest answer
    SELECT DISTINCT ON (order_id) order_id, review_score
    FROM raw.order_reviews
    ORDER BY order_id, review_answer_timestamp DESC, review_id
)
SELECT
    o.order_id,
    o.customer_id,
    c.customer_unique_id,
    c.customer_state,
    o.order_status,
    o.order_purchase_timestamp                              AS purchase_ts,
    DATE_TRUNC('month', o.order_purchase_timestamp)::date   AS purchase_month,
    COALESCE(i.item_count, 0)                               AS item_count,
    COALESCE(i.seller_count, 0)                             AS seller_count,
    COALESCE(i.items_value, 0)                              AS items_value,
    COALESCE(i.freight_value, 0)                            AS freight_value,
    COALESCE(i.items_value, 0) + COALESCE(i.freight_value, 0) AS order_value,
    p.payment_value,
    p.installments,
    p.main_payment_type,
    o.order_delivered_customer_date                         AS delivered_ts,
    o.order_estimated_delivery_date                         AS estimated_ts,
    ROUND(EXTRACT(EPOCH FROM o.order_delivered_customer_date
                           - o.order_purchase_timestamp) / 86400, 2) AS delivery_days,
    o.order_delivered_customer_date::date
        - o.order_estimated_delivery_date::date             AS days_late,   -- negative = early
    o.order_delivered_customer_date::date
        > o.order_estimated_delivery_date::date             AS is_late,
    r.review_score,
    o.order_status NOT IN ('canceled', 'unavailable')       AS is_valid,
    -- 2016 and Sep-Oct 2018 hold only a handful of orders; trends use
    -- the 20 complete months Jan 2017 - Aug 2018
    o.order_purchase_timestamp >= '2017-01-01'
        AND o.order_purchase_timestamp < '2018-09-01'       AS in_window
FROM raw.orders o
JOIN raw.customers c USING (customer_id)
LEFT JOIN items    i USING (order_id)
LEFT JOIN payments p USING (order_id)
LEFT JOIN reviews  r USING (order_id);

ALTER TABLE analytics.order_facts ADD PRIMARY KEY (order_id);
CREATE INDEX ON analytics.order_facts (customer_unique_id);
CREATE INDEX ON analytics.order_facts (purchase_month);

-- item-level view joined to products, used by category and seller queries
CREATE VIEW analytics.item_facts AS
SELECT oi.order_id,
       oi.order_item_id,
       oi.product_id,
       oi.seller_id,
       dp.category,
       oi.price,
       oi.freight_value,
       f.purchase_ts,
       f.purchase_month,
       f.customer_state,
       f.order_status,
       f.is_valid,
       f.in_window,
       f.is_late,
       f.review_score
FROM raw.order_items oi
JOIN analytics.dim_products dp USING (product_id)
JOIN analytics.order_facts  f  USING (order_id);

ANALYZE analytics.order_facts;
ANALYZE analytics.dim_products;
