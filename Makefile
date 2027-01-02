# Short names for the commands of CodeDex. "make" alone lists them.
# Works with the make that comes with macOS (3.81), here and in the folder above.

INFRA := $(patsubst %/,%,$(dir $(abspath $(lastword $(MAKEFILE_LIST)))))
ALL := $(patsubst %/,%,$(dir $(INFRA)))
PROBLEM := $(ALL)/code-dex-problem-service
COMPOSE := docker compose --project-directory "$(INFRA)"

# Goes on only after a "yes"
sure = @printf '%s Type yes to go on: ' "$(1)"; read answer; [ "$$answer" = yes ] || { echo "Nothing was changed."; exit 1; }
need = @[ -n "$($(1))" ] || { echo "Usage: make $@ $(1)=$(2)"; exit 1; }

.DEFAULT_GOAL := help
.PHONY: help setup up down stop restart logs errors status update admin mongo redis \
	seed-all seed-status backup-atlas secrets seed seed-again seed-leetcode seed-ml company-plans images backup lint test test-all test-e2e

help: ## Lists the commands
	@awk -F ':.*## ' '/^#@/ { printf "\n%s\n", substr($$0, 4) } /^[a-z0-9-]+:.*## / { printf "  make %-15s %s\n", $$1, $$2 }' "$(INFRA)/Makefile"

#@ Every day
setup: ## Clones what is missing, and makes a .env with new keys
	@"$(INFRA)/scripts/setup.sh"

up: ## Builds and starts everything, or one service: make up s=problem
	$(COMPOSE) up --build --detach $(s)

stop: ## Stops everything. The data stays
	$(COMPOSE) stop $(s)

down: ## Also removes the containers. The data stays
	$(COMPOSE) down

restart: ## Restarts everything, or one service: make restart s=auth
	$(COMPOSE) restart $(s)

status: ## What runs, and whether it is healthy
	@$(COMPOSE) ps --format 'table {{.Service}}\t{{.Status}}\t{{.Ports}}'

logs: ## Follows the logs of everything, or of some: make logs s="submission evaluator"
	$(COMPOSE) logs --follow --tail 100 $(s)

errors: ## Only the errors in the logs
	@$(COMPOSE) logs --no-log-prefix $(s) | grep -E '"level":"(error|fatal)"' || echo "No errors."

update: ## Pulls every repository, and starts the new versions
	@for folder in "$(ALL)"/*/; do if [ -d "$$folder/.git" ]; then echo "$$(basename "$$folder")"; git -C "$$folder" pull --ff-only || exit 1; fi; done
	@"$(INFRA)/scripts/setup.sh"
	$(COMPOSE) up --build --detach
	$(COMPOSE) restart gateway # reads its settings only when it starts

admin: ## Makes a user a super admin: make admin email=you@example.com
	$(call need,email,you@example.com)
	$(COMPOSE) exec auth node dist/cli.js roles "$(email)" super-admin

#@ Data
seed-all: ## Imports and updates everything in the app: our problems, LeetCode, Deep-ML, plans, pictures. Asks first
	@"$(INFRA)/scripts/seed-all.sh"

seed-status: ## How much of everything that can be imported is in the app
	@$(COMPOSE) --progress quiet run --rm --no-TTY problem node scripts/status.js

seed: ## Adds missing samples, machine learning problems and study plans to the app
	$(COMPOSE) run --rm seed

# The next three write to ATLAS_DB_URL: from the command, or else from the .env of the problem service
seed-again: ## Like seed, but also over samples that were changed. Asks first
	@cd "$(PROBLEM)" && npm run --silent seed:leetcode -- --limit 1 --dry-run
	$(call sure,This overwrites the samples and study plans in that database.)
	cd "$(PROBLEM)" && npm run seed

seed-leetcode: ## Imports the LeetCode problems, or updates them. Asks first
	@cd "$(PROBLEM)" && npm run --silent seed:leetcode -- --update --dry-run
	$(call sure,This writes to that database.)
	cd "$(PROBLEM)" && npm run seed:leetcode -- --update

seed-ml: ## Imports the problems of Deep-ML. Asks first
	@cd "$(PROBLEM)" && npm run --silent seed:ml -- --dry-run
	$(call sure,This writes to that database.)
	cd "$(PROBLEM)" && npm run seed:ml

company-plans: ## Downloads what companies asked lately, and updates those plans in the app
	cd "$(PROBLEM)" && npm run --silent plans:recent
	$(COMPOSE) build problem
	$(COMPOSE) run --rm seed

images: ## Downloads the pictures of the statements
	cd "$(PROBLEM)" && npm run images:leetcode

mongo: ## Opens a database in Docker: make mongo db=codedex_auth
	$(COMPOSE) exec mongo mongosh $(or $(db),codedex_problems)

redis: ## Opens Redis
	$(COMPOSE) exec redis redis-cli

backup: ## Saves the databases in Docker to codedex-infra/backups. Not those in Atlas
	@mkdir -p "$(INFRA)/backups"
	@file="$(INFRA)/backups/$$(date +%Y-%m-%d-%H%M%S).gz"; umask 077; \
	if $(COMPOSE) exec -T mongo mongodump --quiet --archive --gzip > "$$file"; then echo "Saved $$file"; \
	else echo "FAIL $$file is not complete"; exit 1; fi

backup-atlas: ## Saves the databases in Atlas to codedex-infra/backups
	@"$(INFRA)/scripts/backup-atlas.sh"

#@ Checks
secrets: ## Looks for passwords and keys in everything that git tracks, and only says where
	@"$(INFRA)/scripts/secrets.sh"

lint: ## Checks the style of every repository, or of one: make lint s=CodeDexFrontend
	@"$(INFRA)/scripts/unit.sh" lint $(s)

test: ## Unit tests of every repository, or of one: make test s=codedex-auth-service
	@"$(INFRA)/scripts/unit.sh" test $(s)

test-all: ## Tests the running system, in about 4 minutes. With s=all, also every reference solution, in half an hour
	@"$(INFRA)/scripts/test.sh" $(s)

test-e2e: ## Tests the pages of the running system in a browser. About 2 minutes
	cd "$(ALL)/CodeDexFrontend" && npm run test:e2e
