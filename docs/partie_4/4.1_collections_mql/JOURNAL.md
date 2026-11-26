# Journal de bord – Partie 4.1 : Collections MongoDB et requêtes MQL

- Création des fichiers sources de recette JSONL (`mongodb/donnees_recette/evenements_navigation.jsonl`, `historiques_operations.jsonl`, `evenements_cheques.jsonl`) alignés avec les clients et virements PostgreSQL.
- Importation via `mongoimport` dans `neolis_dev`, conversion des dates ISO en objets `BSON Date` et vérification des volumes (`5`, `2`, `2`).
- Création et exécution du script `mongodb/03_requetes_mql_4_1.js` couvrant les 7 opérations MQL obligatoires (insertion, filtres combinés, projection `1`/`0`, recherche par tag et champ imbriqué, modification temporaire + rétablissement, et suppression contrôlée via `deleteOne`).
- Démonstration graphique dans MongoDB Compass (`Filter`, `Project`, `Sort`, `Limit`) et correspondance `mongosh`.
- Archivage des preuves dans `captures/4.1_00` à `captures/4.1_11`.
