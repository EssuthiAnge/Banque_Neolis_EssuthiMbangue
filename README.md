# Projet Intégré ESIS-1 / CPDIA-1 – Banque NÉOLIS

Reconstruction complète, sécurisée et résiliente du système d'information hybride de la **Banque NÉOLIS**, combinant **PostgreSQL 17** (grand livre financier transactionnel ACID) et **MongoDB 7.0** (traçabilité documentaire des parcours clients et journal d'audit immuable *Append-Only*), orchestrée sous **Docker Compose**.

---

## 1. Prérequis et Compatibilité (Linux / macOS / Windows)

Pour démarrer, reconstruire et contrôler le laboratoire sur un poste neuf :
- **Docker Engine** ($\ge 24.0$) et **Docker Compose** ($\ge 2.20$)
  - *Linux (Ubuntu / Debian)* : exécution native dans un terminal `bash`.
  - *macOS* : Docker Desktop + terminal `zsh` ou `bash`.
  - *Windows* : Docker Desktop avec intégration **WSL2 (Ubuntu)** recommandée pour exécuter les scripts `.sh`.
- **Clients graphiques recommandés** :
  - **DBeaver** : connexion PostgreSQL sur `127.0.0.1`, port **`5434`**.
  - **MongoDB Compass** : connexion MongoDB sur `mongodb://127.0.0.1:27018`.
- **Utilitaires CLI** : `bash`, `python3` ($\ge 3.10$), `sha256sum`.

---

## 2. Architecture et Choix d'Isolation des Environnements

### Séparation logique (Laboratoire Docker actuel — `compose.yaml`)
Conformément au cahier des charges (§2.1), la séparation des 4 environnements (`DEV`, `QUALIF`, `PRÉPROD`, `PROD`) est réalisée par **bases logiques distinctes** (`4 bases PostgreSQL` + `4 bases MongoDB` = **8 catalogues indépendants**) hébergées au sein de **2 conteneurs Docker** (`neolis-postgres-1` et `neolis-mongo-1`).
* **Mécanisme d'isolation logique** : Un moteur SGBD unique par technologie gère les 4 bases séparément au niveau logiciel. L'étanchéité repose sur des utilisateurs distincts (`adm_dev`, `adm_qualif`, `adm_preprod`, `adm_prod`), la révocation des privilèges par défaut (`REVOKE CONNECT ON DATABASE ... FROM PUBLIC`) et des droits granulaires empêchant tout rôle de développement ou stagiaire d'accéder aux bases supérieures.

### Limites du choix retenu et conséquences en cas d'incident conteneur
Bien que la séparation logique soit parfaitement étanche sur le plan des habilitations, elle présente une **limite physique majeure (Point de défaillance unique / SPOF)** :
1. **Mort simultanée des 4 environnements en cas de crash conteneur** : Parce que les 4 bases logiques partagent le même processus serveur, **si un conteneur tombe en panne, plante ou est supprimé accidentellement, ce sont les 4 bases liées à ce conteneur (`DEV`, `QUALIF`, `PRÉPROD` et `PROD`) qui meurent ou deviennent indisponibles simultanément**.
2. **Contention des ressources (CPU / RAM / I/O)** : Une requête lourde ou un test de charge exécuté en `DEV` consomme la mémoire et le processeur du même conteneur, dégradant directement les temps de réponse de `PROD`.
3. **Dépendance critique à la sauvegarde externe** : Si les volumes locaux d'un conteneur étaient corrompus, aucune autre instance locale ne pourrait prendre le relais ; seule la **sauvegarde externe 3-2-1** (`sauvegardes/copie_externe/`) permet la reconstruction.

