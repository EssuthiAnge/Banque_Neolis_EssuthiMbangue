# Journal de bord – 1.1 Installation et isolement du laboratoire

**Auteur :** ESSUTHI MBANGUE Ange Armel (travail individuel)  
**Période :** 22-23 novembre 2026

**Outils d'assistance utilisés :**
- Claude (Anthropic) : analyse du sujet, planification, conception et relecture des scripts.
- ChatGPT (OpenAI) : aide à l'analyse, à la conception et à la relecture.
- Recherche Google assistée par IA : consultation de documentation et de messages d'erreur.

Toutes les commandes ont été exécutées par moi et leurs résultats vérifiés. Les scripts proposés par les assistants ont été relus et adaptés avant utilisation.

## 1. Mise en place du dépôt

- **Objectif :** créer une structure conforme à la section 6.2 du sujet et assurer le suivi du projet avec Git.
- **Actions :** création de l'arborescence, initialisation du dépôt avec `git init -b main`, création du `.gitignore` et du `README.md`.
- **Décision :** arborescence organisée par livrable plutôt que par partie du cours, pour faciliter le travail du correcteur. Le suivi pédagogique par partie est conservé dans `docs/`.
- **Décision :** les sauvegardes (`.dump`, `.backup`) ne sont pas exclues de Git, car elles constituent des livrables de la partie 5. Elles ne contiendront que des données synthétiques.

## 2. Choix d'architecture

- **Choix :** un conteneur PostgreSQL 17 hébergeant quatre bases logiques et un conteneur MongoDB 7.0 hébergeant également quatre bases logiques.
- **Raison :** simplification du laboratoire, limitation de la consommation des ressources et séparation logique des environnements.
- **Organisation :**
  - DEV : `neolis_dev`
  - QUALIF : `neolis_qualif`
  - PRÉPROD : `neolis_preprod`
  - PROD : `neolis_prod`

Les mêmes noms de bases sont utilisés dans les deux moteurs.

**Limites de cette architecture :**

Les quatre bases d'un même moteur partagent une même instance de base de données et le stockage associé au conteneur. Une panne de l'instance PostgreSQL peut donc affecter les quatre bases PostgreSQL. Il en va de même pour MongoDB.

Cette architecture assure une isolation logique des données et des permissions, mais pas une isolation physique ou une indépendance complète des infrastructures.

Une stratégie de sauvegarde externe reste donc indispensable.

## 3. Sécurité de la configuration

- Mots de passe générés avec `openssl rand -hex 16`.
- Mots de passe différents pour chaque rôle et chaque environnement.
- Secrets conservés dans `.env`, exclu du suivi Git.
- Mise à disposition d'un modèle sans secret dans `.env.example`.
- Permissions du fichier `.env` limitées au propriétaire (`chmod 600`).
- Ports publiés uniquement sur `127.0.0.1`.
- Comptes administrateurs dédiés à chaque environnement.

**Précision réseau :** les ports publiés ne sont pas directement accessibles depuis les interfaces réseau externes de la machine hôte. Les conteneurs appartenant au même réseau Docker peuvent néanmoins communiquer entre eux.

**PostgreSQL :**

- Un rôle `adm_<env>` par base.
- Privilèges `NOSUPERUSER`, `NOCREATEDB`, `NOCREATEROLE` et `NOREPLICATION`.
- Révocation des privilèges accordés à `PUBLIC` sur chaque base `neolis_*`.
- Attribution explicite du droit `CONNECT` à l'administrateur concerné.

**MongoDB :**

- Un utilisateur `adm_<env>` par base.
- Attribution du rôle `dbOwner` limité à sa propre base.

Le superutilisateur PostgreSQL et le compte root MongoDB sont réservés aux opérations d'initialisation et aux opérations techniques nécessitant leurs privilèges. Les connexions courantes s'effectuent avec les comptes dédiés.

