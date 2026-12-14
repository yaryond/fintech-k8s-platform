SHELL := /bin/bash
LOCAL_DIR := terraform/environments/local
AWS_DIR   := terraform/environments/aws
ENV       ?= dev

.PHONY: help fmt lint security render local-up local-down local-ui aws-init aws-plan aws-apply

help: ## Show targets
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-12s %s\n", $$1, $$2}'

fmt: ## Format Terraform code
	terraform fmt -recursive terraform

lint: ## tflint + helm lint
	cd terraform && tflint --init --config "$(CURDIR)/.tflint.hcl" && tflint --recursive --config "$(CURDIR)/.tflint.hcl"
	helm lint charts/fintech-service -f gitops/services/payments/values.yaml
	helm lint gitops/root -f gitops/root/values-local.yaml

security: ## checkov + trivy misconfiguration scans
	checkov -d terraform --config-file .checkov.yaml
	trivy config --severity HIGH,CRITICAL .

render: ## Render all service manifests to ./rendered
	mkdir -p rendered
	for svc in payments onboarding ledger search; do \
	  helm template $$svc charts/fintech-service -n fintech -f gitops/services/$$svc/values.yaml > rendered/$$svc.yaml; \
	done

local-up: ## Create the kind cluster and bootstrap Argo CD
	terraform -chdir=$(LOCAL_DIR) init -input=false
	terraform -chdir=$(LOCAL_DIR) apply -auto-approve

# Uninstalling the Helm releases one by one can hang; deleting the cluster removes them anyway.
local-down: ## Delete the kind cluster (the Helm releases go with it)
	-terraform -chdir=$(LOCAL_DIR) state rm module.gitops
	terraform -chdir=$(LOCAL_DIR) destroy -auto-approve -target=kind_cluster.this

local-ui: ## Port-forward Argo CD (8080), the gateway (8000) and Grafana (3000)
	@echo "Argo CD admin password: $$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d)"
	kubectl -n argocd port-forward svc/argocd-server 8080:443 & \
	kubectl -n traefik port-forward svc/traefik 8000:80 & \
	kubectl -n monitoring port-forward svc/kube-prometheus-stack-grafana 3000:80 & \
	wait

aws-init: ## terraform init for ENV=dev|prod
	terraform -chdir=$(AWS_DIR) init -input=false -reconfigure -backend-config=env/$(ENV).s3.tfbackend

aws-plan: aws-init ## terraform plan for ENV=dev|prod
	terraform -chdir=$(AWS_DIR) plan -var-file=env/$(ENV).tfvars -out=$(ENV).tfplan

aws-apply: ## Apply the saved plan for ENV=dev|prod
	terraform -chdir=$(AWS_DIR) apply $(ENV).tfplan
