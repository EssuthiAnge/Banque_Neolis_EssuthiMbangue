#!/bin/bash
# Matrice d'isolation 4x4 PostgreSQL + MongoDB (SEC-201 / RG15)
set -uo pipefail
cd "$(dirname "$0")/.."
set -a; source .env; set +a

envs=(dev qualif preprod prod)
pass=0; fail=0

verdict() {  # $1=libelle $2=attendu(OK|REFUS) $3=code retour $4=sortie $5=motif attendu
  if [ "$2" = "OK" ]; then
    [ "$3" -eq 0 ] && r=PASS || r=FAIL
  else
    if [ "$3" -ne 0 ] && grep -qi "$5" <<<"$4"; then r=PASS; else r=FAIL; fi
  fi
  echo "[$r] $1 (attendu : $2)"
  if [ "$r" = PASS ]; then pass=$((pass+1)); else fail=$((fail+1)); fi
}

for u in "${envs[@]}"; do
  pw="PG_ADM_${u^^}_PASSWORD"; mpw="MONGO_ADM_${u^^}_PASSWORD"
  for d in "${envs[@]}"; do
    exp=REFUS; [ "$u" = "$d" ] && exp=OK

    out=$(docker compose exec -T -e PGPASSWORD="${!pw}" postgres \
      psql -h localhost -U "adm_$u" -d "neolis_$d" -Atc "SELECT current_user, current_database()" 2>&1)
    rc=$?
    verdict "PG    adm_$u -> neolis_$d" "$exp" $rc "$out" "permission denied"

    out=$(docker compose exec -T mongo mongosh --quiet -u "adm_$u" -p "${!mpw}" \
      --authenticationDatabase "neolis_$u" "neolis_$d" \
      --eval 'if (db.getCollectionNames().length < 0) quit(1)' 2>&1)
    rc=$?
    verdict "MONGO adm_$u -> neolis_$d" "$exp" $rc "$out" "not authorized"
  done
done

echo "Resultat : $pass PASS / $fail FAIL (32 attendus)"
[ "$fail" -eq 0 ]
