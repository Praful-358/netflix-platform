#!/usr/bin/env bash
# End-to-end first deployment. Prerequisites: aws CLI (logged in), terraform >= 1.6,
# kubectl, jq, and the variables in infra/terraform/terraform.tfvars + TF_VAR_tmdb_api_key.
set -euo pipefail
cd "$(dirname "$0")/.."

REPO_URL="${1:?usage: scripts/bootstrap.sh <https-git-url-of-this-repo>}"
: "${TF_VAR_tmdb_api_key:?export TF_VAR_tmdb_api_key=<your TMDB v3 key> first}"

echo "==> 1/5 Terraform: VPC, EKS, ECR, RDS, IAM, add-ons, Jenkins (about 25 minutes)"
terraform -chdir=infra/terraform init -input=false
# Two-step apply: the cluster must exist before the kubernetes/helm resources can be planned.
terraform -chdir=infra/terraform apply -input=false -auto-approve -target=module.eks
terraform -chdir=infra/terraform apply -input=false -auto-approve

echo "==> 2/5 kubeconfig"
eval "$(terraform -chdir=infra/terraform output -raw kubeconfig_command)"

echo "==> 3/5 Render environment values (ECR URLs, WAF, cert, host) into the Helm chart"
scripts/render-env-values.sh

echo "==> 4/5 Point Argo CD at your repository"
sed "s#REPO_URL#${REPO_URL}#g" argocd/netflix-app.yaml | kubectl apply -f -

echo "==> 5/5 Done. Next steps"
cat <<EOF

  1. Commit and push helm/netflix/values-prod.yaml (it now contains your ECR URLs):
       git add helm/netflix/values-prod.yaml && git commit -m "chore: env values" && git push
  2. Build the first images (the pods stay ImagePullBackOff until they exist):
       open Jenkins -> $(terraform -chdir=infra/terraform output -raw jenkins_url)   and run the 'netflix' pipeline
  3. App URL (after Argo CD syncs):
       kubectl -n netflix get ingress netflix -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
  4. Argo CD:  $(terraform -chdir=infra/terraform output -raw argocd_admin_password_command)
  5. Grafana:  kubectl -n monitoring port-forward svc/monitoring-grafana 3000:80   (user: admin)
       password: terraform -chdir=infra/terraform output -raw grafana_admin_password
EOF
