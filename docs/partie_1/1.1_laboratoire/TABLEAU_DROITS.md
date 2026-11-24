# Tableau des bases, comptes et droits - Partie 1.1

| Environnement | Base PostgreSQL | Base MongoDB | Compte | Droits principaux | Accès aux autres environnements |
|---|---|---|---|---|---|
| DEV | `neolis_dev` | `neolis_dev` | `adm_dev` | Propriétaire PG, `dbOwner` Mongo | Refusé sur les 3 autres bases, PG et Mongo (testé) |
| QUALIF | `neolis_qualif` | `neolis_qualif` | `adm_qualif` | Propriétaire PG, `dbOwner` Mongo | Refusé sur les 3 autres bases, PG et Mongo (testé) |
| PRÉPROD | `neolis_preprod` | `neolis_preprod` | `adm_preprod` | Propriétaire PG, `dbOwner` Mongo | Refusé sur les 3 autres bases, PG et Mongo (testé) |
| PROD | `neolis_prod` | `neolis_prod` | `adm_prod` | Propriétaire PG, `dbOwner` Mongo | Refusé sur les 3 autres bases, PG et Mongo (testé) |
| Administration | toutes | toutes | `postgre_root`, root MongoDB | Superuser / root | Réservé à l'initialisation |

## Résultat des tests d'isolation

Matrice complète 4×4 sur PostgreSQL et sur MongoDB : 32 tests, 32 conformes.

- Script : `scripts/test_isolation.sh`
- Log : `tests/resultats/` (fichier `SEC-201_isolation_<date>.log`)

Les comptes `adm_*` sont des comptes d'administration d'environnement.