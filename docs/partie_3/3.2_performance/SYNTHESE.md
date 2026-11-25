# Synthèse – Partie 3.2 : Indexation, performance et rapprochement

## 1. Benchmark d'indexation PostgreSQL (50 000 lignes)

| Requête testée | Plan d'exécution | Coût estimé | Temps réel | Blocs lus (`Buffers`) | Interprétation |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Sans index** (`code_client = 'CLIENT-42'`) | `Seq Scan` | `0.00..1042.00` | **5.268 ms** | `417` | Lecture intégrale des 417 blocs de la table pour 50 lignes retournées. |
| **Avec index B-tree** (`code_client = 'CLIENT-42'`) | `Bitmap Index Scan` + `Bitmap Heap Scan` | `4.68..148.45` | **0.132 ms** | `52` (`50 hit + 2 read`) | Coût divisé par 7 et blocs lus divisés par 8 (~40x plus rapide sur ce jeu en cache). |
| **Sélection large** (`statut = 'valide'`, 99 %) | `Seq Scan` *(index ignoré)* | `0.00..1455.00` | **15.385 ms** | `830` | Malgré `idx_sim_statut`, l'optimiseur ignore l'index car lire 49 500 lignes via index coûterait plus cher qu'un parcours séquentiel. |

*Note de prudence : Les gains mesurés dépendent de la sélectivité de la requête et du cache mémoire (buffers) ; un index accélère les recherches ciblées mais ralentit les écritures (`INSERT`/`UPDATE`) et reste inutile lorsque la majorité de la table est lue.*

## 2. Rapprochement inter-moteurs (PostgreSQL vs MongoDB)
- **Mécanisme** : Le script `scripts/reconciliation_pg_mongo.sh` confronte les documents `virement_valide` de MongoDB à la table `VIREMENT` de PostgreSQL (unique source de vérité financière).
- **Anomalies détectées** :
  1. `VIR-FAUX-999` : document présent dans MongoDB mais absent de PostgreSQL $\rightarrow$ **Mise en quarantaine** et alerte.
  2. `VIR-EMMA-SAMI-001` : statut divergent (`refuse` dans MongoDB vs `valide` dans PostgreSQL) $\rightarrow$ **Relecture depuis PostgreSQL** pour corriger le journal documentaire.
- **Règle d'or** : Aucune écriture comptable PostgreSQL n'est jamais modifiée sur la seule base d'un document MongoDB.

## 3. Bonus MongoDB : Indexation sur 50 000 documents (`simulation_events_bonus`)

| Opération (`id_client = "CLIENT-42"`) | Plan d'exécution | Documents examinés | Documents retournés | Temps réel |
| :--- | :--- | :--- | :--- | :--- |
| **Recherche sans index** | `COLLSCAN` | 50 000 | 50 | **31 ms** |
| **Recherche avec index `{ id_client: 1 }`** | `FETCH -> IXSCAN` | 50 | 50 | **5 ms** |

L'indexation divise par 1 000 le nombre de documents parcourus et réduit le temps d'exécution de **31 ms à 5 ms** (~6,2x plus rapide).
