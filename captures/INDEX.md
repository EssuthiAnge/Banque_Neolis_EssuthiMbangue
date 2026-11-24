# Index des captures - Partie 1.1 (Laboratoire)

| Fichier | Ticket / règle | Ce que la capture prouve |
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

## Captures complémentaires (connexions DBeaver)

| Fichier | Ticket / règle | Ce que la capture prouve |
|---|---|---|
| 1.1_14_dbeaver_parametres_connexion_dev | INC-001 | Paramètres de la connexion neolis_dev (compte adm_dev, port 5434, mot de passe masqué) |
| 1.1_15_dbeaver_connexion_reussie | INC-001 | Test de connexion réussi, PostgreSQL 17.11 |
| 1.1_16_dbeaver_parametres_connexion_preprod | INC-001 / RG15 | Connexion neolis_preprod avec adm_preprod |
| 1.1_17_dbeaver_parametres_connexion_prod | INC-001 / RG15 | Connexion neolis_prod avec adm_prod |
| 1.1_18_dbeaver_type_connexion_development | RG15 | Choix du type de connexion Development / Test / Production |
| 1.1_19_dbeaver_types_connexion_proprietes | RG15 | Paramètres des types de connexion |
| 1.1_20_compass_nouvelle_connexion_27018 | INC-001 | Paramètres de la connexion Compass (hôte localhost, port 27018, sans mot de passe) |
1.1_21_rejeu_init_depuis_zero.png | INC-001 / A-03 | l'initialisation rejouée depuis un volume vide reproduit les 4 bases, les propriétaires et le durcissement |
## Captures complémentaires (étapes de clôture 1.1)

| Fichier | Ticket / règle | Ce que la capture prouve |
|---|---|---|
| 1.1_21_rejeu_init_depuis_zero | INC-001 / A-03 | Initialisation rejouée depuis un volume vide : 4 bases, propriétaires corrects, durcissement appliqué |
| 1.1_22_matrice_isolation_32_tests | SEC-201 / RG15 / T13 | Matrice 4×4 PostgreSQL + MongoDB : 32 PASS / 0 FAIL |

## Partie 1.2 – Modélisation MCD/MLD et reconstruction PostgreSQL
- `1.2_00_schema_sql_cree.png` : Création des 10 tables dans `neolis_dev` (`01_schema.sql`)
- `1.2_01_donnees_minimales_test.png` : Insertion du jeu minimal de contrôle avant tests de contraintes
- `1.2_02_refus_doublon_iban.png` : Refus d'une référence bancaire déjà utilisée (`UNIQUE`)
- `1.2_03_refus_montant_negatif.png` : Refus d'un virement à montant négatif/nul (`CHECK montant > 0`)
- `1.2_04_refus_meme_compte.png` : Refus d'un virement vers le même compte source et destination (`CHECK`)
- `1.2_05_refus_fk_client_inexistant.png` : Refus d'une titularité vers un client inexistant (`FOREIGN KEY`)
- `1.2_06_refus_suppression_client.png` : Blocage de suppression d'un client détenant un compte (`ON DELETE RESTRICT`)
- `1.2_07_refus_statut_cheque.png` : Refus d'un statut de chèque non reconnu (`CHECK statut`)
- `1.2_08_vues_creees.png` : Création des vues métier (`v_service_clients`, `v_audit_operations`) et fonction (`total_virements_emis`)
