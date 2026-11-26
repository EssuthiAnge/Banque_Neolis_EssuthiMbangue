# Synthèse – Partie 4.1 : Collections MongoDB et requêtes MQL

## 1. Correspondance MongoDB Compass / `mongosh`
Sur la collection `evenements_navigation` :
- **Filter** (`{ id_client: "CLT-9998", type_evenement: "consultation_compte" }`) : sélectionne les documents correspondant aux critères.
- **Project** (`{ _id: 0, id_evenement: 1, session: 1, date_evenement: 1, "contexte.compte_masque": 1 }`) : `1` inclut le champ dans le résultat, `0` l'exclut (obligatoire pour masquer `_id` lorsqu'on utilise des inclusions `1`).
- **Sort** (`{ date_evenement: -1 }`) : trie les événements du plus récent (`-1`) au plus ancien (`1`).
- **Limit** (`5`) : restreint le nombre maximal de documents renvoyés.

## 2. Différences entre JSON texte et documents BSON stockés
- **JSON (JavaScript Object Notation)** est un format texte lisible par l'humain, limité à des types simples (chaînes de caractères, nombres génériques, booléens, tableaux, objets). Dans un fichier `.jsonl`, une date est stockée comme une simple chaîne de texte (`"2026-11-26T10:00:00Z"`).
- **BSON (Binary JSON)** est le format binaire interne utilisé par MongoDB pour stocker et indexer les documents. Il ajoute des types riches indispensables au domaine bancaire et à l'audit : `ObjectId` (identifiant unique horodaté), `Date` / `ISODate` (entier 64 bits permettant des comparaisons chronologiques exactes), `Decimal128` (précision monétaire) et `Int32`/`Int64`.

## 3. Stratégie de gestion et d'interrogation des dates
Lors de l'importation depuis un fichier texte JSONL (`mongoimport`), les dates ISO sont converties explicitement en objets `BSON Date` (`new Date(...)`). Cela garantit que les opérateurs de plage (`$gte`, `$lte`) effectuent de véritables comparaisons temporelles (en temps UTC) plutôt qu'un tri alphabétique risqué sur des chaînes de caractères.
