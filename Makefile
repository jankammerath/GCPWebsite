ENV ?= default
CFG = python3 -c 'import tomllib, sys; print(tomllib.load(open("gcpconfig.toml","rb"))[sys.argv[1]]["deploy"]["parameters"].get(sys.argv[2],""))' $(ENV)

PROJECT_ID      := $(shell $(CFG) project_id)
LOCATION        := $(shell $(CFG) location)
DEPLOYMENT_ID   := $(shell $(CFG) deployment_id)
SA_NAME         := $(shell $(CFG) service_account)
BUCKET_REGION   := $(shell $(CFG) bucket_region)
BUCKET_NAME     := $(shell $(CFG) bucket_name)

COMMA           := ,
SA_EMAIL        := $(SA_NAME)@$(PROJECT_ID).iam.gserviceaccount.com
DEPLOYMENT_PATH := projects/$(PROJECT_ID)/locations/$(LOCATION)/deployments/$(DEPLOYMENT_ID)
INPUT_VALUES    := project_id=$(PROJECT_ID),region=$(BUCKET_REGION)$(if $(BUCKET_NAME),$(COMMA)bucket_name=$(BUCKET_NAME))

.PHONY: bootstrap deploy sync url destroy

bootstrap:
	@if [ -f "$$HOME/.config/gcloud/application_default_credentials.json" ]; then \
		gcloud auth application-default set-quota-project $(PROJECT_ID) 2>/dev/null || true; \
	fi
	gcloud config set project $(PROJECT_ID)
	gcloud services enable config.googleapis.com storage.googleapis.com
	@if ! gcloud iam service-accounts describe $(SA_EMAIL) --project $(PROJECT_ID) >/dev/null 2>&1; then \
		gcloud iam service-accounts create $(SA_NAME) --project $(PROJECT_ID) --display-name="Infra Manager Static Website Deployer"; \
		echo "Waiting for service account IAM propagation..."; \
		sleep 10; \
	fi
	@for role in roles/config.agent roles/storage.admin; do \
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
	@REV=$$(gcloud infra-manager deployments describe $(DEPLOYMENT_PATH) --format="value(latestRevision)") && \
	BUCKET=$$(gcloud infra-manager revisions describe "$$REV" --format="value(applyResults.outputs.bucket_name.value)") && \
	gcloud storage rsync --recursive --delete-unmatched-destination-objects site "gs://$$BUCKET"

url:
	@REV=$$(gcloud infra-manager deployments describe $(DEPLOYMENT_PATH) --format="value(latestRevision)") && \
	gcloud infra-manager revisions describe "$$REV" --format="value(applyResults.outputs.website_url.value)"

destroy:
	gcloud infra-manager deployments delete $(DEPLOYMENT_PATH)
