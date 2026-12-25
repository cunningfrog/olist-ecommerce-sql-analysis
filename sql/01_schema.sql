-- =====================================================================
-- 01_schema.sql : raw tables for the Olist Brazilian e-commerce dataset
-- One table per source CSV, typed, with primary and foreign keys.
-- =====================================================================
SET client_min_messages = warning;
DROP SCHEMA IF EXISTS analytics CASCADE;
DROP SCHEMA IF EXISTS raw CASCADE;
CREATE SCHEMA raw;

CREATE TABLE raw.customers (
    customer_id              CHAR(32) PRIMARY KEY,   -- one id per order
    customer_unique_id       CHAR(32) NOT NULL,      -- the real person
    customer_zip_code_prefix CHAR(5)  NOT NULL,
    customer_city            TEXT     NOT NULL,
    customer_state           CHAR(2)  NOT NULL
);

CREATE TABLE raw.sellers (
    seller_id              CHAR(32) PRIMARY KEY,
    seller_zip_code_prefix CHAR(5)  NOT NULL,
    seller_city            TEXT     NOT NULL,
    seller_state           CHAR(2)  NOT NULL
);

CREATE TABLE raw.category_translation (
    product_category_name         TEXT PRIMARY KEY,
    product_category_name_english TEXT NOT NULL
);

CREATE TABLE raw.products (
    product_id                 CHAR(32) PRIMARY KEY,
    product_category_name      TEXT,
    product_name_lenght        INT,      -- (sic) column names kept as in source
    product_description_lenght INT,
    product_photos_qty         INT,
    product_weight_g           INT,
    product_length_cm          INT,
    product_height_cm          INT,
    product_width_cm           INT
);

CREATE TABLE raw.orders (
    order_id                      CHAR(32)  PRIMARY KEY,
    customer_id                   CHAR(32)  NOT NULL REFERENCES raw.customers,
    order_status                  TEXT      NOT NULL,
    order_purchase_timestamp      TIMESTAMP NOT NULL,
    order_approved_at             TIMESTAMP,
    order_delivered_carrier_date  TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP NOT NULL
);

CREATE TABLE raw.order_items (
    order_id            CHAR(32)      NOT NULL REFERENCES raw.orders,
    order_item_id       INT           NOT NULL,
    product_id          CHAR(32)      NOT NULL REFERENCES raw.products,
    seller_id           CHAR(32)      NOT NULL REFERENCES raw.sellers,
    shipping_limit_date TIMESTAMP     NOT NULL,
    price               NUMERIC(10,2) NOT NULL,
    freight_value       NUMERIC(10,2) NOT NULL,
    PRIMARY KEY (order_id, order_item_id)
);

CREATE TABLE raw.order_payments (
    order_id             CHAR(32)      NOT NULL REFERENCES raw.orders,
    payment_sequential   INT           NOT NULL,
    payment_type         TEXT          NOT NULL,
    payment_installments INT           NOT NULL,
    payment_value        NUMERIC(10,2) NOT NULL,
    PRIMARY KEY (order_id, payment_sequential)
);

-- review_id is not unique in the source (the same review can cover
-- several orders), so the key is (review_id, order_id).
CREATE TABLE raw.order_reviews (
    review_id               CHAR(32)  NOT NULL,
    order_id                CHAR(32)  NOT NULL REFERENCES raw.orders,
    review_score            SMALLINT  NOT NULL CHECK (review_score BETWEEN 1 AND 5),
    review_comment_title    TEXT,
    review_comment_message  TEXT,
    review_creation_date    TIMESTAMP NOT NULL,
    review_answer_timestamp TIMESTAMP NOT NULL,
    PRIMARY KEY (review_id, order_id)
);

CREATE INDEX ON raw.customers (customer_unique_id);
CREATE INDEX ON raw.orders (customer_id);
CREATE INDEX ON raw.orders (order_purchase_timestamp);
CREATE INDEX ON raw.order_items (product_id);
CREATE INDEX ON raw.order_items (seller_id);
CREATE INDEX ON raw.order_reviews (order_id);
