.DEFAULT_GOAL := help

DEV_CONFIGS   := configs.dev.yml
PROD_CONFIGS  := configs.prod.yml

DEV_PLUGIN    := open-edx-dev-configs
PROD_PLUGIN   := open-edx-prod-configs

TUTOR_CONFIG_ROOT := $$(tutor config printroot)

COLOR=\033[0;32m
NC=\033[0m

###### Development

.PHONY: dev
dev: lint disable-all ## Install and enable open-edx-dev-configs plugin
	@$(MAKE) --no-print-directory _install ENV=dev
	@# run linting tests on tutor configurations
	@$(MAKE) --no-print-directory test
	@# restart
	@$(MAKE) --no-print-directory restart
	@# run ecommerce initialisation scripts
	@tutor local init --limit=ecommerce


.PHONY: prod
prod: lint disable-all ## Install and enable open-edx-prod-configs plugin
	@$(MAKE) --no-print-directory _install ENV=prod
	@# run linting tests on tutor configurations
	@$(MAKE) --no-print-directory test
	@# rebuild the Open Edx image
	@$(MAKE) --no-print-directory rebuild-openedx
	@# restart
	@$(MAKE) --no-print-directory restart
	@# run ecommerce initialisation scripts
	@tutor local init --limit=ecommerce

.PHONY: lint
lint: ## Run YAML linting tests
	@printf "\n${COLOR}=== Running YAML linting tests...${NC}\n"
	@npx -q yaml-lint *.yml

.PHONY: test
test: ## Run linting tests on tutor configurations
	@printf "\n${COLOR}=== Running linting tests on tutor configurations...${NC}\n"
	@npx -q yaml-lint $(TUTOR_CONFIG_ROOT)/config.yml
	@npx -q jsonlint $(TUTOR_CONFIG_ROOT)/env/apps/openedx/config/lms.env.json -c -q
	@npx -q jsonlint $(TUTOR_CONFIG_ROOT)/env/apps/openedx/config/cms.env.json -c -q
	@flake8 --ignore=E206,E266,E402,E501,E303,F401,F403,F405,F811,W391,W293,E111,E121,W292,E261 \
		--show-source \
		$(TUTOR_CONFIG_ROOT)/env/apps/openedx/settings/**/*.py

.PHONY: update
update: ## Update tutor configurations to apply changes from the plugins
	@printf "\n${COLOR}=== Updating tutor configurations...${NC}\n"
	@tutor config save

.PHONY: restart
restart: ## Restart the existing platform
	@printf "\n${COLOR}=== Restarting the existing platform...${NC}\n"
	@tutor local stop
	@tutor local start --detach

###### Deploymnet

.PHONY: install
install: clean ## Install open-edx-prod-config on production environment
	@$(MAKE) --no-print-directory _install OPEN_EDX_ENV=prod

.PHONY: rebuild-openedx
rebuild-openedx:
	@printf "\n${COLOR}=== Rebuilding the Open edX image...${NC}\n"
	@tutor images build openedx

.PHONY: _install
_install:
	@# Python dependencies
	@printf "\n${COLOR}=== Adding Python dependencies to Open edX...${NC}\n"
	@./scripts/add_dependencies.sh
	@printf "\n${COLOR}=== Installing $(PLUGIN) plugin...${NC}\n"
	@./scripts/install.sh $(ENV)
	@printf "\n${COLOR}=== Enabling $(PLUGIN) plugin...${NC}\n"
	@tutor plugins enable $(PLUGIN)
	@# FIXME: force tutor to apply `config/set` entries
	@tutor plugins disable $(PLUGIN)
	@tutor plugins enable $(PLUGIN)
	@# apply changes
	@$(MAKE) --no-print-directory update

###### Clean up

.PHONY: clean
clean: disable-all uninstall-all ## Disable and uninstall the plugins

.PHONY: disable-all
disable-all: ## Disable config plugins
	@printf "\n${COLOR}=== Disabling config plugins...${NC}\n"
	@if grep -E "^PLUGINS:*" "$(TUTOR_CONFIG_ROOT)/config.yml" >/dev/null; then \
		tutor plugins disable $(DEV_PLUGIN); \
		tutor plugins disable $(PROD_PLUGIN); \
		fi
	@$(MAKE) --no-print-directory update

.PHONY: uninstall-all
uninstall-all: ## Uninstall config plugins
	@printf "\n${COLOR}=== Uninstalling config plugins...${NC}\n"
	@rm -f $(tutor plugins printroot)/$(DEV_CONFIGS).yml
	@rm -f $(tutor plugins printroot)/$(PROD_CONFIGS).yml

###### Additional commands

ESCAPE = 
.PHONY: help
help: ## Print this help
	@grep -E '^([a-zA-Z_-]+:.*?## .*|######* .+)$$' Makefile \
		| sed 's/######* \(.*\)/\n        $(ESCAPE)[1;31m\1$(ESCAPE)[0m/g' \
		| awk 'BEGIN {FS = ":.*?## "}; {printf "\033[33m%-20s\033[0m %s\n", $$1, $$2}'
