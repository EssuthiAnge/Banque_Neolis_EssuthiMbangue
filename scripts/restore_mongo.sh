#!/usr/bin/env bash
set -euo pipefail
set -a; source .env; set +a

BACKUP_DIR=${1:-$(ls -td sauvegardes/mongodb/neolis_dev_* | head -n 1)}
DIRNAME=$(basename "$BACKUP_DIR")
START_TIME=$(date +%s)

echo "=== DEBUT RESTAURATION MONGODB VERS 'neolis_restore' DEPUIS $DIRNAME ==="
docker cp "$BACKUP_DIR" "neolis-mongo-1:/tmp/${DIRNAME}"
docker exec -i neolis-mongo-1 mongosh -u "$MONGO_ROOT_USER" -p "$MONGO_ROOT_PASSWORD" --authenticationDatabase admin --quiet --eval 'db.getSiblingDB("neolis_restore").dropDatabase();'
docker exec -i neolis-mongo-1 mongorestore -u "$MONGO_ROOT_USER" -p "$MONGO_ROOT_PASSWORD" --authenticationDatabase admin --db neolis_restore "/tmp/${DIRNAME}"
docker exec -i neolis-mongo-1 rm -rf "/tmp/${DIRNAME}"

echo "=== COMPARAISON DES VOLUMES ET 2 REQUETES DE CONTROLE ==="
docker exec -i neolis-mongo-1 mongosh -u "$MONGO_ROOT_USER" -p "$MONGO_ROOT_PASSWORD" --authenticationDatabase admin --quiet --eval '
  const src = db.getSiblingDB("neolis_dev");
  const dst = db.getSiblingDB("neolis_restore");
  ["evenements_navigation", "historiques_operations", "evenements_cheques", "journaux_audit", "simulation_events_bonus"].forEach(col => {
    print(col + " -> Source (dev): " + src[col].countDocuments() + " | Restauré (restore): " + dst[col].countDocuments());
  });
  print("\nControle 1 (Session Emma) : " + dst.evenements_navigation.countDocuments({ session: "SESS-EMMA-01" }) + " documents");
  print("Controle 2 (Virement ref PG) : " + dst.historiques_operations.countDocuments({ reference_pg: "VIR-EMMA-SAMI-001" }) + " documents");
'
END_TIME=$(date +%s)
echo "Restauration MongoDB et contrôles terminés en $((END_TIME - START_TIME))s."
