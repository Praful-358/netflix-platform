# Netflix: Cloud-Native DevSecOps Platform

A Netflix-style video browsing app (React + Node.js) on AWS EKS, built from the architecture diagram:
Jenkins CI with SonarQube / OWASP / Trivy gates, images in ECR, GitOps delivery with Argo CD and Helm,
Terraform for all infrastructure, Prometheus + Grafana for the app and CloudWatch for AWS.

```
Developer -> GitHub -> Jenkins (test, SonarQube, OWASP, Trivy) -> ECR
                                  |  commits new image tag
                                  v
                          Git (helm/netflix/values-prod.yaml) <- Argo CD pulls -> EKS
Users -> Route 53 -> (WAF) -> ALB -> EKS: frontend pods, backend pods -> RDS PostgreSQL (private subnets)
```

## What is in the repo

| Diagram element | Where it lives |
|---|---|
| React frontend (your existing app, TMDB key removed from the bundle) | `frontend/` |
| Node.js backend: TMDB proxy, watchlist API on PostgreSQL, `/metrics`, health probes | `backend/` |
| VPC 10.0.0.0/16, 2 AZs, public / private-app / private-db subnets, NAT per AZ | `infra/terraform/vpc.tf` |
| Amazon EKS, managed node group, Pod Identity, gp3 storage | `infra/terraform/eks.tf` |
| Amazon ECR (immutable tags, scan on push) | `infra/terraform/ecr.tf` |
| Amazon RDS PostgreSQL (encrypted, TLS enforced, Single-AZ, Multi-AZ toggle) | `infra/terraform/rds.tf` |
| AWS Secrets Manager + IAM (Pod Identity, External Secrets) | `secrets.tf`, `iam.tf`, `helm/netflix/templates/external-secret.yaml` |
| ALB + AWS Load Balancer Controller, optional Route 53 (ExternalDNS) and WAF | `addons.tf`, `waf.tf`, `helm/netflix/templates/ingress.yaml` |
| Jenkins + SonarQube host | `infra/terraform/jenkins.tf`, `jenkins/` |
| CI pipeline (SonarQube, OWASP Dependency-Check, Trivy, ECR push, GitOps bump) | `jenkins/Jenkinsfile` |
| Helm chart (HPA, rolling update, PDB, probes, hardened pods) | `helm/netflix/` |
| Argo CD (self-heal, prune) | `argocd/netflix-app.yaml` |
| Prometheus, Grafana, alert rules, dashboard | `monitoring/`, `helm/netflix/templates/monitoring.yaml` |
| CloudWatch (Container Insights, logs, alarms), SNS alerts, CloudTrail | `addons.tf`, `alerts.tf`, `cloudtrail.tf` |

Phase 1 (core) is on by default. Phase 2 (WAF, Multi-AZ RDS, CloudTrail, SNS alerts) are switches in `terraform.tfvars`.

## Run it locally (no AWS needed)

```bash
export TMDB_API_KEY=<your TMDB v3 key>      # https://www.themoviedb.org/settings/api
docker compose up --build                    # http://localhost:8080
cd backend && npm ci && npm test             # unit tests
```

## Deploy to AWS

Prerequisites: AWS CLI logged in with admin rights, Terraform >= 1.6, kubectl, jq, and this repo pushed to your Git host.

```bash
cd infra/terraform
cp terraform.tfvars.example terraform.tfvars   # set admin_cidrs to your IP
export TF_VAR_tmdb_api_key=<your TMDB v3 key>
cd ../..
scripts/bootstrap.sh https://github.com/<you>/<this-repo>.git
```

The script runs Terraform, configures `kubectl`, writes your ECR URLs into `helm/netflix/values-prod.yaml`,
and registers the Argo CD application. Then follow the printed steps:

1. Commit and push `helm/netflix/values-prod.yaml`.
2. Configure Jenkins once (`docs/jenkins-setup.md`) and run the pipeline. It builds and scans both images, pushes them to ECR
   and commits the new tag; Argo CD deploys it.
3. Open the ALB address from `kubectl -n netflix get ingress netflix`.

For HTTPS and a domain set `domain_name`, `acm_certificate_arn` and `route53_zone_id` in `terraform.tfvars`, then re-run
`scripts/render-env-values.sh` and commit.

Tear down with `scripts/destroy.sh` (deletes the ALB first so the VPC can be removed).

## Security decisions

- The TMDB key is only in Secrets Manager. The browser calls `/api/tmdb/*`, and the backend adds the key server-side.
- No static AWS keys anywhere: Pod Identity for controllers, an instance role for Jenkins (ECR push only).
- Jenkins has no cluster access; Argo CD pulls changes, so a compromised pipeline cannot `kubectl` into prod.
- Scans fail the build: Sonar quality gate, dependency-check CVSS >= 9, Trivy HIGH/CRITICAL on source, CRITICAL on images before push.
- Images are tagged with the git commit and ECR tags are immutable. Containers run non-root with a read-only filesystem.
- RDS is private, encrypted, TLS-only and reachable only from the EKS node security group. EKS secrets use KMS envelope encryption.

## Honest limitations

- I could not run `terraform apply`, `helm` or `docker build` in the authoring environment, so only the backend tests were executed. Run
  `terraform validate`, `make helm-lint` and a first `docker compose up --build` before relying on it. See `docs/validation.md`.
- Chart and provider versions are pinned to releases I know; bump them as needed.
- Jenkins and SonarQube share one EC2 instance, which is fine for a project but not for production (use separate hosts or managed services).
- User identity is a demo header (`x-user-id`). Add Cognito/OIDC before exposing the watchlist to real users.
- A cluster autoscaler is not installed (node group tags are in place); the node group is fixed between `node_min_size` and `node_max_size` only if you add one.
- Rough cost: about $350-450/month (EKS control plane, 2 nodes, 2 NAT gateways, ALB, RDS, Jenkins host). Destroy when idle.
