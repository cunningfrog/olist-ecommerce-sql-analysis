# Olist E-commerce: SQL Business Analysis

![ci](https://github.com/cunningfrog/olist-ecommerce-sql-analysis/actions/workflows/ci.yml/badge.svg)

An end-to-end SQL analysis of **~100,000 real orders** from [Olist](https://olist.com), the largest marketplace
department store in Brazil (Sep 2016 to Oct 2018). The project models the raw data in **PostgreSQL**, builds a
clean analytics layer, checks data quality, and answers 13 business questions on growth, retention, customer
segments, delivery, sellers and payments.

Every number in this README comes from running the queries in [`sql/analysis/`](sql/analysis) on the full dataset.
Their outputs are committed in [`results/`](results), and CI rebuilds the database from scratch on every push and
fails if any result changes.

**Stack:** PostgreSQL 16 · Docker · SQL (CTEs, window functions, cohorts, RFM, GROUPING SETS) · Python (charts only) · GitHub Actions

---

## Key findings

| | Finding | Evidence |
|---|---|---|
| 1 | **Growth stalled in 2018.** Monthly GMV rose from R$137k (Jan 2017) to a Black Friday peak of R$1.17M (Nov 2017), then stayed flat around R$1.0-1.16M. Year-over-year growth fell from 171% in Mar 2018 to 51% in Aug 2018. | [Q2](results/02_monthly_revenue_trend.csv) |
| 2 | **Almost nobody comes back.** Only 3.04% of 94,707 customers ordered twice, and under 1% of any monthly cohort orders again in a later month. Repeat customers bring in just 5.65% of revenue. | [Q4](results/04_cohort_retention.csv), [Q5](results/05_repeat_customers.csv) |
| 3 | **Late delivery is what drives bad reviews.** Orders that arrive early average 4.2-4.3 stars. Orders 4-7 days late average 2.10, and 59% of them get a 1-star review. | [Q8](results/08_late_delivery_vs_reviews.csv) |
| 4 | **Geography decides the experience.** São Paulo customers wait 8.7 days and pay freight worth 14% of the item price. In Pará it is 23.8 days, and in Maranhão freight is 26% of the price with 17.5% of orders late. | [Q7](results/07_delivery_by_state.csv) |
| 5 | **Revenue is concentrated.** The top 1% of sellers (31) earn 26.2% of revenue and the top 10% earn 67.4%; the bottom half of sellers earn 3.3%. 18 of 73 categories make up 80% of revenue. | [Q3](results/03_category_pareto.csv), [Q9](results/09_seller_performance.csv) |
| 6 | **Installments fund big baskets.** 75.5% of orders are paid by credit card. Card orders split into 7+ installments average R$334.65, against R$100.85 for orders paid in full. | [Q11](results/11_payment_mix.csv) |
| 7 | **Cross-selling barely exists.** 9.9% of orders have more than one item, but only 0.8% span two categories, and most popular category pairs appear together less often than chance (lift < 1). | [Q1](results/01_kpi_overview.csv), [Q12](results/12_category_pairs.csv) |

### What I would recommend to the business

1. **Fix delivery promises before spending on acquisition.** Late orders are only about 7% of deliveries but drive most 1-star reviews. Padding estimates for North and Northeast states, and flagging sellers with high late rates ([Q10](results/10_seller_watchlist.csv)), protects ratings cheaply.
2. **Build a second-purchase program.** With 97% one-time buyers, even a small lift in repeat rate matters: repeat customers spend R$308.54 on average against R$161.18 for one-time buyers ([Q5](results/05_repeat_customers.csv)). The 13,961 "lost high spenders" in the RFM model ([Q6](results/06_rfm_segments.csv)) are the first audience for win-back campaigns.
3. **Manage seller concentration.** A watchlist of high-volume sellers with poor reviews (one with 973 orders averages 3.50 stars against a platform average of 4.14) gives account managers a clear list to work through.

---

## Charts

![Monthly GMV](charts/monthly_gmv.png)

![Reviews by delivery timing](charts/reviews_vs_delivery.png)

![Cohort retention](charts/cohort_retention.png)

![Delivery by state](charts/delivery_by_state.png)

![Category revenue share](charts/category_pareto.png)

---

## Business questions and SQL techniques

All trend and customer metrics use the 20 complete months **Jan 2017 to Aug 2018** and exclude canceled and
unavailable orders. GMV = item price + freight.

| # | Question | SQL techniques |
|---|---|---|
| [01](sql/analysis/01_kpi_overview.sql) | What does the business look like at a glance? | `FILTER` aggregates, scalar subqueries |
| [02](sql/analysis/02_monthly_revenue_trend.sql) | How is revenue growing month over month and year over year? | `LAG`, moving average with a `ROWS` frame, named `WINDOW` |
| [03](sql/analysis/03_category_pareto.sql) | Which categories drive revenue (80/20)? | `RANK`, running total with `SUM() OVER`, share of total |
| [04](sql/analysis/04_cohort_retention.sql) | Do customers come back? Monthly cohort retention | `MIN() OVER (PARTITION BY)`, `AGE()` month math, cohort pivot |
| [05](sql/analysis/05_repeat_customers.sql) | How valuable are repeat customers and when do they return? | `ROW_NUMBER`, `LEAD`, `PERCENTILE_CONT` |
| [06](sql/analysis/06_rfm_segments.sql) | Who are the best customers? RFM segmentation | `NTILE`, rule-based segments with `CASE` |
| [07](sql/analysis/07_delivery_by_state.sql) | Where is delivery slow and freight expensive? | `GROUP BY` + `HAVING`, ratio metrics, `DENSE_RANK` |
| [08](sql/analysis/08_late_delivery_vs_reviews.sql) | How much does a late delivery hurt reviews? | bucketing with `CASE`, conditional percentages |
| [09](sql/analysis/09_seller_performance.sql) | How concentrated is revenue among sellers? | `PERCENT_RANK`, tiering, share of total |
| [10](sql/analysis/10_seller_watchlist.sql) | Which big sellers have the worst customer experience? | multi-step CTE, `CROSS JOIN` to a benchmark |
| [11](sql/analysis/11_payment_mix.sql) | How do customers pay, and do installments mean bigger baskets? | `GROUPING SETS` subtotals, `GROUPING()` |
| [12](sql/analysis/12_category_pairs.sql) | Which categories are bought together? | self-join market-basket analysis, support and lift |
| [13](sql/analysis/13_purchase_timing.sql) | When do customers shop? | `EXTRACT`, pivot with `FILTER` |

### Headline KPIs (Jan 2017 to Aug 2018)

| Orders | Customers | Active sellers | GMV | Avg order value | Avg review | On-time delivery | Avg delivery time |
|---|---|---|---|---|---|---|---|
| 97,910 | 94,707 | 3,029 | R$15.69M | R$160.23 | 4.12 / 5 | 93.2% | 12.5 days |

---

## Data model

The source is 8 related CSVs exported from Olist's transactional database. They are loaded into a `raw` schema with
proper types, primary keys and foreign keys, then reshaped into an `analytics` schema.

```
raw.customers ──< raw.orders >──── raw.order_items >── raw.products ── raw.category_translation
                      │   │                  │
                      │   └──< raw.order_payments          raw.sellers
                      └──< raw.order_reviews
```

| Layer | Object | Grain | Notes |
|---|---|---|---|
| raw | 8 tables | as in source | typed, PK/FK constraints, indexes ([01_schema.sql](sql/01_schema.sql)) |
| analytics | `dim_products` | product | English category names, fills 2 untranslated categories and missing ones as `unknown` |
| analytics | `order_facts` | order | order value, freight, payments, delivery days, late flag, latest review ([03_analytics.sql](sql/03_analytics.sql)) |
| analytics | `item_facts` (view) | order item | items joined to products and order context |

Data issues handled in the analytics layer:

- `customer_id` is unique per order, so real customers are identified with `customer_unique_id`.
- `review_id` is not unique and 547 orders have more than one review; the latest answer is kept.
- 775 orders (mostly canceled or unavailable) have no items, and 8 delivered orders have no delivery date.
- 2016 and Sep-Oct 2018 hold only a few hundred orders, so trends use Jan 2017 to Aug 2018.

[`sql/tests/data_quality.sql`](sql/tests/data_quality.sql) runs 10 checks (row counts, one row per order, no
missing categories, payments matching item values for 99%+ of orders, valid date range) and stops the pipeline if
any fails.

---

## How to run it

You need Docker and `make` (or run the commands in the [Makefile](Makefile) by hand). The pipeline takes about
15 seconds once the data is downloaded.

```bash
git clone https://github.com/cunningfrog/olist-ecommerce-sql-analysis.git
cd olist-ecommerce-sql-analysis

make data     # download the 8 CSVs (~64 MB) from Olist's GitHub
make up       # start PostgreSQL 16 in Docker
make run      # schema -> load -> analytics layer -> data quality checks -> 13 queries into results/
make charts   # optional: redraw charts/ (pip install -r requirements.txt first)
make psql     # explore the database yourself
make down
```

Using your own PostgreSQL instead of Docker:

```bash
createdb olist
PGHOST=localhost PGUSER=postgres ./scripts/run_all.sh
```

## Repository layout

```
sql/
  01_schema.sql           raw tables, keys, indexes
  02_load.sql             \copy loaders
  03_analytics.sql        cleaned analytics layer
  analysis/               13 business questions, one query per file
  tests/data_quality.sql  checks that fail the run if the data is wrong
results/                  CSV output of every analysis query (checked by CI)
charts/                   PNG charts used in this README
scripts/                  download, run-all and chart scripts
```

## Data source and license

Data: the Olist public e-commerce dataset, published by Olist in
[olist/work-at-olist-data](https://github.com/olist/work-at-olist-data) and also on
[Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), where it is released under
CC BY-NC-SA 4.0. The data is real but anonymised by Olist. It is not stored in this repository; the download
script fetches it from Olist's repository. The geolocation table is not used.

Code in this repository: [MIT](LICENSE).

---

Built by Harsh Pandey ([@cunningfrog](https://github.com/cunningfrog)) · [Portfolio](https://cunningfroggithubio.vercel.app/)
