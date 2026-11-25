#!/usr/bin/env bash
set -euo pipefail

# Charge les secrets depuis le fichier .env (non versionne)
set -a
source .env
set +a

# Applique les mots de passe aux roles metiers PostgreSQL
docker exec -i neolis-postgres-1 psql -U "$PG_SUPERUSER" -d neolis_dev <<SQL
ALTER ROLE role_admin_labo WITH PASSWORD '$PG_ROLE_ADMIN_LABO_PASSWORD';
ALTER ROLE role_service_client WITH PASSWORD '$PG_ROLE_SERVICE_CLIENT_PASSWORD';
ALTER ROLE role_operateur WITH PASSWORD '$PG_ROLE_OPERATEUR_PASSWORD';
ALTER ROLE role_auditeur WITH PASSWORD '$PG_ROLE_AUDITEUR_PASSWORD';
ALTER ROLE role_dev WITH PASSWORD '$PG_ROLE_DEV_PASSWORD';
ALTER ROLE role_stagiaire WITH PASSWORD '$PG_ROLE_STAGIAIRE_PASSWORD';
SQL

echo "Mots de passe des roles metiers appliques avec succes."
