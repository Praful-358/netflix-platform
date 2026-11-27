# Validation checklist

Run these before the first real deployment.

```bash
# Backend (already passing in authoring: 6/6 tests)
cd backend && npm ci && npm test

# Frontend builds and type-checks
cd frontend && yarn install --frozen-lockfile && npx tsc --noEmit && yarn build

# Images build
docker build -t netflix-backend backend && docker build -t netflix-frontend frontend

# Full stack locally
TMDB_API_KEY=... docker compose up --build   # open http://localhost:8080

# Terraform
cd infra/terraform && terraform init -backend=false && terraform validate && terraform fmt -check

# Helm
make helm-lint
helm template netflix helm/netflix -f helm/netflix/values-prod.yaml | kubectl apply --dry-run=client -f -

# After deployment
kubectl -n netflix get pods,hpa,ingress,externalsecret
kubectl -n argocd get applications
curl -s http://<alb-hostname>/api/tmdb/movie/popular | head -c 200
```
