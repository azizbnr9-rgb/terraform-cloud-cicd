#!/usr/bin/env bash
# Contrôle qualité : aucun secret ni fichier d'état dans le dépôt.
set -euo pipefail
cd "$(dirname "$0")/.."
status=0

if git ls-files | grep -E '(\.tfstate(\.backup)?$|/\.terraform/|\.tfplan$|(^|/)tfplan$)'; then
  echo "ERREUR : fichiers d'état, de plan ou .terraform versionnés." >&2; status=1
fi

if git grep -nIE '(AKIA|ASIA)[A-Z0-9]{16}|aws_secret_access_key\s*=|password\s*=\s*"[^"]+"|BEGIN (RSA|OPENSSH) PRIVATE KEY' \
     -- ':!scripts/check-secrets.sh' ':!docs/**'; then
  echo "ERREUR : motif de secret détecté." >&2; status=1
fi

[[ $status -eq 0 ]] && echo "Aucun secret ni fichier d'état détecté."
exit $status
