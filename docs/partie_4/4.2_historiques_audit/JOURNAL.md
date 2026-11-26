# Journal de bord – Partie 4.2 : Historiques, audit et recherches documentaires

- Création et exécution du script `mongodb/04_requetes_mql_4_2.js` utilisant uniquement `find()`, `countDocuments()`, projections et tris (`sort()`), sans pipeline d'agrégation.
- Analyse chronologique de la session `SESS-EMMA-01` et comptage des consultations de compte (`2`) et connexions (`2` réussies, `1` refusée).
- Contrôle des historiques d'opérations (entrant/sortant liés à `VIR-EMMA-SAMI-001`) et filtrage des remises de chèques `en_verification`.
- Implémentation de la règle d'anomalie ($\ge 5$ accès refusés en 10 minutes) validée par deux jeux de test (`role_stagiaire` déclenchant l'alerte vs `role_admin_labo` normal).
- Démonstration de la traçabilité croisée complète (`EVT-REC-004` $\rightarrow$ `CORR-EMMA-275` $\rightarrow$ `VIR-EMMA-SAMI-001`).
- Archivage des preuves dans `captures/4.2_01` à `captures/4.2_06`.