### Architecture cible en entreprise (8 conteneurs — Isolation physique et logique)
En production bancaire réelle (`schemas/architecture_cible_8_conteneurs.png`), la séparation logique par droits est complétée par une **séparation physique complète** :
* **8 conteneurs ou serveurs dédiés** (`4 instances PostgreSQL` sur les ports `5434`–`5437` + `4 instances MongoDB` sur les ports `27018`–`27021`), répartis sur **4 réseaux Docker isolés** (`net_dev`, `net_qualif`, `net_preprod`, `net_prod`).
* **Bénéfice** : Chaque environnement dispose de son propre moteur, de sa propre mémoire RAM et de son propre volume. Si le conteneur `DEV` tombe en panne ou sature, `QUALIF`, `PRÉPROD` et `PROD` continuent de fonctionner sans la moindre interruption. *(Note : dans ce laboratoire, la conservation des 2 conteneurs initiaux est documentée comme un compromis assumé afin de préserver la stabilité et la reproductibilité de l'ensemble des scripts et preuves validés).*

---

## 3. Procédure de Démarrage et Reconstruction (Ordre Strict)

### Étape 1 : Configuration des variables d'environnement (sans secrets versionnés)
Copier le modèle `.env.example` vers `.env` et remplacer chaque valeur `CHANGE_ME` par un mot de passe fort :
```bash
cp .env.example .env
# Éditer .env localement (ce fichier est ignoré par .gitignore et ne doit jamais être transmis)
```

### Étape 2 : Lancement des conteneurs et création des 4 environnements (`compose.yaml`)
```bash
docker compose up -d
docker compose ps
```
Les scripts d'initialisation (`docker/init/postgres/00_init_envs.sh` et `docker/init/mongo/00_init_envs.sh`) créent et cloisonnent automatiquement les 4 environnements (`neolis_dev`, `neolis_qualif`, `neolis_preprod`, `neolis_prod`).

**Vérifier l'isolation des 32 accès inter-environnements :**
```bash
./scripts/test_isolation.sh
```

### Étape 3 : Reconstruction et exploitation PostgreSQL (`neolis_dev`)
Charger les variables d'environnement puis exécuter les scripts SQL dans l'ordre :
```bash
set -a && source .env && set +a

# Schéma (10 tables, 116 contraintes, 2 vues, 1 fonction), référentiels et données de recette
for f in \
  postgresql/01_schema.sql \
  postgresql/02_referentiels.sql \
  postgresql/03_seed_data.sql \
  postgresql/04_verification_relations.sql \
  postgresql/05_requetes_metier_1.3.sql \
  postgresql/06_transactions.sql \
  postgresql/07_scenarios_recette.sql \
  postgresql/10_roles_permissions.sql \
  postgresql/11_staging_qualite.sql \
  postgresql/12_performance_index.sql
do
  echo ">>> Exécution de $f"
  docker exec -i neolis-postgres-1 psql -U "$PG_SUPERUSER" -d neolis_dev -v ON_ERROR_STOP=1 < "$f"
done
```
*(Les scripts complémentaires `postgresql/08_scenarios_echec.sql` et `postgresql/09_concurrence.sql` permettent de rejouer les tests de rejet `ROLLBACK` et de verrouillage concurrent `FOR UPDATE` ; `postgresql/13_suppressions_metier.sql` démontre les 5 stratégies de suppression métier sur `neolis_restore`).*

### Étape 4 : Génération, import des données et contrôle d'accès MongoDB (`neolis_dev`)
```bash
# 1. Générer de manière déterministe (SEED=42) les 1 500 événements de navigation, 200 audits et 4 stagings
python3 scripts/generate_mongo_data.py

# 2. Importer les fichiers JSONL dans neolis_dev et convertir les dates en BSON Date
./mongodb/import_recette.sh

# 3. Appliquer les rôles RBAC MongoDB (journal journaux_audit en mode Append-Only)
docker exec -i neolis-mongo-1 mongosh -u "$MONGO_ROOT_USER" -p "$MONGO_ROOT_PASSWORD" --authenticationDatabase admin < mongodb/01_roles_permissions_mongo.js

# 4. Exécuter le recueil consolidé des requêtes MQL (4.1, 4.2 & staging) et l'indexation bonus (50 000 docs)
docker exec -i neolis-mongo-1 mongosh -u mongo_admin -p "$MONGO_ROLE_ADMIN_PASSWORD" --authenticationDatabase neolis_dev < mongodb/requetes_mql.js
docker exec -i neolis-mongo-1 mongosh -u mongo_admin -p "$MONGO_ROLE_ADMIN_PASSWORD" --authenticationDatabase neolis_dev < mongodb/02_bonus_performance_mongo.js
```

---

## 4. Exploitation, Réconciliation, Sauvegardes 3-2-1 et PRA

### Contrôle croisé PostgreSQL / MongoDB
Vérifie la cohérence des références `reference_pg` et des montants sans altérer les soldes SQL :
```bash
./scripts/reconciliation_pg_mongo.sh
```

### Sauvegardes externes (Principe 3-2-1)
```bash
./scripts/backup_postgres.sh   # Génère .dump + empreinte .sha256 dans sauvegardes/ et copie_externe/
./scripts/backup_mongo.sh      # Génère l'archive mongodump (6 collections, 51 719 documents)
```

### Restauration sur cible isolée (`neolis_restore`) et simulation d'incident PRA
La procédure pas à pas est documentée dans `restauration/README_restauration.md` :
```bash
./scripts/restore_postgres.sh      # Restaure PostgreSQL et exécute les contrôles + virement témoin
./scripts/restore_mongo.sh         # Restaure MongoDB et compare les volumes des 6 collections
./scripts/simulation_incident_5_2.sh  # Simule un sinistre sur neolis_restore et mesure le RTO réel (8s)
```

---

## 5. Arborescence Complète et Rôle de Chaque Fichier

### Racine & Infrastructure Docker
- `compose.yaml` : Déploiement des conteneurs `neolis-postgres-1` (port `5434`) et `neolis-mongo-1` (port `27018`).
- `.env.example` : Modèle des variables d'environnement sans aucun mot de passe réel.
- `requirements.txt` : Dépendances Python du projet (`psycopg`, `pymongo`, `Faker`, `Pillow`, `markdown`, `weasyprint`).
- `docker/init/postgres/00_init_envs.sh` & `docker/init/mongo/00_init_envs.sh` : Initialisation et isolation logique des 4 bases (`DEV`, `QUALIF`, `PRÉPROD`, `PROD`).

### Schémas d'Architecture et Modélisation (`schemas/`)
- `schemas/MCD_banque_neolis.png` & `schemas/mcd_banque_neolis.drawio` : Modèle Conceptuel de Données (10 entités, cardinalités).
- `schemas/MLD_banque_neolis.png` : Modèle Logique de Données définitif (clés primaires soulignées, clés étrangères `#`).
- `schemas/architecture_environnements.png` : Architecture technique du laboratoire Docker (2 conteneurs, 8 bases logiques).
- `schemas/architecture_cible_8_conteneurs.png` : Architecture cible entreprise (8 conteneurs isolés physiquement et logiquement, zéro SPOF).
- `schemas/flux_virement_transactionnel.png` : Cinématique ACID d'un virement (`COMMIT`, `ROLLBACK`, `FOR UPDATE`).
- `schemas/flux_pg_mongo.png` : Flux hybride post-COMMIT et réconciliation entre PostgreSQL et MongoDB.

### Scripts PostgreSQL (`postgresql/`)
- `01_schema.sql` : Création des 10 tables, 116 contraintes (`PK`, `FK RESTRICT`, `UNIQUE`, `CHECK`), 2 vues (`v_service_clients`, `v_audit_operations`) et 1 fonction (`total_virements_emis`).
- `02_referentiels.sql` : Peuplement des agences et référentiels métiers.
- `03_seed_data.sql` : Peuplement complet de recette (`122` clients, `182` comptes, `501` virements, `50` chèques).
- `04_verification_relations.sql` : Tests unitaires d'intégrité référentielle et de contraintes.
- `05_requetes_metier_1.3.sql` : Requêtes de consultation clients, comptes joints, chèques et audits.
- `06_transactions.sql` : Procédure stockée `executer_virement` (idempotence, verrous ordonnés `FOR UPDATE`, double écriture).
- `07_scenarios_recette.sql` : Scénarios nominaux de virements validés et contrôle d'idempotence.
- `08_scenarios_echec.sql` : Tests de rejet et `ROLLBACK` (solde insuffisant, échec intermédiaire, compte bloqué, destination inexistante).
- `09_concurrence.sql` : Simulation de deux virements concurrents sur un même solde.
- `10_roles_permissions.sql` : Création des 6 rôles PostgreSQL et application du principe du moindre privilège.
- `11_staging_qualite.sql` : Zone de quarantaine (`schema staging`) filtrant les lignes défectueuses avant écriture financière.
- `12_performance_index.sql` : Benchmark `EXPLAIN (ANALYZE, BUFFERS)` avant/après index sur 50 000 lignes.
- `13_suppressions_metier.sql` : Mise en œuvre des 5 stratégies de suppression métier et de la contrepassation.

### Scripts et Données MongoDB (`mongodb/`)
- `donnees_recette/*.jsonl` : Fichiers JSONL (`evenements_navigation.jsonl` [1 500 docs], `historiques_operations.jsonl`, `evenements_cheques.jsonl`, `journaux_audit.jsonl` [200 docs], `staging_evenements_defauts.jsonl` [4 docs]).
- `import_recette.sh` : Import reproductible dans `neolis_dev` et typage des dates en `BSON Date`.
- `01_roles_permissions_mongo.js` : Contrôle d'accès RBAC MongoDB et immuabilité de `journaux_audit`.
- `02_bonus_performance_mongo.js` : Expérimentation bonus d'indexation sur 50 000 documents (`COLLSCAN` vs `IXSCAN`).
- `03_requetes_mql_4_1.js` & `04_requetes_mql_4_2.js` : Requêtes MQL d'investigation, projections, traçabilité croisée et détection d'alerte ($\ge 5$ refus en 10 min).
- `requetes_mql.js` : Fichier consolidé regroupant et commentant l'ensemble des requêtes MQL du projet.

### Automatisation, Sauvegardes, Recette et Livrables Finaux
- `scripts/` : Scripts d'exploitation (`backup_postgres.sh`, `backup_mongo.sh`, `restore_postgres.sh`, `restore_mongo.sh`, `simulation_incident_5_2.sh`, `reconciliation_pg_mongo.sh`, `test_isolation.sh`, `init_pg_passwords.sh`) et générateurs (`generate_seed_data.py`, `generate_mongo_data.py`, `generate_mld.py`, `generate_schemas.py`, `generate_arch_8_conteneurs.py`).
- `sauvegardes/` & `restauration/` : Archives sauvegardées (`pg_dump` + SHA-256, `mongodump`), Runbook PRA (`restauration/README_restauration.md`) et journaux d'exécution (`restauration/scripts_et_controles/`).
- `tests/` : Matrice officielle des 20 scénarios de recette (`tests/scenarios_recette.md`) et journaux de résultats (`tests/resultats/`).
- `captures/` : 99 preuves visuelles numérotées et documentées dans `captures/INDEX.md`.
- `docs/` : Journaux de bord, synthèses techniques par partie et matrices d'habilitations.
- `rapport/Rapport_Projet_Banque_Neolis.pdf` : Rapport final détaillé avec schémas et captures commentées.
- `video/Presentation_Banque_Neolis.mp4` : Vidéo de démonstration et de restitution orale (20 minutes maximum).
