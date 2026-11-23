# Journal de bord - 1.1 Installation et isolement du laboratoire

**Auteur :** ESSUTHI MBANGUE Ange Armel (travail individuel)

**Outils d'assistance utilisés :**
- Claude (Anthropic) : analyse du sujet, planification, conception et relecture des scripts.
- ChatGPT (OpenAI) : aide à l'analyse, à la conception et à la relecture.
- Recherche Google assistée par IA : consultation de documentation et de messages d'erreur.

Toutes les commandes ont été exécutées par moi et leurs résultats vérifiés. Les scripts proposés par les assistants ont été relus et adaptés avant utilisation.

## 1. Mise en place du dépôt

- **Objectif :** structure conforme à la section 6.2 du sujet, suivie avec Git.
- **Actions :** création de l'arborescence, `git init -b main`, `.gitignore`, `README.md`.
- **Décision :** arborescence organisée par livrable plutôt que par partie du cours, pour faciliter le travail du correcteur. Le suivi par partie est conservé dans `docs/`.
- **Décision :** les sauvegardes (`.dump`, `.backup`) ne sont pas exclues de Git : ce sont des livrables de la partie 5. Elles ne contiendront que des données synthétiques.

## 2. Choix d'architecture

- **Choix :** un conteneur PostgreSQL 17 (4 bases logiques) et un conteneur MongoDB 7.0 (4 bases logiques).
- **Raison :** laboratoire simple, faible consommation de ressources, séparation logique des environnements.
- **Organisation :** DEV `neolis_dev`, QUALIF `neolis_qualif`, PRÉPROD `neolis_preprod`, PROD `neolis_prod` (mêmes noms dans les deux moteurs).

**Limites :** les quatre bases d'un même moteur partagent une instance, un processus et un disque. Une panne de l'instance PostgreSQL affecte les quatre bases PostgreSQL, et il en va de même pour MongoDB. L'isolation est logique (droits, rôles), pas physique. Une sauvegarde externe reste donc indispensable.

## 3. Sécurité de la configuration

- Mots de passe générés avec `openssl rand -hex 16`, différents pour chaque rôle et chaque environnement.
- Secrets dans `.env`, exclu de Git, permissions `600`. Modèle sans secret dans `.env.example`.
- Ports publiés uniquement sur `127.0.0.1` : le service n'est pas joignable depuis l'extérieur de la machine. Les conteneurs d'un même réseau Docker peuvent en revanche se joindre entre eux.
- Superutilisateur PostgreSQL et compte root MongoDB réservés à l'initialisation et aux opérations techniques. Les connexions courantes utilisent les comptes dédiés.

**PostgreSQL :** un rôle `adm_<env>` par base, `NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION`, `REVOKE ALL ... FROM PUBLIC` sur chaque base `neolis_*`, `GRANT CONNECT` explicite à l'administrateur concerné.

**MongoDB :** un utilisateur `adm_<env>` par base, avec le rôle `dbOwner` limité à sa propre base.

**Preuves :** captures 1.1_01 et 1.1_02.

## 4. Anomalie A-01 : PostgreSQL en redémarrage permanent

- **Symptôme :** `docker compose ps` affiche `Restarting (1)` pour PostgreSQL, alors que MongoDB est `healthy` (capture 1.1_03).
- **Diagnostic :** `docker compose logs postgres --tail=80`.
- **Message observé :** `initdb: error: superuser name "pg_root" is disallowed; role names cannot begin with "pg_"`.
- **Cause :** les noms de rôles commençant par `pg_` sont réservés par PostgreSQL.
- **Correction :** `pg_root` remplacé par `postgre_root` dans `.env`, et aussi dans `.env.example` (sinon un autre utilisateur retomberait sur la même erreur). Relance de PostgreSQL seul.
- **Vérification :** service `healthy`, 4 bases présentes avec leur propriétaire (capture 1.1_04).
- **Leçon :** lire les journaux du conteneur avant de corriger ; vérifier que les valeurs du modèle de configuration respectent les contraintes du moteur.

## 5. Anomalie A-02 : port PostgreSQL 5434 au lieu de 5433

- **Cause :** le port 5433 est déjà utilisé par le conteneur PostgreSQL d'un autre projet (SentinAI).
- **Correction :** port hôte 5434 pour NÉOLIS (`127.0.0.1:5434`). MongoDB reste sur `127.0.0.1:27018`.
- **Alignement :** `.env.example` mis à jour avec ces valeurs par défaut. Les ports restent configurables via `.env`.

## 6. Vérifications effectuées

**PostgreSQL :** `\l` confirme les 4 bases et leurs propriétaires (`neolis_dev` → `adm_dev`, `neolis_qualif` → `adm_qualif`, `neolis_preprod` → `adm_preprod`, `neolis_prod` → `adm_prod`).

**MongoDB :** 4 bases (`show dbs`), 4 utilisateurs, et 4 collections exactes dans chaque base : `evenements_navigation`, `historiques_operations`, `evenements_cheques`, `journaux_audit` (captures 1.1_05 et 1.1_06).

**Autre difficulté :** erreur `cannot attach stdin to a TTY-enabled container because stdin is not a terminal` en envoyant un script à `mongosh` par heredoc. Corrigée avec `docker compose exec -T`.

## 7. Connexion des clients graphiques

