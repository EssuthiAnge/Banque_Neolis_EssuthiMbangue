# Index des captures – Projet Banque NÉOLIS

Ce document recense l'ensemble des preuves visuelles du projet, classées par partie, avec le ticket ou la règle de gestion associée.

## Partie 1.1 – Laboratoire et isolation
| Fichier | Ticket / Règle | Ce que la capture prouve |
|---|---|---|
| 1.1_01_script_init_postgres | INC-001 / RG15 | Script d'init PostgreSQL : rôle non superuser et base par environnement |
| 1.1_02_script_init_mongo | INC-001 / RG15 | Script d'init MongoDB : utilisateur dbOwner par base, 4 collections |
| 1.1_03_anomalie_postgres_restarting | Anomalie A-01 | PostgreSQL en redémarrage permanent |
| 1.1_04_diagnostic_pg_root_et_verification_postgres | Anomalie A-01 | Cause (nom pg_ interdit), correction, 4 bases créées |
| 1.1_05_verification_mongo_4_environnements | INC-001 | 4 utilisateurs et 4 collections par environnement |
| 1.1_06_mongo_show_dbs | INC-001 | 4 bases MongoDB distinctes |
| 1.1_07_compass_neolis1_connexion_27018 | RG15 | Compass : DEV vert, PROD rouge, PRÉPROD orange |
| 1.1_07_compass_neolis2_connexion_27018 | RG15 | Compass : PRÉPROD orange, QUALIF jaune |
| 1.1_09_dbeaver_4_connexions_neolis | RG15 | DBeaver : 4 connexions distinctes |
| 1.1_10_SEC-201_Test_Isolation_adm_dev | SEC-201 / RG15 | adm_dev : accès à DEV, refus PROD et QUALIF (PostgreSQL), refus PROD (MongoDB) |
| 1.1_11_SEC-201_Test_Isolation_PostgreSQL_qualif_prod | SEC-201 / RG15 | adm_qualif et adm_prod limités à leur base (PostgreSQL) |
| 1.1_12_SEC-201_Test_Isolation_MongoDB_qualif_prod | SEC-201 / RG15 | adm_qualif et adm_prod limités à leur base (MongoDB) |
| 1.1_13_test_durcissement_bases_systeme | SEC-201 / A-03 | 8 refus sur postgres et template1, accès du superuser conservé |
| 1.1_14_dbeaver_parametres_connexion_dev | INC-001 | Paramètres de la connexion neolis_dev (compte adm_dev, port 5434, mot de passe masqué) |
| 1.1_15_dbeaver_connexion_reussie | INC-001 | Test de connexion réussi, PostgreSQL 17.11 |
| 1.1_16_dbeaver_parametres_connexion_preprod | INC-001 / RG15 | Connexion neolis_preprod avec adm_preprod |
| 1.1_17_dbeaver_parametres_connexion_prod | INC-001 / RG15 | Connexion neolis_prod avec adm_prod |
| 1.1_18_dbeaver_type_connexion_development | RG15 | Choix du type de connexion Development / Test / Production |
| 1.1_19_dbeaver_types_connexion_proprietes | RG15 | Paramètres des types de connexion |
| 1.1_20_compass_nouvelle_connexion_27018 | INC-001 | Paramètres de la connexion Compass (hôte localhost, port 27018) |
| 1.1_21_rejeu_init_depuis_zero | INC-001 / A-03 | L'initialisation rejouée depuis un volume vide reproduit les 4 bases et le durcissement |
| 1.1_22_matrice_isolation_32_tests | SEC-201 / RG15 / T13 | Matrice 4×4 PostgreSQL + MongoDB : 32 PASS / 0 FAIL |

