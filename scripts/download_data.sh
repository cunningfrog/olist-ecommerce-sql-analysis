#!/usr/bin/env bash
# Download the Olist public e-commerce dataset (8 CSVs, ~64 MB) from
# Olist's own GitHub repository: https://github.com/olist/work-at-olist-data
set -euo pipefail
cd "$(dirname "$0")/.."

BASE="https://raw.githubusercontent.com/olist/work-at-olist-data/master/datasets"
FILES=(
    olist_customers_dataset.csv
    olist_sellers_dataset.csv
    olist_products_dataset.csv
    product_category_name_translation.csv
    olist_orders_dataset.csv
    olist_order_items_dataset.csv
    olist_order_payments_dataset.csv
    olist_order_reviews_dataset.csv
)

mkdir -p data/raw
for f in "${FILES[@]}"; do
    if [ -s "data/raw/$f" ]; then
        echo "have  $f"
    else
        echo "fetch $f"
        curl -fsSL --retry 3 -o "data/raw/$f" "$BASE/$f"
    fi
done
