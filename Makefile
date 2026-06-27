.PHONY: help deploy validate test clean

ANSIBLE_DIR := ansible
INVENTORY := $(ANSIBLE_DIR)/inventory/production

help: ## Show this help
	@echo "Quick-Notify SMTP Infrastructure"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2}'

deploy: ## Deploy SMTP infrastructure
	cd $(ANSIBLE_DIR) && ansible-playbook -i $(INVENTORY) site.yml

deploy-check: ## Dry-run deployment
	cd $(ANSIBLE_DIR) && ansible-playbook -i $(INVENTORY) site.yml --check --diff

deploy-tag: ## Deploy specific tag (use TAG=xxx)
	cd $(ANSIBLE_DIR) && ansible-playbook -i $(INVENTORY) site.yml --tags $(TAG)

validate: ## Run validation playbook
	cd $(ANSIBLE_DIR) && ansible-playbook -i $(INVENTORY) tests/validate.yml

ping: ## Test connectivity to all hosts
	cd $(ANSIBLE_DIR) && ansible -i $(INVENTORY) smtp_servers -m ping

status: ## Check service status
	cd $(ANSIBLE_DIR) && ansible -i $(INVENTORY) smtp_servers -a "systemctl status postfix rspamd redis-server opendkim opendmarc fail2ban"

logs: ## Tail mail logs
	cd $(ANSIBLE_DIR) && ansible -i $(INVENTORY) smtp_servers -a "tail -50 /var/log/mail.log"

queue: ## Show mail queue
	cd $(ANSIBLE_DIR) && ansible -i $(INVENTORY) smtp_servers -a "postqueue -p"

vault-create: ## Create encrypted vault file
	cd $(ANSIBLE_DIR) && ansible-vault create vault/secrets.yml

vault-edit: ## Edit encrypted vault file
	cd $(ANSIBLE_DIR) && ansible-vault edit vault/secrets.yml

clean: ## Clean temporary files
	find . -name "*.retry" -delete
	find . -name "*.pyc" -delete
	find . -name "__pycache__" -type d -exec rm -rf {} + 2>/dev/null || true