## Partie 1.2 – Modélisation MCD/MLD et Contraintes
| Fichier | Ticket / Règle | Ce que la capture prouve |
|---|---|---|
| 1.2_00_schema_sql_cree | INC-001 | Création des 10 tables dans `neolis_dev` (`01_schema.sql`) |
| 1.2_01_donnees_minimales_test | INC-001 | Insertion du jeu minimal de contrôle avant tests de contraintes |
| 1.2_02_refus_doublon_iban | RG03 | Refus d'une référence bancaire déjà utilisée (`UNIQUE`) |
| 1.2_03_refus_montant_negatif | RG05 | Refus d'un virement à montant négatif/nul (`CHECK montant > 0`) |
| 1.2_04_refus_meme_compte | RG05 | Refus d'un virement vers le même compte source et destination (`CHECK`) |
| 1.2_05_refus_fk_client_inexistant | RG02 | Refus d'une titularité vers un client inexistant (`FOREIGN KEY`) |
| 1.2_06_refus_suppression_client | RG01 | Blocage de suppression d'un client détenant un compte (`ON DELETE RESTRICT`) |
| 1.2_07_refus_statut_cheque | RG12 | Refus d'un statut de chèque non reconnu (`CHECK statut`) |
| 1.2_08_vues_creees | URG-101 | Création des vues métier (`v_service_clients`, `v_audit_operations`) et fonction PL/pgSQL |

## Partie 1.3 – Requêtes métier et Vérifications
| Fichier | Ticket / Règle | Ce que la capture prouve |
|---|---|---|
| 1.3_01_clients_sans_compte | URG-101 | `LEFT JOIN` : affiche les clients même s'ils n'ont pas de compte |
| 1.3_02_cheques_et_agences | URG-104 | Classement des agences par opérations (agrégation `GROUP BY`) |
| 1.3_03_vue_support_et_fonction | URG-105 | Vue `v_support_tickets` liant un ticket à son virement |
| 1.3_04_verification_croisee | RG06 / RG14 | Vérification que `solde = somme(mouvements)` (0 ligne retournée) |

## Partie 2.1 – Virements transactionnels et Concurrence
| Fichier | Ticket / Règle | Ce que la capture prouve |
|---|---|---|
| 2.1_00_creation_procedure | URG-102 | Création de la procédure stockée sécurisée `executer_virement` |
| 2.1_01_etat_avant_virement | URG-102 | Soldes initiaux d'Emma (1000€) et Sami (100€) |
| 2.1_02_etat_apres_virement | URG-102 | Soldes après virement : Emma (724.50€) et Sami (375.50€) |
| 2.1_03_rapprochement_virement_mouvements | URG-103 | Rapprochement du virement avec ses écritures (débit/crédit) |
| 2.1_04_statistiques_execution_virement | URG-102 | Temps d'exécution du virement (0.03s) |
| 2.1_05_test_idempotence | RG08 | Refus d'un doublon (double clic) grâce à `cle_idempotence` |
| 2.1_06_test_rollback_solde | RG07 | Échec (ROLLBACK) pour solde insuffisant, soldes inchangés |
| 2.1_07_test_rollback_intermediaire | RG06 | Échec en cours de transaction (Rollback) sans altération des soldes |
| 2.1_08_output_messages | URG-102 | Récapitulatif des messages d'erreur et de succès |
| 2.1_09_session_A_pid_et_verrou | RG06 | Session A : PID et verrouillage `FOR UPDATE` |
| 2.1_10_session_A_solde_modifie | RG06 | Session A : Modification non validée (724.50 -> 624.50) |
| 2.1_11_session_A_statistiques | RG06 | Statistiques de la modification de la Session A |
| 2.1_12_session_B_pid | RG06 | Session B : PID différent prouvant l'indépendance des sessions |
| 2.1_13_session_B_lecture_isolee | RG06 / RG14 | Session B lit l'ancienne valeur (724.50) : isolation MVCC |
| 2.1_14_session_B_statistiques_lecture | RG06 | Statistiques de la lecture isolée |
| 2.1_15_session_B_blocage_verrou | RG06 | Session B bloquée (sablier) par le `FOR UPDATE` de la Session A |
| 2.1_16_session_B_deblocage_apres_commit | RG06 | Session B débloquée après COMMIT et voit la nouvelle valeur (624.50) |
| 2.1_17_session_B_nettoyage_rollback | RG06 | Nettoyage et remise à l'état initial |