**Preuves :**
- `1.1_01_script_init_postgres.png`
- `1.1_02_script_init_mongo.png`

## 4. Anomalie A-01 : PostgreSQL en redémarrage permanent

- **Symptôme :** `docker compose ps` affiche `Restarting (1)` pour PostgreSQL, alors que MongoDB est `healthy`.
- **Diagnostic :** consultation des journaux avec `docker compose logs postgres --tail=80`.
- **Message observé :** `initdb: error: superuser name "pg_root" is disallowed; role names cannot begin with "pg_"`.
- **Cause :** les noms de rôles commençant par `pg_` sont réservés par PostgreSQL.
- **Correction :** remplacement du nom `pg_root` par `postgre_root` dans `.env` et `.env.example`.
- **Vérification :** relancement du service PostgreSQL et confirmation de son état `healthy`. Les quatre bases ont ensuite été créées avec leurs propriétaires respectifs.

**Leçon retenue :** consulter les journaux du conteneur avant d'entreprendre une correction. Vérifier également que les valeurs du modèle de configuration respectent les contraintes du moteur utilisé.

**Preuves :**
- `1.1_03_anomalie_postgres_restarting.png`
- `1.1_04_diagnostic_pg_root_et_verification_postgres.png`

## 5. Anomalie A-02 : port PostgreSQL 5434 au lieu de 5433

- **Cause :** le port 5433 est déjà utilisé par le conteneur PostgreSQL d'un autre projet (SentinAI).
- **Correction :** utilisation du port hôte 5434 pour NÉOLIS.
- **Configuration retenue :**
  - PostgreSQL : `127.0.0.1:5434`
  - MongoDB : `127.0.0.1:27018`
- **Alignement :** `.env.example` mis à jour avec ces valeurs par défaut. Les ports restent configurables via `.env`.

## 6. Vérifications de l'initialisation

**PostgreSQL :**

- Vérification de la présence des quatre bases avec `\l`.
- Vérification des propriétaires :
  - `neolis_dev` → `adm_dev`
  - `neolis_qualif` → `adm_qualif`
  - `neolis_preprod` → `adm_preprod`
  - `neolis_prod` → `adm_prod`

**MongoDB :**

- Vérification des quatre environnements.
- Vérification de l'existence des quatre utilisateurs administrateurs.
- Vérification de la présence des quatre collections attendues dans chaque base.

**Collections créées :**

- `evenements_navigation`
- `historiques_operations`
- `evenements_cheques`
- `journaux_audit`

**Autre difficulté rencontrée :**

Erreur `cannot attach stdin to a TTY-enabled container because stdin is not a terminal` lors de l'exécution d'un script transmis à MongoDB.

**Correction :** utilisation de l'option `-T` avec `docker compose exec` pour désactiver l'allocation du pseudo-terminal.

**Preuves :**
- `1.1_05_verification_mongo_4_environnements.png`
- `1.1_06_mongo_show_dbs.png`

## 7. Connexion des clients graphiques

**MongoDB Compass :**

- Création de quatre connexions, une par environnement.
- Différenciation visuelle par couleurs :
  - DEV : vert.
  - QUALIF : jaune.
  - PRÉPROD : orange.
  - PROD : rouge.
- Vérification des connexions aux bases correspondantes.

**DBeaver Community :**

- Création de quatre connexions PostgreSQL distinctes.
- Utilisation des comptes administrateurs propres à chaque environnement.
- Différenciation des connexions selon leur usage : Development, Test et Production.

**Intérêt :** réduire les risques de confusion entre environnements, notamment les manipulations accidentelles sur la base de production.

**Précaution :** aucun mot de passe ne doit apparaître dans les captures d'écran livrées.

**Preuves :**
- `1.1_07_compass_neolis1_connexion_27018.png`
- `1.1_07_compass_neolis2_connexion_27018.png`
- `1.1_09_dbeaver_4_connexions_neolis.png`

## 8. Tests d'isolation des environnements

