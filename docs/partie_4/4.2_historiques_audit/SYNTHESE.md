# Synthèse – Partie 4.2 : Historiques, audit et détection d'anomalies

## 1. Distinction entre parcours client et opération financière
- Une session de navigation (`SESS-EMMA-01`) regroupe chronologiquement plusieurs événements (`connexion`, `consultation_compte`, `virement_initie`).
- Un clic client (`virement_initie`) ne constitue jamais une opération comptable : seule l'écriture validée par `COMMIT` dans la table `VIREMENT` de PostgreSQL (`VIR-EMMA-SAMI-001`) fait foi.

## 2. Traçabilité croisée inter-moteurs
Le rapprochement repose sur un double chaînage :
1. **Action client (`evenements_navigation`)** : `EVT-REC-004` porte le `correlation_id: "CORR-EMMA-275"`.
2. **Trace de traitement (`historiques_operations`)** : `OP-DOC-001` (sortant) et `OP-DOC-002` (entrant) portent le même `correlation_id: "CORR-EMMA-275"` et pointent vers `reference_pg: "VIR-EMMA-SAMI-001"`.
3. **Registre financier (PostgreSQL)** : `VIREMENT.reference = 'VIR-EMMA-SAMI-001'` confirme l'exécution effective et l'équilibre comptable.

## 3. Détection élémentaire d'anomalies
- **Règle définie** : Déclenchement d'une alerte si un utilisateur technique cumule au moins **5 accès refusés dans une fenêtre glissante de 10 minutes** (`$gte: maintenant - 10 min`).
- **Jeu déclenchant l'alerte** : `role_stagiaire` cumule 6 refus sur `preprod` $\rightarrow$ **`[ALERTE DECLENCHEE]`**.
- **Jeu témoin normal** : `role_admin_labo` cumule 2 refus sur `dev` $\rightarrow$ **`[NORMAL - PAS D'ALERTE]`**.
