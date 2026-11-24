# Journal de bord – Partie 1.2 : Modélisation MCD/MLD et reconstruction PostgreSQL

## 1. Travail réalisé
- **Conception Merise (MCD → MLD) :**
  - Schéma source : `schemas/mcd_banque_neolis.drawio` et export `schemas/MCD_banque_neolis.png`.
  - MLD relationnel documenté : `docs/partie_1/1.2_modelisation/mld_banque_neolis.md`.
  - Justifications métier clés :
    1. *Comptes joints :* Modélisés par la table associative `TITULARITE(id_client, id_compte)` portant les attributs `titulaire_principal`, `droit_consultation` et `droit_operation`, permettant de distinguer les co-titulaires et leurs habilitations.
    2. *Distinction Virement / Chèque / Mouvement :* `VIREMENT` et `CHEQUE` représentent les ordres/remises métier avec leurs cycles de vie et motifs d'échec propres, tandis que `MOUVEMENT` constitue le grand livre comptable unifié (`debit`/`credit`) soumis à une contrainte d'exclusion (`id_virement` XOR `id_cheque`).
- **Implémentation PostgreSQL :**
  - `postgresql/01_schema.sql` : 10 tables, contraintes `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE`, `CHECK`, 2 vues métier (`v_service_clients`, `v_audit_operations`) et 1 fonction PL/pgSQL (`total_virements_emis`).
  - `postgresql/02_referentiels.sql` et `docs/partie_1/1.2_modelisation/contraintes_et_referentiels.md` : données de référence (`AGENCE`), index sur clés étrangères et documentation complète des contraintes.
  - `scripts/generate_seed_data.py` → `postgresql/03_seed_data.sql` : génération reproductible avec graine fixe `SEED = 42`.

## 2. Comptage officiel des lignes dans `neolis_dev` (`SEED = 42`)

| Table | Nombre de lignes |
| :--- | :---: |
| `AGENCE` | 5 |
| `CLIENT` | 120 |
| `COMPTE` | 180 |
| `TITULARITE` | 215 |
| `HISTORIQUE_STATUT` | 15 |
| `BENEFICIAIRE` | 80 |
| `VIREMENT` | 500 |
| `CHEQUE` | 50 |
| `MOUVEMENT` | 620 |
| `TICKET_SUPPORT` | 30 |

## 3. Tables vs Vues vs Vues matérialisées (Synthèse théorique)
- **Table :** Stocke physiquement les données sur disque avec index et contraintes d'intégrité (`COMPTE`, `MOUVEMENT`).
- **Vue (`VIEW`) :** Requête SQL enregistrée sans stockage propre ; toujours à jour en temps réel mais recalculée à chaque lecture (`v_service_clients`, `v_audit_operations`).
- **Vue matérialisée (`MATERIALIZED VIEW`) :** Stocke physiquement le résultat d'une requête complexe pour accélérer les tableaux de bord décisionnels, au prix d'un rafraîchissement explicite (`REFRESH MATERIALIZED VIEW`).
