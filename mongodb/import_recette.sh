#!/usr/bin/env bash
set -euo pipefail

# Charge les secrets depuis le fichier .env (non versionne)
set -a
source .env
set +a

# Copie des fichiers sources JSONL dans le conteneur MongoDB
docker cp mongodb/donnees_recette neolis-mongo-1:/tmp/donnees_recette

# Nettoyage des collections de recette sur neolis_dev avant import
docker exec -i neolis-mongo-1 mongosh -u "$MONGO_ROOT_USER" -p "$MONGO_ROOT_PASSWORD" --authenticationDatabase admin --quiet --eval '
  const dbDev = db.getSiblingDB("neolis_dev");
  dbDev.evenements_navigation.deleteMany({});
  dbDev.historiques_operations.deleteMany({});
  dbDev.evenements_cheques.deleteMany({});
'

# Importation via mongoimport
for col in evenements_navigation historiques_operations evenements_cheques; do
  docker exec -i neolis-mongo-1 mongoimport \
    -u "$MONGO_ROOT_USER" -p "$MONGO_ROOT_PASSWORD" \
    --authenticationDatabase admin \
    --db neolis_dev \
    --collection "$col" \
    --file "/tmp/donnees_recette/${col}.jsonl"
done

# Conversion des dates texte ISO en vrais objets BSON Date et verification des volumes
docker exec -i neolis-mongo-1 mongosh -u "$MONGO_ROOT_USER" -p "$MONGO_ROOT_PASSWORD" --authenticationDatabase admin --quiet --eval '
  const dbDev = db.getSiblingDB("neolis_dev");
  dbDev.evenements_navigation.find().forEach(d => {
    dbDev.evenements_navigation.updateOne({_id: d._id}, {$set: {date_evenement: new Date(d.date_evenement)}});
  });
  dbDev.historiques_operations.find().forEach(d => {
    dbDev.historiques_operations.updateOne({_id: d._id}, {$set: {date_operation: new Date(d.date_operation)}});
  });
  print("\n--- VOLUMES VERIFIES DANS NEOLIS_DEV ---");
  print("evenements_navigation : " + dbDev.evenements_navigation.countDocuments());
  print("historiques_operations : " + dbDev.historiques_operations.countDocuments());
  print("evenements_cheques : " + dbDev.evenements_cheques.countDocuments());
'
