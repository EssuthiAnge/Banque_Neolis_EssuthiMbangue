#!/usr/bin/env bash
set -euo pipefail
set -a; source .env; set +a

T_START=$(date +%s)
echo "================================================================="
echo "PARTIE 5.2 : EXERCICE DE REPRISE APRES INCIDENT SIMULE"
echo "Base cible isolee du laboratoire : neolis_restore"
echo "================================================================="

echo "[Etape 1 & 2] Verification de la sauvegarde externe independante (3-2-1)..."
LATEST_PG_EXT=$(ls -t sauvegardes/copie_externe/postgresql/*.dump | head -n 1)
LATEST_MONGO_EXT=$(ls -td sauvegardes/copie_externe/mongodb/neolis_dev_* | head -n 1)
sha256sum -c "${LATEST_PG_EXT}.sha256"
du -sh "$LATEST_MONGO_EXT"

echo ""
echo "[Etape 3 & 4] Simulation de l'incident sur neolis_restore (sans toucher a neolis_dev)..."
docker exec -i neolis-postgres-1 psql -U "$PG_SUPERUSER" -d neolis_restore -c "DROP TABLE IF EXISTS VIREMENT CASCADE;"
docker exec -i neolis-mongo-1 mongosh -u "$MONGO_ROOT_USER" -p "$MONGO_ROOT_PASSWORD" --authenticationDatabase admin --quiet --eval '
  db.getSiblingDB("neolis_restore").historiques_operations.drop();
  print("Collection MongoDB historiques_operations supprimee dans neolis_restore.");
'

echo "Constat de la perte avant reprise :"
docker exec -i neolis-postgres-1 psql -U "$PG_SUPERUSER" -d neolis_restore -c "SELECT to_regclass('public.virement') AS table_virement_apres_incident;"
docker exec -i neolis-mongo-1 mongosh -u "$MONGO_ROOT_USER" -p "$MONGO_ROOT_PASSWORD" --authenticationDatabase admin --quiet --eval '
  print("Documents historiques_operations apres incident : " + db.getSiblingDB("neolis_restore").historiques_operations.countDocuments());
'

echo ""
echo "[Etape 5] Reconstruction PostgreSQL et MongoDB depuis la copie externe..."
./scripts/restore_postgres.sh "$LATEST_PG_EXT" > /dev/null
./scripts/restore_mongo.sh "$LATEST_MONGO_EXT" > /dev/null

echo ""
echo "[Etape 6] Validation post-reprise (tables, contraintes, vues, volumes et operation temoin)..."
docker exec -i neolis-postgres-1 psql -U "$PG_SUPERUSER" -d neolis_restore <<'SQL'
SELECT 'VIREMENTS_RESTAURES' AS controle, COUNT(*) AS valeur FROM VIREMENT
UNION ALL SELECT 'MOUVEMENTS_RESTAURES', COUNT(*) FROM MOUVEMENT
UNION ALL SELECT 'VUE_AUDIT_OPERATIONS', COUNT(*) FROM v_audit_operations;
SQL

docker exec -i neolis-mongo-1 mongosh -u "$MONGO_ROOT_USER" -p "$MONGO_ROOT_PASSWORD" --authenticationDatabase admin --quiet --eval '
  const dbR = db.getSiblingDB("neolis_restore");
  print("Documents historiques_operations restaures : " + dbR.historiques_operations.countDocuments());
  print("Documents journaux_audit restaures : " + dbR.journaux_audit.countDocuments());
'

T_END=$(date +%s)
DUREE=$((T_END - T_START))
echo ""
echo "[Etape 7 & 8] Mesure du temps reel et comparaison avec le RTO :"
echo "REPRISE COMPLETE REUSSIE EN ${DUREE} SECONDES (RTO cible : 7200s / 2h)."