## Partie 3.1 – Sécurité et Habilitations
| Fichier | Ticket / Règle | Ce que la capture prouve |
|---|---|---|
| 3.1_01_pg_audit_privileges | SEC-201 | Tableau des privilèges (audit `information_schema`) |
| 3.1_02_pg_stagiaire_select_ok | SEC-201 | Le stagiaire peut faire un `SELECT` (autorisé) |
| 3.1_03_pg_stagiaire_update_refuse | SEC-201 | Le stagiaire ne peut pas faire d'`UPDATE` (refusé) |
| 3.1_04_pg_stagiaire_drop_refuse | SEC-201 | Le stagiaire ne peut pas faire de `DROP TABLE` (refusé) |
| 3.1_05_pg_stagiaire_acces_preprod_refuse | SEC-201 | Le stagiaire ne peut pas se connecter à l'environnement PREPROD |
| 3.1_06_mongo_refus_insertion_et_modification_audit | SEC-201 | L'application ne peut pas modifier un journal d'audit (MongoDB) |
| 3.1_07_mongo_compass_journal_audit_intact | SEC-201 | Intégrité des journaux d'audit dans MongoDB Compass |

## Partie 3.2 – Indexation et Performance (Bonus inclus)
| Fichier | Ticket / Règle | Ce que la capture prouve |
|---|---|---|
| 3.2_01_pg_sans_index_seq_scan | RG16 | `Seq Scan` lent (417 blocs) avant création d'index |
| 3.2_02_pg_avec_index_bitmap_scan | RG16 | `Bitmap Index Scan` (50 blocs) : requête 40x plus rapide |
| 3.2_03_pg_index_ignore | RG16 | PostgreSQL préfère un `Seq Scan` (99% de la table) malgré l'index |
| 3.2_04_rapport_reconciliation_pg_mongo | RG14 | Script détectant 2 anomalies (faux virement et divergence de statut) |
| 3.2_05_mongo_compass_ecarts_volontaires | RG14 | Preuve visuelle des écarts injectés dans MongoDB Compass |
| 3.2_06_mongo_compass_index_defaut | - | État de la collection avant le bonus |
| 3.2_07_bonus_mongo_avant_apres_index | Bonus | Terminal : `COLLSCAN` (50k docs) vs `IXSCAN` (50 docs) |
| 3.2_08_bonus_mongo_compass_50k_docs_index | Bonus | Preuve visuelle des 50 000 documents dans Compass |
| 3.2_09_bonus_mongo_compass_index_id_client | Bonus | L'index `id_client_1` créé dans MongoDB Compass |

## Partie 4.1 – Collections MongoDB et Requêtes MQL

| Fichier | Ticket / Règle | Ce que la capture prouve |
|---|---|---|
| 4.1_00_mongo_compass_4_environnements | Architecture | Présence des 4 environnements (`dev`, `qualif`, `preprod`, `prod`) et de leurs collections |
| 4.1_01_mongo_import_jsonl_volumes | RG12 | Importation des fichiers JSONL de recette et vérification des volumes (`5`, `2`, `2`) |
| 4.1_02_mongo_compass_evenements_navigation | RG12 | Visualisation des événements de navigation importés dans MongoDB Compass |
| 4.1_04_mongo_compass_evenements_cheques | RG12 | Visualisation des événements de remises de chèques dans MongoDB Compass |
| 4.1_05_mongo_compass_historiques_operations | RG13 | Visualisation des historiques d'opérations référencés depuis PostgreSQL |
| 4.1_06_mql_insertion_et_recherche_session | RG12 | Insertion d'événements de test (`insertMany`) et recherche par client/session |
| 4.1_07_mql_filtre_combine_dates_bson | RG12 | Filtrage combiné par type, période (`BSON Date`), origine, appareil et compte masqué |
| 4.1_08_mql_projection_support_1_0 | RG12 | Projection support avec inclusion (`1`) des champs utiles et masquage (`0`) de `_id` |
| 4.1_09_mql_recherche_tags_et_imbrique | RG12 | Recherche dans un tableau (`tags`) et sur un sous-document (`appareil.os`) |
| 4.1_10_mql_update_et_deleteOne | RG12 | Modification temporaire puis rétablissement (`updateOne`), et suppression ciblée (`deleteOne`) |
| 4.1_11_mongo_compass_filter_project_sort_limit | RG12 | Démonstration dans Compass des champs `Filter`, `Project`, `Sort` et `Limit` |

## Partie 4.2 – Historiques, Audit et Détection d'Anomalies

