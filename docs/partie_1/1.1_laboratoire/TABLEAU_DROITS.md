# Tableau des bases, comptes et droits - Partie 1.1

| Environnement | Base PostgreSQL | Base MongoDB | Compte | Droits principaux | Accès aux autres environnements |
|---|---|---|---|---|---|
| DEV | `neolis_dev` | `neolis_dev` | `adm_dev` | Propriétaire PG, `dbOwner` Mongo | Refusé (testé) |
| QUALIF | `neolis_qualif` | `neolis_qualif` | `adm_qualif` | Propriétaire PG, `dbOwner` Mongo | Refusé (testé) |
| PRÉPROD | `neolis_preprod` | `neolis_preprod` | `adm_preprod` | Propriétaire PG, `dbOwner` Mongo | Refusé sur PG (testé sur les bases système), non testé sur Mongo |
| PROD | `neolis_prod` | `neolis_prod` | `adm_prod` | Propriétaire PG, `dbOwner` Mongo | Refusé (testé) |
| Administration | toutes | toutes | `postgre_root`, root MongoDB | Superuser / root | Réservé à l'initialisation |

Les comptes `adm_*` sont des comptes d'administration d'environnement. Les profils métier (stagiaire, support, auditeur, opérateur) seront créés en partie 3.1.
