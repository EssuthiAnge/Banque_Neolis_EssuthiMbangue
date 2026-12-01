#!/usr/bin/env bash
set -euo pipefail
set -a; source .env; set +a

docker exec -i neolis-mongo-1 rm -rf /tmp/donnees_recette
docker cp mongodb/donnees_recette neolis-mongo-1:/tmp/donnees_recette

docker exec -i neolis-mongo-1 mongosh -u "$MONGO_ROOT_USER" -p "$MONGO_ROOT_PASSWORD" --authenticationDatabase admin --quiet --eval '
  const dbDev = db.getSiblingDB("neolis_dev");
  dbDev.evenements_navigation.deleteMany({});
  dbDev.historiques_operations.deleteMany({});
  dbDev.evenements_cheques.deleteMany({});
  dbDev.journaux_audit.deleteMany({source_donnees: "generation_seed_42"});
  dbDev.staging_evenements.deleteMany({});
'

for col in evenements_navigation historiques_operations evenements_cheques journaux_audit; do
  docker exec -i neolis-mongo-1 mongoimport \
    -u "$MONGO_ROOT_USER" -p "$MONGO_ROOT_PASSWORD" \
    --authenticationDatabase admin \
    --db neolis_dev \
    --collection "$col" \
    --file "/tmp/donnees_recette/${col}.jsonl"
done

docker exec -i neolis-mongo-1 mongoimport \
  -u "$MONGO_ROOT_USER" -p "$MONGO_ROOT_PASSWORD" \
  --authenticationDatabase admin \
  --db neolis_dev \
  --collection staging_evenements \
  --file "/tmp/donnees_recette/staging_evenements_defauts.jsonl"

docker exec -i neolis-mongo-1 mongosh -u "$MONGO_ROOT_USER" -p "$MONGO_ROOT_PASSWORD" --authenticationDatabase admin --quiet --eval '
  const dbDev = db.getSiblingDB("neolis_dev");
  dbDev.evenements_navigation.find({date_evenement: {$type: "string"}}).forEach(d => {
    dbDev.evenements_navigation.updateOne({_id: d._id}, {$set: {date_evenement: new Date(d.date_evenement)}});
  });
  dbDev.historiques_operations.find({date_operation: {$type: "string"}}).forEach(d => {
    dbDev.historiques_operations.updateOne({_id: d._id}, {$set: {date_operation: new Date(d.date_operation)}});
  });
  dbDev.journaux_audit.find({date_evenement: {$type: "string"}}).forEach(d => {
    dbDev.journaux_audit.updateOne({_id: d._id}, {$set: {date_evenement: new Date(d.date_evenement)}});
  });
  print("\n--- VOLUMES VERIFIES DANS NEOLIS_DEV ---");
  dbDev.getCollectionNames().forEach(c => print(c + " : " + dbDev[c].countDocuments()));
'
