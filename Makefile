# Olist e-commerce SQL analysis
.PHONY: data up run charts psql down all

data:     ## download the 8 Olist CSVs into data/raw/
	./scripts/download_data.sh

up:       ## start PostgreSQL 16 in Docker
	docker compose up -d --wait

run:      ## build schema, load data, run checks and every analysis query
	docker compose exec -T -e PGUSER=postgres db ./scripts/run_all.sh

charts:   ## render charts/*.png from results/*.csv (needs Python)
	python scripts/make_charts.py

psql:     ## open a psql shell on the database
	docker compose exec -e PGUSER=postgres db psql olist

down:     ## stop and remove the database container
	docker compose down

all: data up run charts
