#!/bin/bash

# Arrêter le script en cas d'erreur ou de variable non définie.
set -euo pipefail


# Fonction permettant de créer un environnement MongoDB.
create_environment() {

    # Récupération des arguments transmis à la fonction.
    local environment="$1"
    local password="$2"

    # Construction du nom de la base et de l'utilisateur.
    local database="neolis_${environment}"
    local role="adm_${environment}"

    echo "Création de l'environnement ${environment}..."

    # Connexion à MongoDB avec le compte administrateur root.
    mongosh \
        --quiet \
        --username "$MONGO_INITDB_ROOT_USERNAME" \
        --password "$MONGO_INITDB_ROOT_PASSWORD" \
        --authenticationDatabase admin <<JS

// Sélection de la base correspondant à l'environnement.
const database = db.getSiblingDB("${database}");

// Création de l'utilisateur administrateur de cette base.
database.createUser({
    user: "${role}",
    pwd: "${password}",
    roles: [
        { role: "dbOwner", db: "${database}" }
    ]
});

// Création des quatre collections.
database.createCollection("evenements_navigation");
database.createCollection("historiques_operations");
database.createCollection("evenements_cheques");
database.createCollection("journaux_audit");

JS

    echo "Environnement ${environment} créé avec succès."
}


# Création des quatre environnements.
create_environment "dev" "$MONGO_ADM_DEV_PASSWORD"
create_environment "qualif" "$MONGO_ADM_QUALIF_PASSWORD"
create_environment "preprod" "$MONGO_ADM_PREPROD_PASSWORD"
create_environment "prod" "$MONGO_ADM_PROD_PASSWORD"


echo "=========================================="
echo " INITIALISATION MONGODB TERMINEE "
echo "=========================================="
