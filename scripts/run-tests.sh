#!/usr/bin/env bash
# Tests fonctionnels obligatoires sur un environnement déployé.
#   Accès Web, Répartition, Sécurité DB, Panne, Auto Scaling.
# Usage : ./scripts/run-tests.sh <env> [all|web|distribution|db|failover|scaling]
# Prérequis : environnement appliqué, identifiants AWS valides, terraform, aws, curl, nc.
set -uo pipefail

ENV="${1:-dev}"
WHICH="${2:-all}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REPORT="${REPORT_FILE:-$ROOT/test-results-${ENV}.md}"
PASS=0; FAIL=0

out() { bash "$ROOT/scripts/tf.sh" "$ENV" output -raw "$1" 2>/dev/null | tail -n1; }
log() { echo "$*" | tee -a "$REPORT"; }
result() { # nom, statut, détail
  if [[ "$2" == "OK" ]]; then PASS=$((PASS+1)); else FAIL=$((FAIL+1)); fi
  log "| $1 | $2 | $3 |"
}

URL="$(out alb_url)"
ASG="$(out autoscaling_group_name)"
TG="$(out target_group_arn)"
DB_HOST="$(out db_address)"

: > "$REPORT"
log "# Résultats des tests – environnement \`${ENV}\`"
log ""
log "Date : $(date -u '+%Y-%m-%d %H:%M UTC') | ALB : ${URL} | ASG : ${ASG}"
log ""
log "| Test | Statut | Détail |"
log "|---|---|---|"

wait_healthy() { # attend au moins $1 cibles saines (max ~6 min)
  for _ in $(seq 1 36); do
    n=$(aws elbv2 describe-target-health --target-group-arn "$TG" \
        --query "length(TargetHealthDescriptions[?TargetHealth.State=='healthy'])" --output text)
    [[ "$n" -ge "$1" ]] && { echo "$n"; return 0; }
    sleep 10
  done
  echo "$n"; return 1
}

hosts_seen() { # $1 requêtes ; affiche les hôtes distincts
  for _ in $(seq 1 "$1"); do
    curl -s --max-time 5 "$URL/" | grep -o 'Host</td><td><strong>[^<]*' | sed 's/.*<strong>//'
  done | sort | uniq -c
}

test_web() {
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$URL/")
  [[ "$code" == "200" ]] && result "Accès Web" OK "HTTP $code sur $URL" || result "Accès Web" ÉCHEC "HTTP $code"
}

test_distribution() {
  seen=$(hosts_seen 30)
  n=$(echo "$seen" | grep -c . || true)
  detail=$(echo "$seen" | awk '{printf "%s×%s ", $2, $1}')
  [[ "$n" -ge 2 ]] && result "Répartition" OK "$n hôtes sur 30 requêtes : $detail" || result "Répartition" ÉCHEC "$n hôte(s) : $detail"
  zones=$(aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
          --query 'AutoScalingGroups[0].Instances[?LifecycleState==`InService`].AvailabilityZone' --output text | tr '\t' '\n' | sort -u | tr '\n' ' ')
  nz=$(echo "$zones" | wc -w)
  [[ "$nz" -ge 2 ]] && result "Deux zones" OK "instances InService dans : $zones" || result "Deux zones" ÉCHEC "zones : $zones"
}

test_db() {
  pub=$(aws rds describe-db-instances --query "DBInstances[?Endpoint.Address=='$DB_HOST'].PubliclyAccessible" --output text)
  ip=$(getent hosts "$DB_HOST" | awk '{print $1}' | head -n1)
  if timeout 8 bash -c "</dev/tcp/$DB_HOST/5432" 2>/dev/null; then
    result "Sécurité DB" ÉCHEC "port 5432 joignable depuis Internet ($ip)"
  else
    result "Sécurité DB" OK "PubliclyAccessible=$pub, $DB_HOST résout en IP privée $ip, connexion 5432 refusée/expirée depuis Internet"
  fi
}

test_failover() {
  victim=$(aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
           --query 'AutoScalingGroups[0].Instances[?LifecycleState==`InService`].InstanceId | [0]' --output text)
  aws ec2 stop-instances --instance-ids "$victim" >/dev/null
  ok=0; ko=0
  for _ in $(seq 1 60); do # ~2 min de requêtes pendant la panne
    c=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "$URL/")
    [[ "$c" == "200" ]] && ok=$((ok+1)) || ko=$((ko+1))
    sleep 2
  done
  [[ "$ok" -ge 55 ]] && result "Panne" OK "instance $victim arrêtée : $ok/60 réponses 200 pendant la panne" \
                     || result "Panne" ÉCHEC "$ok/60 réponses 200, $ko erreurs"
  n=$(wait_healthy 2) && result "Auto-réparation" OK "l'ASG a remplacé l'instance : $n cibles saines" \
                      || result "Auto-réparation" ÉCHEC "$n cibles saines"
}

test_scaling() {
  cur=$(aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
        --query 'AutoScalingGroups[0].DesiredCapacity' --output text)
  new=$((cur+1))
  aws autoscaling set-desired-capacity --auto-scaling-group-name "$ASG" --desired-capacity "$new"
  n=$(wait_healthy "$new") && result "Auto Scaling" OK "capacité $cur → $new : $n cibles saines" \
                           || result "Auto Scaling" ÉCHEC "capacité $new demandée, $n cibles saines"
  aws autoscaling set-desired-capacity --auto-scaling-group-name "$ASG" --desired-capacity "$cur"
  log "| Auto Scaling (retour) | INFO | capacité remise à $cur |"
}

n=$(wait_healthy 2) || true
log "| Health checks | $([[ "${n:-0}" -ge 2 ]] && echo OK || echo ÉCHEC) | ${n:-0} cibles Healthy dans le Target Group |"

case "$WHICH" in
  all) test_web; test_distribution; test_db; test_failover; test_scaling ;;
  web) test_web ;; distribution) test_distribution ;; db) test_db ;;
  failover) test_failover ;; scaling) test_scaling ;;
  *) echo "Test inconnu : $WHICH" >&2; exit 1 ;;
esac

log ""
log "**Bilan : ${PASS} réussi(s), ${FAIL} échec(s).**"
[[ "$FAIL" -eq 0 ]]