- **MongoDB Compass :** 4 connexions, une par environnement, colorées : DEV vert, QUALIF jaune, PRÉPROD orange, PROD rouge (captures 1.1_11 et 1.1_12).
- **DBeaver :** 4 connexions PostgreSQL distinctes, avec le compte `adm_<env>` correspondant, classées Development / Test / Production (capture 1.1_13).
- **Intérêt :** réduire le risque de confusion d'environnement, l'une des causes de l'incident décrit dans le sujet.
- Aucun mot de passe n'apparaît dans les captures.

## 8. Tests d'isolation des environnements

**Objectif :** vérifier qu'un compte administrateur n'accède qu'à son propre environnement.

**Méthode :** les tests sont exécutés dans les conteneurs avec `docker compose exec -T`. Les mots de passe sont lus depuis `.env` et ne s'affichent pas. Pour PostgreSQL, `psql -h localhost` est lancé à l'intérieur du conteneur, d'où le port 5432 dans les messages d'erreur (le port 5434 n'existe que côté hôte).

### 8.1. PostgreSQL (7 tests)

| Utilisateur | Base ciblée | Attendu | Observé |
|---|---|---|---|
| `adm_dev` | `neolis_dev` | Autorisé | `current_user = adm_dev`, `current_database = neolis_dev` |
| `adm_dev` | `neolis_prod` | Refusé | `FATAL: permission denied for database "neolis_prod"` + `DETAIL: User does not have CONNECT privilege.` |
| `adm_dev` | `neolis_qualif` | Refusé | `FATAL: permission denied for database "neolis_qualif"` + même DETAIL |
| `adm_qualif` | `neolis_qualif` | Autorisé | `current_user = adm_qualif`, `current_database = neolis_qualif` |
| `adm_qualif` | `neolis_prod` | Refusé | `FATAL: permission denied for database "neolis_prod"` |
| `adm_prod` | `neolis_prod` | Autorisé | `current_user = adm_prod`, `current_database = neolis_prod` |
| `adm_prod` | `neolis_dev` | Refusé | `FATAL: permission denied for database "neolis_dev"` |

### 8.2. MongoDB (6 tests)

| Utilisateur | Base ciblée | Attendu | Observé |
|---|---|---|---|
| `adm_dev` | `neolis_dev` | Autorisé | 4 collections |
| `adm_dev` | `neolis_prod` | Refusé | `MongoServerError: not authorized on neolis_prod to execute command { listCollections ... }` |
| `adm_qualif` | `neolis_qualif` | Autorisé | 4 collections |
| `adm_qualif` | `neolis_prod` | Refusé | `MongoServerError: not authorized on neolis_prod ...` |
| `adm_prod` | `neolis_prod` | Autorisé | 4 collections |
| `adm_prod` | `neolis_dev` | Refusé | `MongoServerError: not authorized on neolis_dev ...` |

**Différence entre les deux moteurs :** PostgreSQL refuse la **connexion** elle-même (droit `CONNECT` retiré). MongoDB accepte l'**authentification** de l'utilisateur dans sa base d'origine, puis refuse l'**exécution de la commande** sur une autre base.

### 8.3. Bilan

- 13 tests exécutés, 13 conformes aux résultats attendus (7 PostgreSQL, 6 MongoDB).
- Les refus sont des **tests positifs de la règle de protection** (RG15) : l'échec de la connexion démontre la présence du garde-fou.
- **Preuves :** captures 1.1_15, 1.1_16, 1.1_17.

**Limites :**
- Toutes les combinaisons compte/base n'ont pas été testées (par exemple `adm_qualif` vers `neolis_dev`, ou `adm_prod` vers `neolis_qualif`). Il ne s'agit pas d'une vérification exhaustive.
- Le `REVOKE ... FROM PUBLIC` n'a été appliqué qu'aux bases `neolis_*`. Les bases système `postgres` et `template1` conservent leurs droits par défaut. À vérifier et à durcir dans la matrice de droits (partie 3.1).
- Les tests ont été exécutés depuis l'intérieur des conteneurs. Le contrôle d'accès réseau (`pg_hba.conf`) n'a pas été étudié.

## 9. Reste à faire pour clore la partie 1.1

- [x] Tests d'accès autorisé et refusé dans PostgreSQL
- [x] Tests d'accès autorisé et refusé dans MongoDB
- [x] Vérification des 4 bases, des comptes et des collections dans chaque moteur
- [x] Connexions DBeaver et Compass établies
- [x] `.env.example` aligné (port 5434, `postgre_root`)
- [ ] Vérifier la cohérence du README principal (ports, noms de services)
- [ ] Refaire la capture « Connected » de DBeaver (preuve de connexion)
- [ ] Refaire la capture « New Connection » de Compass (sans mot de passe)
- [ ] Schéma d'architecture technique (4 environnements, 2 moteurs, outils d'administration, chemin des sauvegardes)
- [ ] Tableau récapitulatif bases / utilisateurs / droits principaux
- [ ] Tester l'accès des `adm_*` aux bases `postgres` et `template1`

**Statut :** infrastructure opérationnelle, 8 bases logiques initialisées, comptes dédiés créés, connexions graphiques établies, tests d'isolation réalisés avec succès pour les accès vérifiés. Il reste à finaliser la documentation et le schéma d'architecture.
