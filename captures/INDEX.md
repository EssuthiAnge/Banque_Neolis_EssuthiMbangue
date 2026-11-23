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

## Captures à refaire
- Fenêtre « Connection test » DBeaver (Connected, PostgreSQL 17.11)
- Fenêtre « New Connection » Compass (sans mot de passe)
- Types de connexion DBeaver (Development / Test / Production)
