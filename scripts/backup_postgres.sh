#!/usr/bin/env bash
set -euo pipefail
set -a; source .env; set +a

START_TIME=$(date +%s)
DATE=$(date +%Y%m%d_%H%M%S)
FILENAME="neolis_dev_${DATE}.dump"

echo "=== DEBUT SAUVEGARDE POSTGRESQL ($DATE) ==="
docker exec -i neolis-postgres-1 pg_dump -U "$PG_SUPERUSER" -d neolis_dev -Fc -f "/tmp/${FILENAME}"

# Copie 1 : Dossier local hôte
docker cp "neolis-postgres-1:/tmp/${FILENAME}" "./sauvegardes/postgresql/${FILENAME}"
docker exec -i neolis-postgres-1 rm -f "/tmp/${FILENAME}"
sha256sum "./sauvegardes/postgresql/${FILENAME}" > "./sauvegardes/postgresql/${FILENAME}.sha256"

# Copie 2 : Dossier externe dédié PostgreSQL (Plan 3-2-1)
cp "./sauvegardes/postgresql/${FILENAME}" "./sauvegardes/copie_externe/postgresql/${FILENAME}"
cp "./sauvegardes/postgresql/${FILENAME}.sha256" "./sauvegardes/copie_externe/postgresql/${FILENAME}.sha256"

END_TIME=$(date +%s)
echo "Sauvegarde PostgreSQL réussie en $((END_TIME - START_TIME))s :"
ls -lh "./sauvegardes/postgresql/${FILENAME}"
cat "./sauvegardes/postgresql/${FILENAME}.sha256"
