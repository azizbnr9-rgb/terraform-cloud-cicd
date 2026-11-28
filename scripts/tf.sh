#!/usr/bin/env bash
# Enveloppe Terraform pour un environnement : calcule le bucket d'état et initialise le backend.
# Usage : ./scripts/tf.sh <dev|test|prod> <init|plan|apply|destroy|output> [options terraform]
set -euo pipefail

ENV="${1:?environnement requis : dev|test|prod}"
ACTION="${2:?action requise : init|plan|apply|destroy|output}"
shift 2

case "$ENV" in dev|test|prod) ;; *) echo "Environnement inconnu : $ENV" >&2; exit 1 ;; esac

REGION="${AWS_REGION:-us-east-1}"
PROJECT="${PROJECT_NAME:-cloud5}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
BUCKET="${TF_STATE_BUCKET:-${PROJECT}-tfstate-${ACCOUNT_ID}-${REGION}}"

cd "$ROOT/environments/$ENV"
terraform init -input=false -reconfigure -backend-config="bucket=${BUCKET}" >/dev/null
echo ">> environnement=${ENV} état=s3://${BUCKET}/${ENV}/terraform.tfstate"

case "$ACTION" in
  init)    ;;
  plan)    terraform plan -input=false -lock-timeout=5m -out=tfplan "$@"
           terraform show -no-color tfplan > plan.txt
           echo ">> plan lisible : environments/${ENV}/plan.txt" ;;
  apply)   if [[ "$ENV" == "prod" && "${CONFIRM_PROD:-}" != "yes" ]]; then
             echo "Apply prod refusé hors pipeline (définir CONFIRM_PROD=yes en connaissance de cause)." >&2; exit 1
           fi
           if [[ -f tfplan ]]; then terraform apply -input=false -lock-timeout=5m tfplan
           else terraform apply -input=false -lock-timeout=5m "$@"; fi ;;
  destroy) terraform destroy -input=false -lock-timeout=5m "$@" ;;
  output)  terraform output "$@" ;;
  *) echo "Action inconnue : $ACTION" >&2; exit 1 ;;
esac
