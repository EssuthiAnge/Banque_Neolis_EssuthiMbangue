# Synthèse – Partie 2.1 : Virements transactionnels et concurrence

## 1. Architecture de la procédure sécurisée (`executer_virement`)
La procédure `executer_virement` garantit l'intégrité des opérations bancaires :
- **Validation des paramètres (Exigence 1)** : Vérifie que les comptes source et destination existent, sont distincts, ont le statut `'actif'`, que le montant est strictement positif et que `(solde + decouvert_autorise) >= montant`.
- **Idempotence (Exigence 2)** : Contrôle l'unicité de `cle_idempotence` avant traitement et intercepte toute collision simultanée via la contrainte `UNIQUE` (`WHEN unique_violation`).
- **Atomicité & Exceptions (Exigences 3 & 4)** : L'insertion du virement, la mise à jour des deux soldes et l'écriture des deux mouvements (`debit` et `credit`) s'exécutent dans une transaction unique. Toute erreur déclenche un `ROLLBACK` intégral.
- **Rapprochement comptable (Exigence 6)** : Chaque écriture dans `MOUVEMENT` référence explicitement `id_virement`, permettant de relier chaque débit et crédit au virement d'origine.

## 2. Stratégie de concurrence et isolation MVCC (Exigence 5)
Le test sur deux sessions DBeaver indépendantes (`09_concurrence.sql`) démontre le comportement de PostgreSQL en niveau d'isolation `READ COMMITTED` :
- **Session A (PID 75590)** : Ouvre une transaction (`BEGIN`), verrouille la ligne avec `SELECT ... FOR UPDATE` et débite 100 € (solde non validé à 624.50 €).
- **Session B (PID 75599)** :
  - Une lecture simple (`SELECT`) retourne immédiatement **724.50 €** grâce au **MVCC** (Multi-Version Concurrency Control), empêchant toute lecture sale (*Dirty Read*).
  - Une requête `SELECT ... FOR UPDATE` sur le même compte se met en attente tant que la Session A détient le verrou exclusif.
- **Validation (`COMMIT`)** : Dès que la Session A valide, le verrou est libéré et la Session B se débloque en affichant **624.50 €**.

## 3. Réponses aux points théoriques du sujet
1. **Que signifie `BEGIN` ?**
   `BEGIN` démarre explicitement un bloc transactionnel. Toutes les requêtes exécutées ensuite forment une unité atomique isolée et temporaire jusqu'à l'exécution d'un `COMMIT` ou d'un `ROLLBACK`.
2. **Quand le `COMMIT` rend-il durable le changement ?**
   Le changement devient durable au moment précis où PostgreSQL écrit et synchronise les enregistrements de la transaction dans son journal sur disque (**WAL – Write-Ahead Logging**), garantissant la propriété **D** (Durabilité) du modèle **ACID** même en cas de coupure matérielle.
3. **Pourquoi un `ROLLBACK` ne peut-il plus annuler une transaction déjà validée ?**
   Une fois le `COMMIT` validé, la transaction est clôturée, ses verrous sont relâchés et ses modifications sont définitivement intégrées à l'état courant de la base et visibilité des autres sessions. Pour corriger une opération déjà validée en comptabilité bancaire, il faut exécuter une nouvelle transaction inverse (contrepassation).
4. **Différence entre `SELECT` ordinaire, `SELECT ... FOR UPDATE` et `UPDATE` :**
   - `SELECT` ordinaire : effectue une lecture non bloquante basée sur un instantané MVCC (lit la dernière version validée sans poser de verrou).
   - `SELECT ... FOR UPDATE` : lit la ligne et pose immédiatement un verrou exclusif au niveau ligne (*Row-Level Lock*), bloquant toute autre transaction qui tenterait de verrouiller ou modifier cette ligne.
   - `UPDATE` : modifie les données de la ligne et pose automatiquement un verrou exclusif sur celle-ci jusqu'à la fin de la transaction (`COMMIT` ou `ROLLBACK`).
5. **Quels sont les risques de blocage et comment l'équipe les limite-t-elle ?**
   Le principal risque est l'interblocage (**deadlock**), qui survient si deux transactions verrouillent deux comptes en sens inverse (ex. T1 verrouille A puis demande B, tandis que T2 verrouille B puis demande A). L'équipe élimine ce risque en imposant un **verrouillage systématique dans l'ordre croissant des identifiants `id_compte`** (`IF p_id_compte_source < p_id_compte_dest`).

## 4. Livrables et preuves associés
- Scripts SQL : `postgresql/06_transactions.sql`, `07_scenarios_recette.sql`, `08_scenarios_echec.sql`, `09_concurrence.sql`.
- Captures d'écran : `captures/2.1_01` à `captures/2.1_17`.
