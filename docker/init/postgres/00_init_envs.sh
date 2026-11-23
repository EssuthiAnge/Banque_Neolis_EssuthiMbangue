#!/bin/bash

# Arrêter le script en cas d'erreur ou de variable non définie.
set -euo pipefail


# Fonction permettant de créer un environnement PostgreSQL.
create_environment() {

    # Récupération des arguments transmis à la fonction.
    local environment="$1"
    local password="$2"

    # Construction automatique du nom du rôle et de la base.
    local role="adm_${environment}"
    local database="neolis_${environment}"

    echo "Création de l'environnement ${environment}..."

    # Connexion à PostgreSQL avec le compte administrateur initial.
    psql \
        -v ON_ERROR_STOP=1 \
        -U "$POSTGRES_USER" \
        -d postgres \
        -v admin_role="$role" \
        -v admin_password="$password" \
        -v db_name="$database" <<'SQL'

-- Création de l'utilisateur administrateur de l'environnement.
CREATE ROLE :"admin_role"
    WITH LOGIN
    PASSWORD :'admin_password'
    NOSUPERUSER
    NOCREATEDB
    NOCREATEROLE
    NOREPLICATION;

-- Création de la base et attribution de sa propriété à l'utilisateur.
CREATE DATABASE :"db_name"
    OWNER :"admin_role";

-- Suppression des privilèges accordés par défaut à tous les utilisateurs.
REVOKE ALL PRIVILEGES
    ON DATABASE :"db_name"
    FROM PUBLIC;

-- Autorisation explicite de connexion pour l'administrateur de la base.
GRANT CONNECT
    ON DATABASE :"db_name"
    TO :"admin_role";

SQL

    echo "Environnement ${environment} créé avec succès."
}


# Création des quatre environnements.
create_environment "dev" "$PG_ADM_DEV_PASSWORD"
create_environment "qualif" "$PG_ADM_QUALIF_PASSWORD"
create_environment "preprod" "$PG_ADM_PREPROD_PASSWORD"
create_environment "prod" "$PG_ADM_PROD_PASSWORD"


echo "=========================================="
echo " INITIALISATION POSTGRESQL TERMINEE "
echo "=========================================="

# Durcissement : les bases systeme ne sont plus ouvertes a tous.
psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d postgres <<'SQL'
REVOKE ALL ON DATABASE postgres FROM PUBLIC;
REVOKE ALL ON DATABASE template1 FROM PUBLIC;
SQL
