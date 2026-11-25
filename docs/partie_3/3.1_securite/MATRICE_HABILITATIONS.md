# Matrice des Habilitations – Banque NÉOLIS (Partie 3.1)

## 1. PostgreSQL (Environnements DEV, QUALIF, PRÉPROD, PROD)

| Profil | `neolis_dev` | `neolis_qualif` | `neolis_preprod` | `neolis_prod` | Droits effectifs et restrictions |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Admin Labo** (`role_admin_labo`) | `ALL PRIVILEGES` | ❌ | ❌ | ❌ | Administration contrôlée sur DEV (`CREATEDB`, `CREATEROLE`), sans `SUPERUSER`. |
| **Service Clients** (`role_service_client`) | `SELECT`, `UPDATE` ciblé | ❌ | ❌ | ❌ | Lecture fiches/opérations, mise à jour limitée (`CLIENT`, `BENEFICIAIRE`), **zéro `DELETE`**. |
| **Opérateur** (`role_operateur`) | `SELECT`, `EXECUTE` | ❌ | ❌ | ❌ | Exécution de `executer_virement` (`SECURITY DEFINER`), **aucun `UPDATE`/`INSERT` direct** sur les soldes. |
| **Auditeur** (`role_auditeur`) | `SELECT` (Audit) | ❌ | ❌ | ❌ | Lecture seule sur `v_audit_operations`, `HISTORIQUE_STATUT`, `VIREMENT`, `MOUVEMENT`, `CHEQUE`. |
| **Développeur** (`role_dev`) | `CRUD` + `CREATE` | `CONNECT` (lecture) | ❌ | ❌ | Création et modification dans DEV, accès restreint hors DEV. |
| **Stagiaire** (`role_stagiaire`) | `SELECT`, `INSERT` limité | ❌ | ❌ | ❌ | Lecture limitée + insertion test (`CLIENT`, `BENEFICIAIRE`), **zéro `UPDATE`/`DELETE`/`DROP`**, accès refusé hors DEV. |

## 2. MongoDB (Base `neolis_dev`)

| Profil | Rôle attribué | Droits effectifs et restrictions |
| :--- | :--- | :--- |
| **Admin** (`mongo_admin`) | `dbOwner` | Administration complète de la base `neolis_dev`. |
| **Application** (`mongo_app`) | `role_ecriture_audit_seule` | `find` et `insert` uniquement sur `evenements_navigation` et `journaux_audit` (**`update` et `delete` interdits** pour garantir l'intégrité des logs). |
| **Auditeur** (`mongo_auditeur`) | `read` | Consultation en lecture seule de toutes les collections et journaux d'audit. |
| **Stagiaire** (`mongo_stagiaire`) | `read` | Consultation en lecture seule uniquement (**aucune insertion, modification ou suppression**). |

## 3. Mesures de sécurité appliquées
- Révocation globale du privilège `CONNECT` pour `PUBLIC` sur les 4 bases PostgreSQL.
- Aucun mot de passe stocké en clair dans les scripts SQL/JS ou dans Git (injection via fichier `.env` hors dépôt).
- Démonstration explicite d'un `GRANT DELETE` suivi d'un `REVOKE DELETE` sur `role_stagiaire`.
