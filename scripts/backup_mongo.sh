#!/usr/bin/env bash
set -euo pipefail
set -a; source .env; set +a

START_TIME=$(date +%s)
DATE=$(date +%Y%m%d_%H%M%S)
DIRNAME="neolis_dev_${DATE}"

echo "=== DEBUT SAUVEGARDE MONGODB ($DATE) ==="
docker exec -i neolis-mongo-1 mongodump \
  -u "$MONGO_ROOT_USER" -p "$MONGO_ROOT_PASSWORD" \
  --authenticationDatabase admin \
  --db neolis_dev \
  --out "/tmp/${DIRNAME}"

docker cp "neolis-mongo-1:/tmp/${DIRNAME}/neolis_dev" "./sauvegardes/mongodb/${DIRNAME}"
docker exec -i neolis-mongo-1 rm -rf "/tmp/${DIRNAME}"
cp -r "./sauvegardes/mongodb/${DIRNAME}" "./sauvegardes/copie_externe/mongodb/${DIRNAME}"

END_TIME=$(date +%s)
echo "Sauvegarde MongoDB réussie en $((END_TIME - START_TIME))s :"
du -sh "./sauvegardes/mongodb/${DIRNAME}"
