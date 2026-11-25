#!/usr/bin/env bash
set -euo pipefail

set -a
source .env
set +a

echo "=== 1. INJECTION DES ECARTS VOLONTAIRES DANS MONGODB ==="
docker exec -i neolis-mongo-1 mongosh -u mongo_app -p "$MONGO_ROLE_APP_PASSWORD" --authenticationDatabase neolis_dev --quiet --eval '
  const dbN = db.getSiblingDB("neolis_dev");
  dbN.journaux_audit.insertMany([
    { type_evenement: "virement_valide", reference_virement: "VIR-FAUX-999", statut_doc: "valide", montant: 1500.00, date: new Date() },
    { type_evenement: "virement_valide", reference_virement: "VIR-EMMA-SAMI-001", statut_doc: "refuse", montant: 275.50, date: new Date() }
  ]);
  print("2 documents de test avec ecarts inseres dans MongoDB.");
'

echo ""
echo "=== 2. EXECUTION DU RAPPORT DE RAPPROCHEMENT (POSTGRESQL vs MONGODB) ==="
PG_DATA=$(docker exec -i neolis-postgres-1 psql -U "$PG_SUPERUSER" -d neolis_dev -t -A -F "|" -c "SELECT reference, statut FROM VIREMENT;")

docker exec -i \
  -e PG_DATA="$PG_DATA" \
  neolis-mongo-1 mongosh -u mongo_auditeur -p "$MONGO_ROLE_AUDITEUR_PASSWORD" --authenticationDatabase neolis_dev --quiet --eval '
  const pgMap = {};
  process.env.PG_DATA.trim().split("\n").forEach(line => {
    if (line) {
      const [ref, statut] = line.split("|");
      pgMap[ref.trim()] = statut.trim();
    }
  });

  const docs = db.getSiblingDB("neolis_dev").journaux_audit.find({ type_evenement: "virement_valide" }).toArray();
  let anomalies = 0;

  docs.forEach(doc => {
    const ref = doc.reference_virement;
    if (!(ref in pgMap)) {
      anomalies++;
      print("[ANOMALIE - REFERENCE INEXISTANTE] Ref: " + ref + " | Statut Mongo: " + doc.statut_doc + " | PostgreSQL: ABSENT -> Action: MISE EN QUARANTAINE");
    } else if (pgMap[ref] !== doc.statut_doc) {
      anomalies++;
      print("[ANOMALIE - STATUT DIVERGENT] Ref: " + ref + " | Statut Mongo: " + doc.statut_doc + " | Statut PostgreSQL: " + pgMap[ref] + " -> Action: RELECTURE DEPUIS POSTGRESQL");
    } else {
      print("[CONFORME] Ref: " + ref + " | Statut: " + doc.statut_doc);
    }
  });

  print("\nTotal anomalies detectees : " + anomalies);
'
