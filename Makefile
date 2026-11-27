.PHONY: test lint local up down tf-init tf-plan tf-apply helm-lint

test:            ## backend unit tests
	cd backend && npm ci && npm test

local:           ## run everything locally: http://localhost:8080 (needs TMDB_API_KEY)
	docker compose up --build

down:
	docker compose down -v

tf-init:
	terraform -chdir=infra/terraform init

tf-plan:
	terraform -chdir=infra/terraform plan

tf-apply:
	terraform -chdir=infra/terraform apply

helm-lint:
	helm lint helm/netflix -f helm/netflix/values-prod.yaml
	helm template netflix helm/netflix -f helm/netflix/values-prod.yaml > /dev/null