| Fichier | Ticket / Règle | Ce que la capture prouve |
|---|---|---|
| 4.2_01_mql_comptage_connexions | RG15 | Comptage via `countDocuments()` des connexions réussies (`2`) et refusées (`1`) |
| 4.2_02_mql_parcours_session_et_virements | RG15 | Reconstitution chronologique de `SESS-EMMA-01`, comptage consultations (`2`) et virements |
| 4.2_03_mql_cheques_et_filtre_audit | RG15 | Détection des chèques `en_verification` et filtrage ciblé de `journaux_audit` |
| 4.2_04_mql_rapport_suppressions_refus | RG15 | Rapport consolidé des actions `suppression_tentee` et `acces_refuse` |
| 4.2_05_mql_alerte_anomalie_5_refus | RG15 | Double test de règle d'anomalie : alerte déclenchée (`role_stagiaire`) vs normal (`role_admin_labo`) |
| 4.2_06_mql_tracabilite_croisee_correlation | RG14 / RG15 | Chaînage complet `EVT-REC-004` $\leftrightarrow$ `CORR-EMMA-275` $\leftrightarrow$ `VIR-EMMA-SAMI-001` |

| 4.2_07_mongo_compass_journaux_audit_stagiaire | RG15 | Vue dans Compass des 5 événements `acces_refuse` générés par `role_stagiaire` |
| 4.2_08_mongo_compass_journaux_audit_admin | RG15 | Vue dans Compass des 2 événements témoins `acces_refuse` générés par `role_admin_labo` |

## Partie 5.1 – Sauvegardes, Exportations et Restauration

| Fichier | Ticket / Règle | Ce que la capture prouve |
|---|---|---|
| 5.1_01_pg_backup_restore_et_virement | RG17 | Sauvegarde `pg_dump` (SHA-256 OK), restauration vers `neolis_restore` et virement témoin réussi |
| 5.1_02_mongo_backup_restore_et_controles | RG17 | Sauvegarde `mongodump`, restauration vers `neolis_restore`, comparaison volumes et 2 contrôles |

| 5.1_03_mongo_compass_neolis_restore_collections | RG17 | Vue visuelle dans Compass de la base `neolis_restore` et de ses 6 collections restaurées |
| 5.1_04_dbeaver_neolis_restore_clients | RG17 | Vue visuelle dans DBeaver de la base `neolis_restore` et des 122 clients restaurés |

## Partie 5.2 – Reprise après Incident et Suppressions Contrôlées

| Fichier | Ticket / Règle | Ce que la capture prouve |
|---|---|---|
| 5.2_01_simulation_incident_et_reprise | PRA / RG17 | Destruction simulée sur `neolis_restore`, reconstruction complète en 8s et contrôles post-reprise |
| 5.2_02_suppressions_metier_controlees | RG06 / RG09 | Exécution des 5 stratégies de suppression métier (DELETE ciblé, clôture `'clos'`, contrepassation, refus audit) |

## Compléments de Recette (Volumes 1 500, Staging Qualité & Sauvegardes Synchrones)

| Fichier | Ticket / Règle | Ce que la capture prouve |
|---|---|---|
| 1.2_09_staging_qualite_rejets | §2.9 | Isolation de 10 lignes défectueuses en schéma `staging`, tables financières intactes (`501 / 50 / 80 / 622`) |
| 2.1_18_refus_compte_bloque_et_dest_inexistante | RG05 / RG09 / T06 | Rejet contrôlé d'un virement sur compte bloqué et vers un compte inexistant, soldes intacts |
| 4.1_12_generation_volumes_mongo_1500 | §2.9 | Génération déterministe (`SEED=42`) de 1 500 événements navigation, 200 audits et 4 stagings |
| 4.1_13_import_volumes_mongo_1500 | §2.9 | Import validé dans `neolis_dev` (1 500 navigations, 211 audits, 4 stagings, 50 000 bonus) |
| 5.1_05_mongo_backup_restore_51719_docs | RG17 / T20 | Sauvegarde et restauration synchrones MongoDB de 6 collections / 51 719 documents (0 échec) |
| 5.1_06_pg_backup_restore_et_controles_finaux | RG17 / T19 | Contrôles finaux des scénarios 5-6 et sauvegarde/restauration PostgreSQL avec schéma `staging` |
