#!/usr/bin/env bash
# Writes helm/netflix/values-prod.yaml from `terraform output`. Safe to re-run;
# it keeps the image tags Jenkins has already written.
set -euo pipefail
cd "$(dirname "$0")/.."

TF="terraform -chdir=infra/terraform"
FILE=helm/netflix/values-prod.yaml

FE_REPO=$($TF output -json ecr_repository_urls | jq -r .frontend)
BE_REPO=$($TF output -json ecr_repository_urls | jq -r .backend)
REGION=$($TF output -raw region)
SECRET=$($TF output -raw app_secret_name)
WAF=$($TF output -raw waf_acl_arn)
CERT="${ACM_CERTIFICATE_ARN:-$(grep -E '^\s*acm_certificate_arn' infra/terraform/terraform.tfvars 2>/dev/null | sed -E 's/.*"(.*)".*/\1/' || true)}"
HOST="${APP_HOST:-$(grep -E '^\s*domain_name' infra/terraform/terraform.tfvars 2>/dev/null | sed -E 's/.*"(.*)".*/\1/' || true)}"

# Preserve existing tags (Jenkins owns them after the first build).
FE_TAG=$(grep -A3 '^frontend:' "$FILE" | grep 'tag:' | sed -E 's/.*"(.*)".*/\1/' || echo bootstrap)
BE_TAG=$(grep -A3 '^backend:'  "$FILE" | grep 'tag:' | sed -E 's/.*"(.*)".*/\1/' || echo bootstrap)

cat > "$FILE" <<EOF
# Rendered by scripts/render-env-values.sh from \`terraform output\`.
# Jenkins rewrites the two \`tag:\` lines on every successful build (GitOps).
frontend:
  image:
    repository: ${FE_REPO}
    tag: "${FE_TAG:-bootstrap}"

backend:
  image:
    repository: ${BE_REPO}
    tag: "${BE_TAG:-bootstrap}"

externalSecrets:
  region: ${REGION}
  secretName: ${SECRET}

ingress:
  host: "${HOST}"
  certificateArn: "${CERT}"
  wafAclArn: "${WAF}"
EOF
echo "wrote $FILE"
