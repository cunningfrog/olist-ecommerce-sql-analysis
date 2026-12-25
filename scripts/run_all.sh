#!/usr/bin/env bash
# Build the database and run every analysis query.
# Each query's result is written to results/<query>.csv.
# Connection comes from the standard PG* variables (PGHOST, PGUSER, ...).
set -euo pipefail
cd "$(dirname "$0")/.."

export PGDATABASE="${PGDATABASE:-olist}"
PSQL=(psql -X -q -v ON_ERROR_STOP=1)

if [ ! -f data/raw/olist_orders_dataset.csv ]; then
    echo "Data not found. Run scripts/download_data.sh first." >&2
    exit 1
fi

echo "==> schema";        "${PSQL[@]}" -f sql/01_schema.sql
echo "==> load";          "${PSQL[@]}" -f sql/02_load.sql
echo "==> analytics";     "${PSQL[@]}" -f sql/03_analytics.sql
echo "==> data quality";  "${PSQL[@]}" -f sql/tests/data_quality.sql

mkdir -p results
for f in sql/analysis/*.sql; do
    name="$(basename "$f" .sql)"
    echo "==> $name"
    "${PSQL[@]}" --csv -f "$f" > "results/$name.csv"
done
echo "Done: $(ls results/*.csv | wc -l) result files in results/"
