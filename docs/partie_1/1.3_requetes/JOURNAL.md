# Journal de bord – Partie 1.3 : Requêtes, vues et informations métier

- Création et exécution de `postgresql/05_requetes_metier_1.3.sql` sur `neolis_dev`.
- Ajout versionné et idempotent de la colonne `canal_initiation` sur `VIREMENT` (`ALTER TABLE`) suivi d'une ventilation métier (`UPDATE`).
- Création de la vue `v_support_tickets` en complément de `v_service_clients`, `v_audit_operations` et de la fonction PL/pgSQL `total_virements_emis`.
- Exécution et vérification des 10 requêtes métier imposées (`R1` à `R10`) ; résultats archivés dans `tests/resultats/1.3_resultats_requetes.txt`.
- Preuve d'intégrité financière : exécution de la requête de vérification croisée (0 ligne retournée), capture sauvegardée dans `captures/1.3_04_verification_croisee.png`.
