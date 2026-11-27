#!/usr/bin/env bash
set -euo pipefail
set -a; source .env; set +a

BACKUP_PATH=${1:-$(ls -t sauvegardes/postgresql/*.dump | head -n 1)}
if [ ! -f "$BACKUP_PATH" ]; then
  echo "Erreur : fichier de sauvegarde introuvable."
  exit 1
fi

FILENAME=$(basename "$BACKUP_PATH")
START_TIME=$(date +%s)

echo "=== DEBUT RESTAURATION POSTGRESQL VERS 'neolis_restore' DEPUIS $FILENAME ==="
sha256sum -c "${BACKUP_PATH}.sha256"

docker exec -i neolis-postgres-1 psql -U "$PG_SUPERUSER" -d postgres -c "DROP DATABASE IF EXISTS neolis_restore WITH (FORCE);"
docker exec -i neolis-postgres-1 psql -U "$PG_SUPERUSER" -d postgres -c "CREATE DATABASE neolis_restore OWNER adm_dev;"

docker cp "$BACKUP_PATH" "neolis-postgres-1:/tmp/${FILENAME}"
docker exec -i neolis-postgres-1 pg_restore -U "$PG_SUPERUSER" -d neolis_restore --no-owner --role=adm_dev "/tmp/${FILENAME}"
docker exec -i neolis-postgres-1 rm -f "/tmp/${FILENAME}"

echo "=== CONTROLES DE COHERENCE SUR NEOLIS_RESTORE ==="
docker exec -i neolis-postgres-1 psql -U "$PG_SUPERUSER" -d neolis_restore <<'SQL'
SELECT 'CLIENTS' AS table_verifiee, COUNT(*) AS nb_lignes FROM CLIENT
UNION ALL SELECT 'COMPTES', COUNT(*) FROM COMPTE
UNION ALL SELECT 'VIREMENTS', COUNT(*) FROM VIREMENT
UNION ALL SELECT 'MOUVEMENTS', COUNT(*) FROM MOUVEMENT;

SELECT COUNT(*) AS nb_contraintes_actives FROM information_schema.table_constraints WHERE table_schema = 'public';

CALL executer_virement('IDEM-RESTORE-TEST-01', 9998, 9999, 24.50, 'VIR-RESTORE-TEST-01');
SELECT id_compte, solde FROM COMPTE WHERE id_compte IN (9998, 9999) ORDER BY id_compte;
SQL

END_TIME=$(date +%s)
echo "Restauration PostgreSQL et contrôles terminés en $((END_TIME - START_TIME))s."
