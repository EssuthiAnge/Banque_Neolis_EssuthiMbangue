# Synthèse – Partie 1.3 : Requêtes, vues et informations métier

## 1. Travail d'administration : `ALTER TABLE` (DDL) vs `UPDATE` (DML)
- **Besoin métier :** Tracer le canal d'initiation de chaque virement (`web`, `mobile`, `agence`).
- **Structure (`ALTER TABLE` – DDL) :** `ALTER TABLE VIREMENT ADD COLUMN IF NOT EXISTS canal_initiation...` modifie le schéma physique de manière idempotente et impose une contrainte de domaine.
- **Données (`UPDATE` – DML) :** Met à jour les valeurs des lignes existantes sans modifier la structure des colonnes.

## 2. Justification des vues et de la fonction PL/pgSQL
- **`v_service_clients` :** Centralise la jointure externe (`LEFT JOIN`) entre `CLIENT`, `TITULARITE`, `COMPTE` et `AGENCE`. Garantit que les clients sans compte restent visibles.
- **`v_support_tickets` :** Sécurise et simplifie l'accès du support en exposant uniquement les informations nécessaires au traitement des tickets et au virement associé.
- **`v_audit_operations` :** Consolide en une vue unique les mouvements issus de virements et de remises de chèques.
- **`total_virements_emis(...)` :** Centralise la règle métier de calcul du cumul des virements sortants validés sur une période donnée.

## 3. Distinction entre Solde, Mouvements et Historique documentaire
- **`COMPTE.solde` :** État financier instantané du compte (optimise la lecture rapide).
- **`MOUVEMENT` :** Grand livre comptable immuable (`debit` / `credit`) ; la somme algébrique des mouvements doit en permanence égaler `COMPTE.solde`.
- **`HISTORIQUE_STATUT` :** Piste d'audit administrative retraçant les changements d'état du compte sans impact direct sur le solde.

## 4. Preuves d'exécution
- Script SQL complet : `postgresql/05_requetes_metier_1.3.sql`
- Sortie d'exécution complète : `tests/resultats/1.3_resultats_requetes.txt`
- Capture de la vérification croisée : `captures/1.3_04_verification_croisee.png` (0 ligne retournée, prouvant l'intégrité des soldes).
