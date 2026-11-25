# Journal de bord – Partie 3.2 : Indexation, performance et rapprochement

- Création et exécution du benchmark PostgreSQL sur 50 000 lignes isolées (`postgresql/12_performance_index.sql`).
- Mesure des plans `EXPLAIN (ANALYZE, BUFFERS)` avant index (`Seq Scan`), après index B-tree (`Bitmap Heap Scan`) et sur requête peu sélective à 99 % (`Seq Scan` malgré index).
- Création et exécution du script de réconciliation inter-moteurs PostgreSQL / MongoDB (`scripts/reconciliation_pg_mongo.sh`) détectant 2 anomalies volontaires.
- Réalisation du bonus MongoDB (`mongodb/02_bonus_performance_mongo.js`) : génération de 50 000 documents dans `simulation_events_bonus` et comparaison `COLLSCAN` vs `IXSCAN`.
- Archivage des captures dans `captures/3.2_01` à `captures/3.2_07`.
