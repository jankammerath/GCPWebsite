ENV ?= default
CFG = python3 -c 'import tomllib, sys; print(tomllib.load(open("gcpconfig.toml","rb"))[sys.argv[1]]["deploy"]["parameters"].get(sys.argv[2],""))' $(ENV)

PROJECT_ID      := $(shell $(CFG) project_id)
LOCATION        := $(shell $(CFG) location)
DEPLOYMENT_ID   := $(shell $(CFG) deployment_id)
SA_NAME         := $(shell $(CFG) service_account)
SITE_ID         := $(shell $(CFG) site_id)
CUSTOM_DOMAIN   := $(shell $(CFG) custom_domain)

COMMA           := ,
SA_EMAIL        := $(SA_NAME)@$(PROJECT_ID).iam.gserviceaccount.com
DEPLOYMENT_PATH := projects/$(PROJECT_ID)/locations/$(LOCATION)/deployments/$(DEPLOYMENT_ID)
INPUT_VALUES    := project_id=$(PROJECT_ID),site_id=$(SITE_ID)$(if $(CUSTOM_DOMAIN),$(COMMA)custom_domain=$(CUSTOM_DOMAIN))

.PHONY: bootstrap deploy sync url dns logs destroy

bootstrap:
	@if [ -f "$$HOME/.config/gcloud/application_default_credentials.json" ]; then \
		gcloud auth application-default set-quota-project $(PROJECT_ID) 2>/dev/null || true; \
	fi
	gcloud config set project $(PROJECT_ID)
	gcloud services enable config.googleapis.com firebase.googleapis.com firebasehosting.googleapis.com serviceusage.googleapis.com
	@if ! gcloud iam service-accounts describe $(SA_EMAIL) --project $(PROJECT_ID) >/dev/null 2>&1; then \
		gcloud iam service-accounts create $(SA_NAME) --project $(PROJECT_ID) --display-name="Infra Manager Static Website Deployer"; \
		echo "Waiting for service account IAM propagation..."; \
		sleep 10; \
	fi
	@for role in roles/config.agent roles/firebase.admin roles/serviceusage.serviceUsageConsumer; do \
		for i in 1 2 3 4 5; do \
			gcloud projects add-iam-policy-binding $(PROJECT_ID) \
				--member="serviceAccount:$(SA_EMAIL)" \
				--role="$$role" \
				--condition=None && break; \
			[ "$$i" -eq 5 ] && exit 1; \
			echo "Retrying $$role binding in 5s (attempt $$i/5)..."; \
			sleep 5; \
		done; \
	done

deploy:
	gcloud infra-manager deployments apply $(DEPLOYMENT_PATH) \
		--service-account="projects/$(PROJECT_ID)/serviceAccounts/$(SA_EMAIL)" \
		--local-source="infra" \
		--input-values="$(INPUT_VALUES)"
	@$(MAKE) sync ENV=$(ENV)
	@$(MAKE) url ENV=$(ENV)

sync:
	npx --yes firebase-tools deploy --only hosting --project $(PROJECT_ID)

url:
	@REV=$$(gcloud infra-manager deployments describe $(DEPLOYMENT_PATH) --format="value(latestRevision)") && \
	gcloud infra-manager revisions describe "$$REV" --format="value(applyResults.outputs.website_url.value)"

dns:
	@REV=$$(gcloud infra-manager deployments describe $(DEPLOYMENT_PATH) --format="value(latestRevision)") && \
	gcloud infra-manager revisions describe "$$REV" --format="yaml(applyResults.outputs.required_dns_updates.value)"

logs:
	@REV=$$(gcloud infra-manager deployments describe $(DEPLOYMENT_PATH) --format="value(latestRevision)") && \
	gcloud infra-manager revisions describe "$$REV" --format="yaml(state, stateDetail, tfErrors, errorLogs)"

destroy:
	gcloud infra-manager deployments delete $(DEPLOYMENT_PATH)
