# Projet Intégré ESIS-1 / CPDIA-1 – Banque NÉOLIS

Reconstruction complète et sécurisée du système d'information hybride de la **Banque NÉOLIS** (**PostgreSQL 16** pour le registre financier ACID et **MongoDB 7** pour la traçabilité documentaire et l'audit), orchestrée sous **Docker Compose**.

---

## 1. Prérequis et Outils
- **Docker Engine** & **Docker Compose** (Linux, macOS ou Windows WSL2)
- Clients graphiques recommandés : **DBeaver** (PostgreSQL sur port `5434`) et **MongoDB Compass** (MongoDB sur port `27018`)
- Utilitaire `sha256sum` et interpréteur `bash`

---

## 2. Démarrage du Laboratoire (Ordre d'exécution)

### Étape 1 : Configuration des variables d'environnement
Copier le modèle `.env.example` vers `.env` et renseigner des mots de passe forts (ne jamais versionner `.env`) :
```bash
cp .env.example .env
```

### Étape 2 : Démarrage des conteneurs Docker dû au fichier docker-compose.yml qui sera créé dans le dossier de la Banque Néolis

```bash
docker compose up -d
docker ps | docker compose ps
```
Vérifier que `neolis-postgres-1` (`healthy`) et `neolis-mongo-1` sont actifs.

### Étape 3 : Reconstruction et peuplement PostgreSQL (`neolis_dev`)
Exécuter les scripts SQL dans l'ordre numérique :
```bash
set -a && source .env && set +a
for f in postgresql/01_schema.sql postgresql/02_referentiels.sql postgresql/03_seed_data.sql \
         postgresql/04_verification_relations.sql postgresql/05_requetes_metier_1.3.sql \
         postgresql/06_transactions.sql postgresql/07_scenarios_recette.sql \
         postgresql/10_roles_permissions.sql postgresql/11_staging_qualite.sql postgresql/12_performance_index.sql; do
  echo "Exécution de \$f..."
  docker exec -i neolis-postgres-1 psql -U "\$PG_SUPERUSER" -d neolis_dev < "\$f"
done
```
*(Les scripts `08_scenarios_echec.sql`, `09_concurrence.sql` et `13_suppressions_metier.sql` servent aux tests de refus et de concurrence détaillés dans `tests/scenarios_recette.md`).*

### Étape 4 : Initialisation des collections, droits et données MongoDB
```bash
python3 scripts/generate_mongo_data.py
./mongodb/import_recette.sh
docker exec -i neolis-mongo-1 mongosh -u "\(MONGO_ROOT_USER" -p "\)MONGO_ROOT_PASSWORD" --authenticationDatabase admin < mongodb/01_roles_permissions_mongo.js
docker exec -i neolis-mongo-1 mongosh -u mongo_admin -p "\$MONGO_ROLE_ADMIN_PASSWORD" --authenticationDatabase neolis_dev < mongodb/03_requetes_mql_4_1.js
docker exec -i neolis-mongo-1 mongosh -u mongo_admin -p "\$MONGO_ROLE_ADMIN_PASSWORD" --authenticationDatabase neolis_dev < mongodb/04_requetes_mql_4_2.js
```

---

## 3. Sauvegardes, Restauration et Rapprochement
- **Sauvegardes 3-2-1** : `./scripts/backup_postgres.sh` et `./scripts/backup_mongo.sh` (exports hors conteneur dans `sauvegardes/` + `sauvegardes/copie_externe/`).
- **Restauration sur cible isolée (`neolis_restore`)** : `./scripts/restore_postgres.sh` et `./scripts/restore_mongo.sh` (procédure détaillée dans `restauration/README_restauration.md`).
- **Rapprochement inter-moteurs PostgreSQL / MongoDB** : `./scripts/reconciliation_pg_mongo.sh`.

---

## 4. Structure du Dépôt
- `compose.yaml` & `docker/init/` : Infrastructure multi-environnements (`DEV`, `QUALIF`, `PRÉPROD`, `PROD`).
- `schemas/` : Diagrammes MCD/MLD et architecture globale.
- `postgresql/` : Schéma, données de recette, transactions ACID, rôles RBAC et benchmarks d'indexation.
- `mongodb/` : Données JSONL de recette, scripts d'import, habilitations et requêtes MQL.
- `sauvegardes/` & `restauration/` : Artefacts sauvegardés, journaux de contrôle et Runbook PRA.
- `tests/scenarios_recette.md` : Matrice officielle des 20 scénarios de recette (`T01` à `T20`).
- `captures/` : 93 preuves visuelles indexées dans `captures/INDEX.md`.
- `rapport/` & `video/` : Rapport final PDF et démonstration vidéo commentée.
