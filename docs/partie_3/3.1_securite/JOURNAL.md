# Journal de bord – Partie 3.1 : Rôles, privilèges et habilitations

- Ajout des variables de secrets des rôles métiers PostgreSQL et MongoDB dans `.env` (génération aléatoire via `openssl rand -hex 16`) et `.env.example` (`CHANGE_ME`).
- Création du script `postgresql/10_roles_permissions.sql` : définition des 6 profils, verrouillage des 4 bases (`REVOKE CONNECT ... FROM PUBLIC`), attribution des droits selon le moindre privilège, démonstration `GRANT`/`REVOKE` et audit via `information_schema.role_table_grants`.
- Création du script `scripts/init_pg_passwords.sh` pour injecter les mots de passe depuis `.env` sans les exposer dans les scripts SQL.
- Tests de connexion et de refus dans DBeaver avec `role_stagiaire` : `SELECT` autorisé, `UPDATE` et `DROP` refusés sur `neolis_dev`, connexion refusée sur `neolis_preprod`.
- Création et exécution du script `mongodb/roles_permissions_mongo.js` avec le rôle personnalisé `role_ecriture_audit_seule` (immuabilité des journaux d'audit).
- Tests de refus MongoDB : blocage d'insertion pour `mongo_stagiaire` et blocage de modification (`updateOne`) sur `journaux_audit` pour `mongo_app`.
- Rédaction de `MATRICE_HABILITATIONS.md`, `JOURNAL.md` et `SYNTHESE.md`, puis archivage des captures dans `captures/3.1_01` à `3.1_07`.
