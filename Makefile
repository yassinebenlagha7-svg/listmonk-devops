.DEFAULT_GOAL := help
COMPOSE = docker compose --env-file .env.lab

.PHONY: help test lint lab stop status verify
help:
	@echo "make test    Check manifest relationships offline"
	@echo "make lint    Run the CI checks"
	@echo "make lab     Start a loopback-only Docker Compose lab"
	@echo "make status  List local lab containers"
	@echo "make stop    Stop the lab and keep its volumes"
	@echo "make verify  Check the current cluster and configured domain"

test:
	python3 tests/test_stack.py -v

lint:
	scripts/lint.sh

.env.lab:
	@python3 -c 'import os, secrets; os.umask(0o077); f = open(".env.lab", "x"); print("LAB_DB_PASSWORD=" + secrets.token_hex(24), file=f); print("LAB_ADMIN_PASSWORD=" + secrets.token_hex(24), file=f); f.close()'

lab: .env.lab
	$(COMPOSE) config --quiet
	$(COMPOSE) up -d
	@echo "Open http://127.0.0.1:9000/admin as labadmin. Keep .env.lab private."

status:
	$(COMPOSE) ps

stop:
	$(COMPOSE) down

verify:
	scripts/verify.sh
