# Journal de bord – Partie 2.1 : Virements transactionnels et concurrence

- Création de la procédure stockée `executer_virement` (`postgresql/06_transactions.sql`) avec validation métier, idempotence et verrouillage ordonné `FOR UPDATE`.
- Exécution et validation du scénario de réussite Emma Laurent / Sami Bensaïd (`postgresql/07_scenarios_recette.sql`).
- Exécution et validation des scénarios de refus et d'atomicité (`postgresql/08_scenarios_echec.sql`) : double demande, solde insuffisant et échec intermédiaire avec `ROLLBACK`.
- Exécution du protocole de concurrence sur deux sessions DBeaver indépendantes (`postgresql/09_concurrence.sql`, PIDs 75590 et 75599).
- Archivage des preuves visuelles dans `captures/2.1_01` à `captures/2.1_17`.
