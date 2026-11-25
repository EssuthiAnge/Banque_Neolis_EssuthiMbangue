# Synthèse – Partie 3.1 : Administration, habilitations et moindre privilège

## 1. Permissions qui auraient empêché l'incident initial
L'incident initial (suppression accidentelle hors périmètre par un stagiaire) résultait d'un accès trop permissif et d'un partage de privilèges élevés. Quatre barrières techniques empêchent désormais toute récidive :
1. **Cloisonnement réseau/base (`REVOKE CONNECT ... FROM PUBLIC`)** : aucun compte n'accède par défaut aux bases `QUALIF`, `PRÉPROD` ou `PROD` sans autorisation explicite.
2. **Absence de statut propriétaire (`OWNER`) et de privilèges DDL (`DROP`, `TRUNCATE`, `ALTER`)** : seul l'administrateur propriétaire détient le droit de supprimer ou modifier la structure des tables.
3. **Suppression des privilèges destructeurs (`DELETE`, `UPDATE`) sur les profils juniors** : `role_stagiaire` dispose uniquement de `SELECT` et d'un `INSERT` ciblé sur `DEV`.
4. **Séparation des comptes d'administration** : abandon de l'usage quotidien d'un `SUPERUSER` au profit de comptes métiers distincts dont les secrets sont isolés dans `.env`.

## 2. Sécurisation des opérations métiers et documentaires
- **PostgreSQL** : `role_operateur` ne possède aucun droit d'écriture directe sur `COMPTE`, `VIREMENT` ou `MOUVEMENT` ; il passe obligatoirement par la procédure `executer_virement` définie en `SECURITY DEFINER`.
- **MongoDB** : `mongo_app` utilise le rôle personnalisé `role_ecriture_audit_seule` (`find` et `insert` uniquement). Toute tentative de réécriture (`updateOne`) ou d'effacement d'un document dans `journaux_audit` est rejetée par le moteur, garantissant l'intégrité des traces d'audit.

## 3. Livrables associés
- Scripts : `postgresql/10_roles_permissions.sql`, `scripts/init_pg_passwords.sh`, `mongodb/roles_permissions_mongo.js`.
- Documentation : `docs/partie_3/3.1_securite/MATRICE_HABILITATIONS.md`.
- Preuves visuelles : `captures/3.1_01` à `3.1_07`.
