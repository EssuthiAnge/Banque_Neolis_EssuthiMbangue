# Journal de bord – Partie 5.1 : Sauvegardes, exportations et restauration

- Mise en place des scripts de sauvegarde logique PostgreSQL (`scripts/backup_postgres.sh`, format `-Fc` avec empreinte `sha256sum`) et MongoDB (`scripts/backup_mongo.sh`, `mongodump` BSON).
- Extraction hors des conteneurs Docker vers `sauvegardes/postgresql/` et `sauvegardes/mongodb/`, puis réplication externe structurée dans `sauvegardes/copie_externe/postgresql/` et `sauvegardes/copie_externe/mongodb/` (plan 3-2-1).
- Exécution des restaurations vers la base isolée `neolis_restore` (`scripts/restore_postgres.sh` et `scripts/restore_mongo.sh`).
- Vérification des volumes, des 116 contraintes PostgreSQL, exécution d'un virement témoin (`VIR-RESTORE-TEST-01`) et de deux requêtes de contrôle MongoDB.
- Archivage des journaux d'exécution dans `restauration/scripts_et_controles/`.