**Objectif :** vérifier qu'un compte administrateur n'accède qu'à son propre environnement.

**Méthode :** les tests ont été exécutés dans les conteneurs avec `docker compose exec -T`. Les mots de passe sont lus depuis `.env` et ne sont pas intégrés aux scripts livrés.

Pour PostgreSQL, `psql -h localhost` est exécuté à l'intérieur du conteneur. C'est pourquoi le port 5432 apparaît dans les messages d'erreur : le port 5434 est uniquement le port publié côté hôte.

### 8.1. Tests PostgreSQL (7 tests)

| Utilisateur | Base ciblée | Attendu | Observé |
|---|---|---|---|
| `adm_dev` | `neolis_dev` | Autorisé | Connexion réussie |
| `adm_dev` | `neolis_prod` | Refusé | `permission denied` |
| `adm_dev` | `neolis_qualif` | Refusé | `permission denied` |
| `adm_qualif` | `neolis_qualif` | Autorisé | Connexion réussie |
| `adm_qualif` | `neolis_prod` | Refusé | `permission denied` |
| `adm_prod` | `neolis_prod` | Autorisé | Connexion réussie |
| `adm_prod` | `neolis_dev` | Refusé | `permission denied` |

Les connexions autorisées ont permis de vérifier l'identité de l'utilisateur et la base courante avec `current_user` et `current_database()`.

Les tentatives d'accès non autorisées ont été rejetées par PostgreSQL avec le message `User does not have CONNECT privilege`.

### 8.2. Tests MongoDB (6 tests)

| Utilisateur | Base ciblée | Attendu | Observé |
|---|---|---|---|
| `adm_dev` | `neolis_dev` | Autorisé | 4 collections accessibles |
| `adm_dev` | `neolis_prod` | Refusé | `not authorized` |
| `adm_qualif` | `neolis_qualif` | Autorisé | 4 collections accessibles |
| `adm_qualif` | `neolis_prod` | Refusé | `not authorized` |
| `adm_prod` | `neolis_prod` | Autorisé | 4 collections accessibles |
| `adm_prod` | `neolis_dev` | Refusé | `not authorized` |

Les comptes ont pu consulter les collections de leurs propres bases. Les tentatives de consultation des collections des autres environnements ont été rejetées par MongoDB avec une erreur d'autorisation.

**Différence entre les deux moteurs :** PostgreSQL refuse la connexion à une base lorsque le droit `CONNECT` manque. MongoDB accepte l'authentification de l'utilisateur dans sa base d'origine, puis refuse l'exécution de la commande sur une autre base lorsque les privilèges nécessaires ne sont pas accordés.

### 8.3. Bilan des tests

- 13 tests exécutés.
- 7 tests PostgreSQL et 6 tests MongoDB.
- 13 résultats conformes aux comportements attendus.

Les refus constituent des résultats conformes aux tests négatifs d'autorisation et démontrent l'application des restrictions d'accès prévues par la règle de sécurité RG15.

**Limites :**

- Toutes les combinaisons possibles compte/base n'ont pas été testées. Par exemple, `adm_qualif` vers `neolis_dev` ou `adm_prod` vers `neolis_qualif`.
- Le `REVOKE ... FROM PUBLIC` a été appliqué aux bases `neolis_*`. Les bases système `postgres` et `template1` conservent leurs droits par défaut. Leur configuration sera examinée dans la matrice des droits de la partie 3.1.
- Les tests ont été exécutés depuis l'intérieur des conteneurs. Le contrôle d'accès réseau via `pg_hba.conf` n'a pas été étudié à ce stade.

**Preuves :**
- `1.1_10_SEC-201_Test_Isolation_adm_dev.png`
- `1.1_11_SEC-201_Test_Isolation_PostgreSQL_qualif_prod.png`
- `1.1_12_SEC-201_Test_Isolation_MongoDB_qualif_prod.png`

## 9. Reste à faire pour clôturer la partie 1.1

