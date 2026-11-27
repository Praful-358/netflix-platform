#!/usr/bin/env bash
# Tear everything down in the right order. The ALB is created by the Kubernetes
# controller (not Terraform), so it must be deleted first or the VPC cannot be removed.
set -euo pipefail
cd "$(dirname "$0")/.."

read -r -p "This destroys the whole platform, including the database. Type 'destroy' to continue: " ok
[ "$ok" = "destroy" ] || exit 1

eval "$(terraform -chdir=infra/terraform output -raw kubeconfig_command)" || true
kubectl delete application netflix -n argocd --ignore-not-found --wait=true || true
kubectl delete ingress --all -A --ignore-not-found --wait=true || true
sleep 60   # let the controller remove the ALB and its security groups

terraform -chdir=infra/terraform destroy -auto-approve
