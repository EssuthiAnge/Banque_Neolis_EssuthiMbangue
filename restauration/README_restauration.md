# Runbook & Plan de Reprise d'Activité (PRA) – Banque NÉOLIS

## 1. Contexte, responsabilités et perte historique
- **Contexte** : À la suite de la suppression initiale survenue avant la mise en place des sauvegardes, un dispositif complet de sauvegarde externe (principe 3-2-1) et de reprise reproductible a été instauré.
- **Perte historique irréversible** : Les données d'origine effacées avant la création des sauvegardes ne peuvent pas être reconstituées. Les sauvegardes actuelles protègent le système reconstruit.
- **Responsabilités** : L'administrateur d'exploitation déclenche la reprise ; l'auditeur valide l'intégrité post-restauration avant la réouverture du service.

## 2. Prérequis et emplacement des artefacts
- **Prérequis techniques** : Docker Engine, Docker Compose, fichier `.env` configuré à la racine (sans secrets versionnés) et scripts exécutables dans `scripts/`.
- **Artefacts locaux sur l'hôte** : `sauvegardes/postgresql/*.dump` (avec empreinte `.sha256`) et `sauvegardes/mongodb/neolis_dev_*/`.
- **Artefacts externes indépendants (Copie 2)** : `sauvegardes/copie_externe/postgresql/` et `sauvegardes/copie_externe/mongodb/`.
- **Journaux d'exécution** : `restauration/scripts_et_controles/`.

## 3. Procédure de reprise étape par étape (Reproductible par un tiers)
1. **Identifier et isoler la cible** : Vérifier que la base cible appartient au périmètre du laboratoire (`neolis_restore`).
2. **Contrôler la sauvegarde indépendante** : Vérifier la présence, la date et l'empreinte SHA-256 (`sha256sum -c sauvegardes/copie_externe/postgresql/<fichier>.dump.sha256`).
3. **Sécuriser les accès** : Charger les identifiants depuis `.env` (`set -a; source .env; set +a`) sans les afficher dans les journaux.
4. **Restaurer PostgreSQL** : Exécuter `./scripts/restore_postgres.sh sauvegardes/copie_externe/postgresql/<fichier>.dump`.
5. **Restaurer MongoDB** : Exécuter `./scripts/restore_mongo.sh sauvegardes/copie_externe/mongodb/<dossier>`.
6. **Exécuter les validations** : Contrôler le nombre de lignes (`CLIENT`, `COMPTE`, `VIREMENT`, `MOUVEMENT`), les 116 contraintes actives, la vue `v_audit_operations`, un virement témoin et les volumes des 6 collections MongoDB.
7. **Mesurer le RTO réel** : Comparer la durée observée (**8 secondes** lors de l'exercice PRA) au RTO cible de **2 heures (7 200 s)**.
8. **Difficultés rencontrées et mesures correctives** : Lors du premier essai, la suppression de la base cible a été bloquée par une session client ouverte (DBeaver). Ajout de l'option `DROP DATABASE ... WITH (FORCE)` dans `restore_postgres.sh` pour garantir une reprise autonome.

## 4. Stratégies de suppression métier (Prévention des pertes)

| Type d'objet métier | Stratégie retenue | Justification et mécanisme technique |
| :--- | :--- | :--- |
| **Brouillon de bénéficiaire** | Suppression physique (`DELETE`) | Autorisée uniquement avant utilisation dans un virement. |
| **Client sans aucun lien** | Suppression physique (`DELETE`) | Autorisée uniquement si 0 compte et 0 opération liés (contraint par clés étrangères `RESTRICT`). |
| **Compte clôturé** | Désactivation logique (`UPDATE`) | Passage à `statut = 'clos'` ; conservation obligatoire pour la traçabilité bancaire. |
| **Écriture financière validée** | Interdiction de suppression + Contrepassation | `DELETE` refusé sur `MOUVEMENT`/`VIREMENT` ; toute correction passe par une opération inverse traçable. |
| **Événement d'audit** | Journal immuable (Append-Only) | Suppression interdite sur `HISTORIQUE_STATUT` (PostgreSQL) et `journaux_audit` (MongoDB). |
