#!/usr/bin/env bash
# Crée le bucket d'état (une seule fois), puis migre l'état du bootstrap dans ce bucket.
# Idempotent : si le bucket existe déjà, se contente de réinitialiser sur le backend distant.
# Usage : AWS_REGION=us-east-1 ./scripts/bootstrap.sh
set -euo pipefail

REGION="${AWS_REGION:-us-east-1}"
PROJECT="${PROJECT_NAME:-cloud5}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT/bootstrap"

ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
BUCKET="${PROJECT}-tfstate-${ACCOUNT_ID}-${REGION}"
echo "Compte ${ACCOUNT_ID} | région ${REGION} | bucket d'état ${BUCKET}"

write_backend() {
  cat > backend.tf <<EOF
terraform {
  backend "s3" {
    key          = "bootstrap/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}
EOF
}

if aws s3api head-bucket --bucket "$BUCKET" 2>/dev/null; then
  echo "Le bucket existe déjà : initialisation sur le backend distant."
  write_backend
  terraform init -input=false -reconfigure \
    -backend-config="bucket=${BUCKET}" -backend-config="region=${REGION}"
  terraform apply -input=false -auto-approve -var="aws_region=${REGION}" -var="project_name=${PROJECT}"
else
  echo "Création du bucket avec un état local temporaire."
  rm -f backend.tf
  terraform init -input=false
  terraform apply -input=false -auto-approve -var="aws_region=${REGION}" -var="project_name=${PROJECT}"

  echo "Migration de l'état du bootstrap dans le bucket."
  write_backend
  terraform init -input=false -migrate-state -force-copy \
    -backend-config="bucket=${BUCKET}" -backend-config="region=${REGION}"
  rm -f terraform.tfstate terraform.tfstate.backup
fi

echo "state_bucket=${BUCKET}"
if [[ -n "${GITHUB_OUTPUT:-}" ]]; then echo "state_bucket=${BUCKET}" >> "$GITHUB_OUTPUT"; fi