- [x] Réaliser les tests d'accès autorisé et refusé dans PostgreSQL.
- [x] Réaliser les tests d'accès autorisé et refusé dans MongoDB.
- [x] Vérifier les quatre bases, les comptes et les collections dans chaque moteur.
- [x] Établir les connexions DBeaver et Compass.
- [x] Aligner `.env.example` avec la configuration retenue (port 5434 et `postgre_root`).
- [ ] Vérifier la cohérence du README principal (ports et noms des services).
- [ ] Vérifier la qualité et la lisibilité des captures avant livraison.
- [ ] Produire le schéma d'architecture technique (quatre environnements, deux moteurs, outils d'administration et chemin des sauvegardes).
- [ ] Préparer un tableau récapitulatif des bases, des utilisateurs et de leurs principaux privilèges.
- [ ] Examiner les droits des comptes administrateurs sur les bases système `postgres` et `template1`.

---

**État d'avancement :** infrastructure Docker opérationnelle, huit bases logiques initialisées, comptes administrateurs dédiés créés, connexions graphiques établies et tests d'isolation réalisés avec succès pour les accès vérifiés.

**Statut :** les travaux techniques principaux de la partie 1.1 sont réalisés. La documentation générale, le schéma d'architecture et quelques vérifications complémentaires restent à finaliser.
## 10. Anomalie A-03 : bases système accessibles aux comptes `adm_*`

- **Constat :** `adm_dev` pouvait se connecter aux bases `postgres` et `template1`. Le `REVOKE ... FROM PUBLIC` n'avait été appliqué qu'aux bases `neolis_*`.
- **Cause :** par défaut, PostgreSQL accorde `CONNECT` à `PUBLIC` sur toutes les bases, y compris les bases système.
- **Correction :** `REVOKE ALL ON DATABASE postgres FROM PUBLIC` et `REVOKE ALL ON DATABASE template1 FROM PUBLIC`, ajoutés en fin du script d'initialisation (lignes 71-72) pour rester reproductibles.
- **Vérification :** les 4 comptes `adm_*` (dev, qualif, prod, preprod) reçoivent `FATAL: permission denied for database ...` sur `postgres` et `template1` (8 refus). Le superutilisateur `postgre_root` garde son accès.
- **Preuve :** capture 1.1_13_test_durcissement_bases_systeme.png.
- **Remarque :** le bloc de durcissement étant placé après le message final du script, « INITIALISATION POSTGRESQL TERMINEE » s'affiche avant lui. Sans conséquence fonctionnelle.
- **Leçon :** le moindre privilège doit être testé sur tous les objets, pas seulement ceux que l'on a créés.

## 11. Vérifications complémentaires (rejeu, matrice, authentification)

- **Rejeu depuis zéro :** `docker compose down -v` puis `docker compose up -d`. Les 4 bases, leurs propriétaires et le durcissement A-03 sont recréés automatiquement. Preuve : `1.1_21_rejeu_init_depuis_zero.png`.
- **Matrice d'isolation complète :** `scripts/test_isolation.sh` teste les 16 combinaisons compte/base sur PostgreSQL et sur MongoDB : 32 tests, 32 conformes. Chaque refus est validé sur son message d'erreur. Log : `tests/resultats/`. Preuve : `1.1_22_matrice_isolation_32_tests.png`.
- **Authentification PostgreSQL :** `pg_hba.conf` de l'image officielle utilise `trust` pour les connexions locales (127.0.0.1, ::1) et `scram-sha-256` pour toutes les autres. Une connexion depuis un autre conteneur avec un mauvais mot de passe est rejetée (`password authentication failed`), avec le bon elle réussit.
- **Limite :** en boucle locale dans le conteneur, aucun mot de passe n'est vérifié. Les tests d'isolation par script valident donc les droits `CONNECT`, pas les mots de passe. Réglage par défaut de l'image, acceptable pour un laboratoire.
