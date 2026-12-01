<div style="text-align:center; padding: 50px 30px; border: 2px solid #1B365D; border-radius: 10px; background-color: #F8FAFC; margin-top: 25px;">
  <p style="font-size:13px; color:#2B547E; letter-spacing:2px; font-weight:bold; text-transform:uppercase;">Projet Intégré ESIS-1 / CPDIA-1 — Bases de Données Hybrides &amp; Résilience</p>
  <hr style="width: 60%; border: 1px solid #CBD5E1; margin: 18px auto;">
  <h1 style="font-size:27px; color:#1B365D; margin: 18px 0; border:none; line-height:1.3;">RECONSTRUCTION ET SÉCURISATION DU SYSTÈME D'INFORMATION BANQUE NÉOLIS</h1>
  <p style="font-size:14px; color:#334155; margin: 18px auto; max-width: 88%; line-height:1.6;">Architecture Hybride PostgreSQL 17 &amp; MongoDB 7.0 sous Docker Compose — Modélisation ACID, Contrôle d'Accès RBAC, Indexation, Audit NoSQL et Plan de Reprise d'Activité (PRA 3-2-1)</p>
  <div style="margin-top: 40px; padding: 20px; background-color: #FFFFFF; border: 1px solid #CBD5E1; border-left: 5px solid #1B365D; border-radius: 6px; text-align: left; max-width: 78%; margin-left: auto; margin-right: auto; font-size: 13.5px; color: #1F2937; line-height: 1.9;">
    <p style="margin:0;"><strong>Nom :</strong> ESSUTHI MBANGUE</p>
    <p style="margin:0;"><strong>Prénoms :</strong> ANGE ARMEL</p>
    <p style="margin:0;"><strong>Niveau :</strong> M1 &nbsp;|&nbsp; <strong>Spécialité :</strong> CPDIA (Chef de projet Data &amp; IA)</p>
    <p style="margin:0;"><strong>Date de remise :</strong> 1er décembre 2026</p>
    <p style="margin:0;"><strong>Dépôt technique :</strong> <code>Banque_Neolis_EssuthiMbangué</code></p>
  </div>
</div>
<div style="page-break-after: always;"></div>

# Table des matières
1. **Synthèse exécutive** : Incident d'origine, perte historique irréversible et architecture hybride retenue
2. **Analyse des besoins et gouvernance** : Acteurs, priorités P0/P1/P2, tickets et critères d'acceptation
3. **Modélisation des données et qualité** : MCD, MLD définitif (textuel &amp; graphique), règles de gestion et zone de staging
4. **Architecture technique et flux événementiels** : Cloisonnement des 4 environnements, analyse logique vs physique (8 conteneurs cibles) et flux PostgreSQL/MongoDB
5. **Implémentation SQL et transactions bancaires (ACID)** : Vues, fonctions, procédure `executer_virement`, idempotence, `ROLLBACK` et concurrence
6. **Implémentation documentaire MongoDB et audit NoSQL** : Collections JSONL, requêtes MQL, projections et détection d'anomalies d'audit
7. **Administration et sécurité (RBAC)** : Moindre privilège, matrices de droits et preuves de refus
8. **Exploitation, sauvegardes 3-2-1 et reprise après sinistre (PRA)** : Sauvegardes externes, simulation d'incident (RTO 8s), suppressions métier et Runbook
9. **Performances, qualité et réconciliation inter-moteurs** : Indexation PostgreSQL (50 000 lignes), bonus index MongoDB et rapprochement inter-moteurs
10. **Bilan de recette, limites assumées et réponse à la question finale** : Matrice T01–T20, limites et prévention du retour du stagiaire

<div style="page-break-after: always;"></div>

# 1. Synthèse exécutive

## 1.1 Contexte de l'incident et perte historique irréversible
À la suite d'une mauvaise manipulation réalisée directement sur la base de données de production par un compte stagiaire disposant de privilèges excessifs (`DROP` / `DELETE` sans restriction) et en l'absence de sauvegarde exploitable, la **Banque NÉOLIS** a subi une perte critique de ses données opérationnelles (clients, comptes, virements, mouvements et historiques).

**Positionnement technique et déontologique :**
Conformément aux principes d'audit financier et au cahier des charges, **les écritures et soldes historiques supprimés avant la mise en place de ce dispositif constituent une perte historique irréversible**. Aucune donnée financière passée n'a été inventée ou falsifiée pour masquer l'ampleur du sinistre. L'objectif du projet est de **reconstruire un socle bancaire sain, cloisonné, auditable et résilient**, validé sur un jeu de recette complet et reproductible (`122` clients, `182` comptes, `501` virements, `50` chèques, `1 500` événements de navigation et `211` journaux d'audit).

## 1.2 Architecture hybride retenue
Pour concilier l'intégrité comptable stricte exigée par les opérations bancaires et la souplesse d'analyse requise pour la traçabilité applicative, la solution repose sur une architecture hybride conteneurisée sous **Docker Compose** :

* **PostgreSQL 17 (Port 5434)** : Système de référence transactionnel (**ACID**). Il porte les entités structurées (agences, clients, comptes, titularités, bénéficiaires, virements, chèques) et le grand livre comptable en partie double (`MOUVEMENT`).
* **MongoDB 7.0 (Port 27018)** : Référentiel documentaire orienté événements et journaux immuables (**Append-Only**), assurant la reconstitution des parcours utilisateurs (`evenements_navigation`), la copie documentaire des opérations (`historiques_operations`) et la piste d'audit technique (`journaux_audit`).

---

# 2. Analyse des besoins, acteurs et priorités

## 2.1 Cartographie des acteurs et des responsabilités
L'analyse fonctionnelle du système d'information de la Banque NÉOLIS distingue six profils d'utilisateurs aux besoins et périmètres d'accès strictement délimités :

| Acteur | Rôle métier / technique | Besoins fonctionnels principaux | Rôle technique associé |
| :--- | :--- | :--- | :--- |
| **Client bancaire** | Utilisateur final (web / mobile) | Consulter ses soldes, gérer ses bénéficiaires, initier des virements | `role_app_mongo` (via couche applicative) |
| **Conseiller Service Clients** | Support et relation client | Consulter les fiches clients, comptes (y compris joints), chèques et tickets | `role_service_client` |
| **Opérateur Bancaire** | Traitement des opérations | Exécuter les virements validés et enregistrer les remises de chèques | `role_operateur` |
| **Auditeur / Contrôle interne** | Conformité et investigation | Lire l'ensemble des mouvements et journaux d'audit sans pouvoir les modifier | `role_auditeur` |
| **Administrateur Exploitation** | MCO / PRA / Sécurité | Gérer les schémas, habilitations, sauvegardes 3-2-1 et restaurations | `adm_dev`, `postgre_root`, `mongo_root` |
| **Stagiaire / Développeur** | Maintenance et tests en `DEV` | Lire les données de test en `DEV` uniquement, sans aucun droit destructif | `role_stagiaire`, `role_dev` |

## 2.2 Hiérarchisation des exigences (P0 / P1 / P2) et critères d'acceptation
Les travaux de reconstruction ont été pilotés selon trois niveaux de criticité :

* **Priorité P0 (Critique — Bloquante pour la mise en service)** :
  * Cloisonnement étanche des 4 environnements (`DEV`, `QUALIF`, `PRÉPROD`, `PROD`).
  * Intégrité référentielle stricte (`ON DELETE RESTRICT`) interdisant la suppression en cascade d'historiques financiers.
  * Atomicité des virements (`COMMIT` / `ROLLBACK`), idempotence (`cle_idempotence`) et verrouillage concurrent (`SELECT ... FOR UPDATE`).
  * Révocation totale des privilèges destructifs (`DELETE`, `UPDATE`, `DROP`, `TRUNCATE`) pour le rôle stagiaire.
  * Sauvegardes automatisées hors conteneur avec contrôle d'empreinte **SHA-256** et restauration prouvée.
* **Priorité P1 (Majeure — Exploitation, qualité et traçabilité)** :
  * Mise à disposition des vues métiers (`v_service_clients`, `v_audit_operations`) et de la fonction de cumul (`total_virements_emis`).
  * Mise en place d'une zone de quarantaine (`staging` SQL et MongoDB) filtrant les flux imparfaits avant écriture financière.
  * Requêtes MQL d'investigation, détection automatique d'anomalies d'audit (&ge; 5 accès refusés en 10 minutes) et script de réconciliation inter-moteurs PostgreSQL/MongoDB.
* **Priorité P2 (Optimisation — Expérimentation bonus)** :
  * Analyse des plans d'exécution `EXPLAIN (ANALYZE, BUFFERS)` avant/après indexation B-Tree sur 50 000 lignes PostgreSQL.
  * Expérimentation bonus d'indexation MongoDB sur 50 000 documents (`COLLSCAN` vs `IXSCAN`).

<div style="page-break-after: always;"></div>

# 3. Modélisation des données, dictionnaire, règles de gestion et qualité

## 3.1 Justification des 10 tables et de l'ajout de `HISTORIQUE_STATUT`
L'inventaire indicatif du cahier des charges (§2.2) liste **9 objets métiers** (`AGENCE`, `CLIENT`, `COMPTE`, `TITULARITE`, `BENEFICIAIRE`, `VIREMENT`, `MOUVEMENT`, `CHEQUE`, `TICKET_SUPPORT`), tout en précisant explicitement que *« ces tables sont indicatives et peuvent être adaptées, à condition de ne supprimer aucune fonctionnalité demandée »*.

Afin de satisfaire pleinement l'exigence d'auditabilité et de traçabilité du cycle de vie des comptes (**RG10**), **une 10e table dédiée — `HISTORIQUE_STATUT` — a été ajoutée** :

* **Problème résolu** : Si l'on se contentait de mettre à jour la colonne `statut` directement dans la table `COMPTE` (`actif` &rarr; `bloque` &rarr; `clos`), l'ancien statut, l'horodatage exact de la bascule et l'identifiant de l'opérateur responsable seraient définitivement écrasés.
* **Avantage architectural** : La table `HISTORIQUE_STATUT` conserve chaque transition d'état de manière horodatée et non destructive (`ancien_statut`, `nouveau_statut`, `date_changement`, `auteur_technique`), renforçant la piste d'audit financière exigée après l'incident d'origine.

## 3.2 Modèle Conceptuel de Données (MCD) et justification des cardinalités
Le Modèle Conceptuel de Données (Figure 1) structure l'ensemble du périmètre fonctionnel de la Banque NÉOLIS autour de **10 entités** et **10 associations** dont chaque cardinalité traduit une règle métier précise :

| Association (Entité A &harr; Entité B) | Cardinalités | Justification métier de la cardinalité retenue |
| :--- | :---: | :--- |
| **`AGENCE` &harr; `COMPTE`** (`rattache`) | `(0,N)` – `(1,1)` | Une agence gère zéro ou plusieurs comptes (`0,N`) ; tout compte est obligatoirement rattaché à une et une seule agence (`1,1`). |
| **`CLIENT` &harr; `COMPTE`** (`détient` / `TITULARITE`) | `(0,N)` – `(1,N)` | Un client peut détenir zéro (prospect/clôturé) ou plusieurs comptes (`0,N`) ; un compte possède au moins un titulaire et peut être un compte joint (`1,N`). |
| **`COMPTE` &harr; `HISTORIQUE_STATUT`** (`trace`) | `(0,N)` – `(1,1)` | Un compte connaît zéro ou plusieurs changements d'état (`0,N`) ; chaque ligne d'historique appartient à un seul compte (`1,1`). |
| **`CLIENT` &harr; `BENEFICIAIRE`** (`enregistre`) | `(0,N)` – `(1,1)` | Un client peut enregistrer zéro ou plusieurs bénéficiaires (`0,N`) ; chaque bénéficiaire appartient à un client propriétaire unique (`1,1`). |
| **`COMPTE` &harr; `VIREMENT`** (`émet` / source) | `(0,N)` – `(1,1)` | Un compte peut émettre zéro ou plusieurs virements (`0,N`) ; tout virement part obligatoirement d'un compte source unique (`1,1`). |
| **`COMPTE` &harr; `VIREMENT`** (`reçoit` / dest. interne) | `(0,N)` – `(0,1)` | Un virement interne crédite au plus un compte destinataire NÉOLIS (`0,1` car le virement peut viser un bénéficiaire externe). |
| **`BENEFICIAIRE` &harr; `VIREMENT`** (`destine`) | `(0,N)` – `(0,1)` | Un virement externe peut cibler un bénéficiaire enregistré (`0,1`), ou une référence saisie ponctuellement. |
| **`COMPTE` &harr; `CHEQUE`** (`crédite`) | `(0,N)` – `(1,1)` | Un compte reçoit zéro ou plusieurs remises de chèques (`0,N`) ; chaque chèque est déposé sur un compte destinataire unique (`1,1`). |
| **`COMPTE` &harr; `MOUVEMENT`** (`impacte`) | `(0,N)` – `(1,1)` | Un compte enregistre zéro ou plusieurs écritures comptables (`0,N`) ; chaque mouvement affecte exactement un compte (`1,1`). |
| **`VIREMENT` / `CHEQUE` &harr; `MOUVEMENT`** &amp; **`TICKET_SUPPORT`** | `(0,N)` – `(0,1)` | Chaque mouvement est généré soit par un virement, soit par un chèque (`0,1` exclusif) ; un ticket support peut référencer un virement contesté (`0,1`). |

![MCD Banque NÉOLIS](../schemas/MCD_banque_neolis.png)
*Figure 1 — Modèle Conceptuel de Données (MCD) de la Banque NÉOLIS avec entités, attributs et cardinalités.*

## 3.3 Modèle Logique de Données (MLD définitif) et règles de passage
*Convention de notation relationnelle : clé primaire **<u>soulignée</u>** (en vert sur la Figure 2), clé étrangère précédée d'un **`#`** (en rouge sur la Figure 2).*

1. **AGENCE** (<u>id_agence</u>, nom, code_interne, ville, actif)
2. **CLIENT** (<u>id_client</u>, nom, prenom, email, telephone, adresse, statut, date_entree)
3. **COMPTE** (<u>id_compte</u>, reference_bancaire, devise, type_compte, statut, date_ouverture, solde, decouvert_autorise, #id_agence)
4. **TITULARITE** (<u>#id_client</u>, <u>#id_compte</u>, titulaire_principal, droit_consultation, droit_operation)
5. **HISTORIQUE_STATUT** (<u>id_historique</u>, ancien_statut, nouveau_statut, date_changement, auteur_technique, #id_compte)
6. **BENEFICIAIRE** (<u>id_beneficiaire</u>, nom, reference_destination, statut, date_creation, date_desactivation, #id_client)
7. **VIREMENT** (<u>id_virement</u>, reference, cle_idempotence, montant, devise, statut, motif_refus, reference_dest_saisie, date_creation, date_execution, #id_compte_source, #id_compte_dest, #id_beneficiaire)
8. **CHEQUE** (<u>id_cheque</u>, reference, montant, date_depot, statut, motif_rejet, #id_compte_dest)
9. **MOUVEMENT** (<u>id_mouvement</u>, sens, montant, type_mouvement, date_mouvement, #id_compte, #id_virement, #id_cheque)
10. **TICKET_SUPPORT** (<u>id_ticket</u>, numero, auteur, objet, statut, date_creation, #id_virement)

### Règles de passage MCD &rarr; MLD appliquées
* **Associations `(1,1)` – `(0,N)`** : L'identifiant de l'entité côté `0,N` migre comme clé étrangère (`#`) du côté `1,1` (`#id_agence` dans `COMPTE`, `#id_compte` dans `HISTORIQUE_STATUT` et `MOUVEMENT`, `#id_client` dans `BENEFICIAIRE`, `#id_compte_source` dans `VIREMENT`, `#id_compte_dest` dans `CHEQUE`).
* **Associations `(0,1)` – `(0,N)`** : L'identifiant côté `0,N` migre comme clé étrangère facultative (`NULL` autorisé) côté `0,1` (`#id_compte_dest` et `#id_beneficiaire` dans `VIREMENT`, `#id_virement` et `#id_cheque` dans `MOUVEMENT`, `#id_virement` dans `TICKET_SUPPORT`).
* **Association porteuse `(0,N)` – `(1,N)` (`détient`)** : Devient la table associative `TITULARITE` dotée de la clé primaire composée `(<u>#id_client</u>, <u>#id_compte</u>)` et de ses trois attributs propres (`titulaire_principal`, `droit_consultation`, `droit_operation`).

![MLD Banque NÉOLIS](../schemas/MLD_banque_neolis.png)
*Figure 2 — Modèle Logique de Données (MLD) définitif de la Banque NÉOLIS.*

## 3.4 Dictionnaire des données et règles de gestion (`RG01` à `RG10`)
Le schéma physique (`postgresql/01_schema.sql`) déploie **10 tables** et **116 contraintes actives** (`PRIMARY KEY`, `FOREIGN KEY ... ON DELETE RESTRICT`, `UNIQUE` et `CHECK`) :

| Table | Rôle métier | Clé primaire | Clés étrangères (`RESTRICT`) | Contraintes métiers &amp; Règles de gestion |
| :--- | :--- | :--- | :--- | :--- |
| **`AGENCE`** | Référentiel des agences bancaires | `id_agence` | — | `code_interne` unique (`UK`), statut booléen `actif` |
| **`CLIENT`** | Fiche signalétique des clients | `id_client` | — | `email` unique (`UK`), `statut` dans `actif`, `suspendu`, `cloture` (**RG01**) |
| **`COMPTE`** | Comptes courants et épargne | `id_compte` | `#id_agence` | IBAN unique (`reference_bancaire`), `decouvert_autorise >= 0`, `statut` dans `actif`, `bloque`, `clos` (**RG02**) |
| **`TITULARITE`** | Lien N:N client-compte (comptes joints) | `(#id_client, #id_compte)` | `#id_client`, `#id_compte` | Gestion des droits fins (`droit_consultation`, `droit_operation`) (**RG03**) |
| **`HISTORIQUE_STATUT`** | Traçabilité des états de compte | `id_historique` | `#id_compte` | Conserve `ancien_statut`, `nouveau_statut`, horodatage et `auteur_technique` (**RG10**) |
| **`BENEFICIAIRE`** | Bénéficiaires externes enregistrés | `id_beneficiaire` | `#id_client` | Désactivation logique (`statut = 'inactif'`) sans casser l'historique (**RG04**) |
| **`VIREMENT`** | Ordres de virement internes/externes | `id_virement` | `#id_compte_source`, `#id_compte_dest`, `#id_beneficiaire` | `reference` et `cle_idempotence` uniques, `montant > 0`, `source != dest` (**RG05–RG07**) |
| **`CHEQUE`** | Remises de chèques et motifs de rejet | `id_cheque` | `#id_compte_dest` | `reference` unique, `montant > 0`, `statut` dans `en_attente`, `accepte`, `rejete` (**RG08**) |
| **`MOUVEMENT`** | Grand livre comptable en partie double | `id_mouvement` | `#id_compte`, `#id_virement`, `#id_cheque` | `sens` (`debit`/`credit`), `montant > 0`, exclusivité `id_virement` XOR `id_cheque` (**RG09**) |
| **`TICKET_SUPPORT`** | Suivi des réclamations clients | `id_ticket` | `#id_virement` (`SET NULL`) | `numero` unique, rattaché facultativement à un virement contesté |

![Schéma SQL créé dans DBeaver](../captures/1.2_00_schema_sql_cree.png)
*Figure 3 — Déploiement des 10 tables et des 116 contraintes d'intégrité dans DBeaver (`neolis_dev`).*

![Refus clé étrangère inexistante](../captures/1.2_05_refus_fk_client_inexistant.png)
*Figure 4 — Preuve de blocage par contrainte référentielle (`FOREIGN KEY`) lors de l'insertion d'un client inexistant (`T02`).*

## 3.5 Zone de quarantaine et contrôle qualité des flux (`staging`)
Conformément au §2.9 du cahier des charges, un schéma tampon isolé (`staging` dans `postgresql/11_staging_qualite.sql`) et une collection dédiée (`staging_evenements` dans MongoDB) interceptent les flux entrants imparfaits avant toute écriture dans les tables financières :

* **Résultat constaté sous `adm_dev`** : Sur 13 lignes de test injectées dans les tables de staging (`virement_import`, `beneficiaire_import`, `cheque_import`), la vue `staging.v_rapport_controle` a détecté et rejeté **10 lignes défectueuses** avec leur motif précis (`montant nul ou negatif`, `format de date invalide` pour `31/13/2026`, `doublon de cle d'idempotence`, `reference absente`, `identifiant client incoherent`, `compte source inexistant`), tout en laissant les tables financières `public.*` strictement intactes (`501` virements, `50` chèques, `80` bénéficiaires, `622` mouvements).

![Zone de staging PostgreSQL](../captures/1.2_09_staging_qualite_rejets.png)
*Figure 5 — Exécution de `postgresql/11_staging_qualite.sql` : détection des 10 anomalies en zone de staging sans altérer les tables financières.*

<div style="page-break-after: always;"></div>

# 4. Architecture technique et flux événementiels

## 4.1 Séparation des quatre environnements (`DEV`, `QUALIF`, `PRÉPROD`, `PROD`)
L'infrastructure Docker Compose du laboratoire orchestre deux moteurs de bases de données hébergeant chacun quatre bases logiques strictement cloisonnées (`neolis_dev`, `neolis_qualif`, `neolis_preprod`, `neolis_prod`), auxquelles s'ajoute la base isolée `neolis_restore` dédiée aux exercices de reprise.

![Architecture des environnements laboratoire](../schemas/architecture_environnements.png)
*Figure 6 — Architecture technique du laboratoire Docker (2 conteneurs hébergeant 8 bases logiques cloisonnées par droits).*

### Analyse critique : Séparation logique vs Séparation physique (8 conteneurs cibles)
* **Conformité et raison du choix retenu (`2 conteneurs / 8 bases logiques`)** : Conformément au §2.1 du cahier des charges (*« cette séparation peut être réalisée par bases logiques distinctes, utilisateurs distincts et configurations clairement nommées ; des conteneurs distincts renforcent l'isolation si les ressources disponibles le permettent. Il faut documenter les limites du choix retenu »*), la séparation a été réalisée par bases logiques distinctes et privilèges cloisonnés (`REVOKE CONNECT ON DATABASE ... FROM PUBLIC` et propriétaires dédiés `adm_dev`, `adm_qualif`, `adm_preprod`, `adm_prod`). Ce choix initial a été conservé car une migration tardive vers 8 conteneurs (bien que supportable sur le disque de 512 Go) aurait remis en cause l'ensemble des ports et preuves déjà validés.
* **Conséquence critique et limite majeure (Point de défaillance unique / SPOF)** : En mutualisant les 4 environnements sur une même instance moteur, **si l'un des deux conteneurs tombe en panne, plante ou est supprimé accidentellement, ce sont les 4 bases logiques liées à ce conteneur (`DEV`, `QUALIF`, `PRÉPROD` et `PROD`) qui meurent ou deviennent indisponibles simultanément**. De même, une surcharge CPU/RAM déclenchée en `DEV` dégrade directement les performances de `PROD`. C'est précisément cette vulnérabilité qui rend indispensable la **sauvegarde externe 3-2-1** hors conteneur.
* **Architecture cible en entreprise (8 conteneurs — Isolation physique et logique)** : En exploitation bancaire réelle, les 4 environnements sont déployés sur **8 conteneurs / serveurs dédiés** (`net_dev`, `net_qualif`, `net_preprod`, `net_prod` — 4 instances PostgreSQL sur les ports `5434`–`5437` + 4 instances MongoDB sur les ports `27018`–`27021`) afin d'éliminer tout risque de propagation d'incident.

![Architecture cible 8 conteneurs](../schemas/architecture_cible_8_conteneurs.png)
*Figure 7 — Architecture cible entreprise en 8 conteneurs isolés physiquement et logiquement (zéro SPOF entre DEV, QUALIF, PRÉPROD et PROD).*

![Matrice d'isolation 32 tests](../captures/1.1_22_matrice_isolation_32_tests.png)
*Figure 8 — Validation automatisée des 32 contrôles d'isolation inter-environnements (`scripts/test_isolation.sh`).*

## 4.2 Flux hybride PostgreSQL &harr; MongoDB et règle de publication post-COMMIT
PostgreSQL demeure l'unique source de vérité financière. **Aucun événement financier validé n'est publié vers MongoDB avant la confirmation du `COMMIT` transactionnel PostgreSQL.** Le chaînage entre le parcours utilisateur (MongoDB) et l'écriture comptable (PostgreSQL) est garanti par l'identifiant de corrélation (`correlation_id`) et la référence métier (`reference_pg`).

![Flux hybride PostgreSQL et MongoDB](../schemas/flux_pg_mongo.png)
*Figure 9 — Cinématique de publication post-COMMIT et de réconciliation asynchrone entre PostgreSQL et MongoDB.*

<div style="page-break-after: always;"></div>

# 5. Implémentation SQL et transactions bancaires (ACID)

## 5.1 Requêtes métiers, vues et fonctions (`postgresql/05_requetes_metier_1.3.sql`)
Afin de répondre aux besoins de consultation des conseillers clientèle et des auditeurs sans exposer directement la complexité des jointures relationnelles, trois objets métiers ont été créés et validés sur `neolis_dev` :

* **`v_service_clients`** : Vue consolidant par jointures externes (`LEFT JOIN`) l'ensemble des clients (y compris ceux ne détenant aucun compte actif), leurs comptes associés, les agences gestionnaires et les droits de titularité (`titulaire_principal`, `droit_consultation`, `droit_operation`).
* **`v_audit_operations`** : Vue consolidant l'intégralité du grand livre comptable (`MOUVEMENT`) en croisant les virements (`VIREMENT`), les remises de chèques (`CHEQUE`) et les agences concernées (`AGENCE`).
* **`total_virements_emis(p_id_compte, p_date_debut, p_date_fin)`** : Fonction PL/pgSQL (`RETURNS NUMERIC(15,2)`) calculant le cumul exact des virements validés émis par un compte sur une fenêtre temporelle donnée.

![Clients sans compte et comptes joints](../captures/1.3_01_clients_sans_compte.png)
*Figure 10 — Exécution de la requête de consultation client (`LEFT JOIN`) incluant les clients sans compte et les titulaires de comptes joints (`T03`).*

![Vues et fonction cumul virements](../captures/1.3_03_vue_support_et_fonction.png)
*Figure 11 — Interrogation de la vue `v_service_clients` et exécution de la fonction `total_virements_emis` dans DBeaver.*

## 5.2 Procédure transactionnelle `executer_virement` et garanties ACID
La procédure stockée `executer_virement` (`postgresql/06_transactions.sql`) constitue le cœur transactionnel du système bancaire. Elle garantit strictement les quatre propriétés **ACID** (*Atomicité, Cohérence, Isolation, Durabilité*) :

1. **Contrôle d'idempotence (`cle_idempotence`)** : Avant tout verrouillage ou débit, la procédure vérifie si la clé d'idempotence fournie a déjà été enregistrée dans `VIREMENT`. En cas de double soumission réseau, l'opération s'interrompt proprement avec un message d'information (`NOTICE`) sans créer de second mouvement.
2. **Verrouillage pessimiste ordonné (`SELECT ... FOR UPDATE`)** : Les lignes des deux comptes (`id_compte_source` et `id_compte_dest`) sont verrouillées exclusivement dans l'ordre croissant de leur identifiant (`LEAST` puis `GREATEST`), éliminant tout risque d'interblocage croisé (*deadlock*).
3. **Validation des règles métiers et de la provision** : Vérification que les deux comptes existent, sont au statut `'actif'`, sont distincts, que le montant est strictement positif et que la provision est suffisante (`solde + decouvert_autorise >= montant`).
4. **Double écriture comptable atomique (`COMMIT`)** : Insertion du virement validé, débit du compte source (`-montant`), crédit du compte destination (`+montant`) et insertion simultanée de deux écritures symétriques dans `MOUVEMENT` (`1 debit = 1 credit`).

![Cinématique transactionnelle ACID](../schemas/flux_virement_transactionnel.png)
*Figure 12 — Cinématique complète de contrôle d'idempotence, verrouillage ordonné, COMMIT et ROLLBACK de `executer_virement`.*

![Rapprochement virement et mouvements](../captures/2.1_03_rapprochement_virement_mouvements.png)
*Figure 13 — Validation du virement `VIR-EMMA-SAMI-001` (275,50 €) : soldes exacts (`724,50 €` et `375,50 €`) et équilibre débit/crédit dans `MOUVEMENT` (`T04`).*

## 5.3 Résistance aux échecs (`ROLLBACK`) et gestion de la concurrence
Cinq scénarios d'échec critiques (`postgresql/08_scenarios_echec.sql`) et un scénario de concurrence simultanée (`postgresql/09_concurrence.sql`) ont été exécutés et validés :

| Scénario testé | Condition déclenchée | Comportement PostgreSQL observé | État final des soldes (`9998` / `9999`) |
| :--- | :--- | :--- | :--- |
| **Double soumission (`T07`)** | Rejeu de `IDEM-EMMA-SAMI-001` | `NOTICE: Virement déjà exécuté... Aucun débit effectué.` | `724,50 €` / `375,50 €` (Intacts) |
| **Solde insuffisant (`T05`)** | Virement de `5 000,00 €` sur `724,50 €` | Exception levée &rarr; `ROLLBACK` intégral | `724,50 €` / `375,50 €` (Intacts) |
| **Échec intermédiaire (`T09`)** | Débit exécuté puis violation `CHECK` | Annulation atomique du débit intermédiaire | `724,50 €` / `375,50 €` (Intacts) |
| **Compte bloqué (`T06`)** | Compte source placé au statut `'bloque'` | Rejet immédiat avant écriture | `724,50 €` / `375,50 €` (Intacts) |
| **Destination inexistante** | Envoi vers compte `8888888` | Rejet contrôlé avec motif identifiable | `724,50 €` / `375,50 €` (Intacts) |

Lors du test de **concurrence (`T08`)**, deux sessions parallèles (`Session A` et `Session B`) tentent simultanément de débiter le même compte. La `Session B` est mise en attente par le verrou `FOR UPDATE` détenu par la `Session A` jusqu'au `COMMIT` de cette dernière, puis réévalue le solde réel mis à jour, empêchant toute création de découvert non autorisé.

![Refus compte bloqué et destination inexistante](../captures/2.1_18_refus_compte_bloque_et_dest_inexistante.png)
*Figure 14 — Preuve d'exécution sous `adm_dev` des scénarios de rejet et de protection transactionnelle (`08_scenarios_echec.sql`).*

![Blocage concurrent Session B](../captures/2.1_15_session_B_blocage_verrou.png)
*Figure 15 — Mise en attente transactionnelle de la Session B face au verrou exclusif détenu par la Session A (`T08`).*

<div style="page-break-after: always;"></div>

# 6. Implémentation documentaire MongoDB et audit NoSQL

## 6.1 Modèle documentaire et volumétrie (`mongodb/donnees_recette/`)
En complément du socle relationnel PostgreSQL, la base documentaire **MongoDB 7.0 (`neolis_dev`)** centralise les traces événementielles et les journaux d'audit à travers **6 collections** totalisant **51 719 documents** (générés de façon déterministe via `scripts/generate_mongo_data.py` avec `SEED=42` et importés par `mongodb/import_recette.sh`) :

| Collection MongoDB | Volume (`neolis_dev`) | Rôle fonctionnel &amp; Structure clé | Politique de conservation |
| :--- | :---: | :--- | :--- |
| **`evenements_navigation`** | **1 500 docs** | Parcours clients (`connexion`, `consultation_compte`, `virement_initie`), sous-document `appareil` (`type`, `os`), tableau `tags` et horodatage `BSON Date` | Consultation et analyse |
| **`historiques_operations`** | **2 docs** | Copie documentaire des virements validés, chaînée à PostgreSQL via `reference_pg` et `correlation_id` | Écriture post-`COMMIT` SQL |
| **`evenements_cheques`** | **2 docs** | Suivi documentaire des remises de chèques (`en_verification`, `accepte`) et agence de dépôt | Traçabilité des remises |
| **`journaux_audit`** | **211 docs** | Journal immuable des actions techniques et tentatives d'accès refusées (`utilisateur_technique`, `resultat`, `date_evenement`) | **Immuable (*Append-Only*)** |
| **`staging_evenements`** | **4 docs** | Zone de quarantaine des événements imparfaits (horodatage absent, date invalide `31/13/2026`, session manquante, doublon) | Quarantaine isolée (§2.9) |
| **`simulation_events_bonus`** | **50 000 docs** | Jeu volumétrique dédié à l'expérimentation bonus d'indexation (`COLLSCAN` vs `IXSCAN`) | Benchmark performance |

![Import volumes MongoDB](../captures/4.1_13_import_volumes_mongo_1500.png)
*Figure 16 — Import reproductible (`SEED=42`) et vérification des volumes des collections dans MongoDB `neolis_dev`.*

## 6.2 Requêtes MQL, projections et détection d'anomalies (`mongodb/requetes_mql.js`)
L'ensemble des requêtes MQL d'investigation a été consolidé et commenté dans `mongodb/requetes_mql.js` :

* **Filtrage multi-critères et projections (`T14`, `T18`)** : Recherche par `id_client`, identifiant de session (`SESS-EMMA-01`), plage de dates typées `BSON Date` (`$gte`, `$lte`), canal d'origine et sous-champ imbriqué (`"appareil.type": "desktop"`), combinée à une projection stricte (`{ _id: 0, id_evenement: 1, type_evenement: 1, date_evenement: 1, correlation_id: 1 }`) et un tri chronologique `.sort({ date_evenement: 1 })`.
* **Détection automatique d'anomalie de sécurité (`T15`)** : Comptage sans pipeline d'agrégation via `countDocuments()` des accès refusés (`resultat: "refuse"`) sur une fenêtre glissante de **10 minutes**. Le profil `role_stagiaire` totalise **6 tentatives refusées** (au-dessus du seuil d'alerte de **5 refus**), déclenchant immédiatement `[ALERTE DECLENCHEE]`, tandis que `role_admin_labo` (2 refus) demeure sous le seuil critique.

![Détection anomalie audit MongoDB](../captures/4.2_05_mql_alerte_anomalie_5_refus.png)
*Figure 17 — Comptage MQL des accès refusés sur 10 minutes et déclenchement de l'alerte de sécurité sur `role_stagiaire` (`T15`).*

![Traçabilité croisée](../captures/4.2_06_mql_tracabilite_croisee_correlation.png)
*Figure 18 — Reconstitution de la chaîne complète de corrélation `CORR-EMMA-275` reliant navigation, audit et virement `VIR-EMMA-SAMI-001` (`T18`).*

<div style="page-break-after: always;"></div>

# 7. Administration, sécurité et principe du moindre privilège

## 7.1 Stratégie de durcissement et révocation des droits par défaut
Pour éliminer définitivement la cause racine de l'incident initial (accès direct et droits destructifs accordés à un profil non habilité), une politique stricte de **moindre privilège (RBAC)** a été appliquée sur les deux moteurs (`postgresql/10_roles_permissions.sql` et `mongodb/01_roles_permissions_mongo.js`) :

1. **Révocation systématique de `PUBLIC`** : Aucun utilisateur nouvellement créé ne dispose du droit de connexion (`CONNECT`) ni de lecture/écriture par défaut.
2. **Cloisonnement par environnement** : Les rôles applicatifs et de développement sont strictement cantonnés à `neolis_dev` ; toute tentative de connexion à `neolis_qualif`, `neolis_preprod` ou `neolis_prod` est rejetée par le moteur.
3. **Séparation des tâches (*Segregation of Duties*)** : Aucun rôle métier ne cumule à la fois le développement, l'exécution financière et la modification des journaux d'audit.

## 7.2 Matrice des habilitations PostgreSQL et MongoDB

| Rôle technique | Périmètre | `SELECT` / `find` | `INSERT` | `UPDATE` | `DELETE` / `DROP` | Exécution `executer_virement` |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| **`role_admin_labo`** | Administration labo | Autorisé | Autorisé | Autorisé | Encadré | Autorisé |
| **`role_service_client`** | Support &amp; vues clients | Autorisé | Interdit | Interdit | Interdit | Interdit |
| **`role_operateur`** | Opérations bancaires | Autorisé | Autorisé (`CHEQUE`) | Interdit | Interdit | Autorisé |
| **`role_auditeur`** | Contrôle &amp; conformité | Autorisé | Interdit | Interdit | Interdit | Interdit |
| **`role_dev`** | Développement `DEV` | Autorisé (`DEV`) | Autorisé (`DEV`) | Autorisé (`DEV`) | Interdit sur tables financières | Autorisé (`DEV`) |
| **`role_stagiaire`** | Consultation `DEV` seule | Autorisé (`DEV`) | Interdit | Interdit | Interdit (`DROP`/`DELETE` bloqués) | Interdit |
| **`role_ecriture_audit_seule`** *(Mongo)* | Journal `journaux_audit` | Autorisé (`find`) | Autorisé (`insert`) | Interdit (`Unauthorized`) | Interdit (`Unauthorized`) | Non applicable |

![Refus UPDATE stagiaire PostgreSQL](../captures/3.1_03_pg_stagiaire_update_refuse.png)
*Figure 19 — Blocage immédiat d'une tentative de modification de solde (`UPDATE COMPTE`) par `role_stagiaire` (`T13`).*

![Refus modification audit MongoDB](../captures/3.1_06_mongo_refus_insertion_et_modification_audit.png)
*Figure 20 — Preuve d'immuabilité (*Append-Only*) du journal d'audit MongoDB : rejet de toute modification ou suppression.*

<div style="page-break-after: always;"></div>

# 8. Exploitation, sauvegardes 3-2-1 et reprise après sinistre (PRA)

## 8.1 Stratégie de sauvegarde 3-2-1 et objectifs RTO / RPO
Pour garantir qu'aucune perte de données comparable à l'incident d'origine ne puisse se reproduire, une politique complète de sauvegarde et de restauration a été automatisée (`scripts/backup_postgres.sh`, `scripts/backup_mongo.sh`, `scripts/restore_postgres.sh` et `scripts/restore_mongo.sh`) :

* **3 copies des données** :
  1. Données actives dans les volumes Docker persistants (`postgres_data`, `mongo_data`).
  2. Export logique horodaté hors conteneur (`sauvegardes/postgresql/` et `sauvegardes/mongodb/`).
  3. Réplication externe indépendante (`sauvegardes/copie_externe/postgresql/` et `sauvegardes/copie_externe/mongodb/`).
* **Contrôle d'intégrité cryptographique (SHA-256)** : Chaque archive PostgreSQL (`pg_dump -Fc`, **629 Ko**) est accompagnée de son empreinte **SHA-256** vérifiée automatiquement (`sha256sum -c`) avant toute opération de restauration. L'archive MongoDB (`mongodump`, **11 Mo**) sauvegarde intégralement les **6 collections (51 719 documents)** et leurs index.
* **Mesure des objectifs RTO / RPO** :
  * **RPO cible : 24 heures** &rarr; Soutenu par une exécution nocturne planifiée à 02h00 avec rétention sur 7 jours glissants.
  * **RTO cible : 2 heures (7 200 secondes)** &rarr; Largement dépassé : la reconstruction complète des deux bases a été chronométrée à **8 secondes** lors de l'exercice PRA.

![Sauvegarde et restauration PostgreSQL](../captures/5.1_06_pg_backup_restore_et_controles_finaux.png)
*Figure 21 — Sauvegarde `pg_dump` (629 Ko, empreinte SHA-256 OK), restauration vers `neolis_restore`, validation des 116 contraintes actives et exécution du virement témoin (`T19`).*

![Sauvegarde et restauration MongoDB](../captures/5.1_05_mongo_backup_restore_51719_docs.png)
*Figure 22 — Sauvegarde `mongodump` et restauration complète des 6 collections MongoDB (51 719 documents, 0 échec) (`T20`).*

## 8.2 Simulation d'incident (Partie 5.2) et stratégies de suppression métier
Lors de l'exercice de sinistre simulé (`scripts/simulation_incident_5_2.sh`) exécuté sur la base cible isolée `neolis_restore` :

1. **Destruction simulée** : Suppression volontaire de la table `VIREMENT` (en cascade avec `MOUVEMENT`) côté PostgreSQL et de la collection `historiques_operations` côté MongoDB.
2. **Reconstruction autonome** : Restauration intégrale depuis `sauvegardes/copie_externe/` en **8 secondes**, suivie de la vérification automatique des volumes (`502` virements, `624` mouvements, `51 719` documents MongoDB) et des vues métiers.
3. **Incident technique rencontré et résolu** : Lors du premier test, une session DBeaver ouverte sur `neolis_restore` bloquait l'instruction `DROP DATABASE`. L'ajout de `DROP DATABASE IF EXISTS neolis_restore WITH (FORCE);` dans `scripts/restore_postgres.sh` a permis une reprise autonome sans blocage.

![Simulation incident PRA](../captures/5.2_01_simulation_incident_et_reprise.png)
*Figure 23 — Exécution de la simulation d'incident (`simulation_incident_5_2.sh`) et reconstruction complète en 8 secondes.*

### Stratégies différenciées de suppression métier (`postgresql/13_suppressions_metier.sql`)
1. **Brouillon de bénéficiaire** : Suppression physique (`DELETE`) autorisée tant qu'aucun virement n'y est rattaché.
2. **Client sans lien historique** : Suppression physique (`DELETE`) autorisée uniquement en l'absence de compte ou d'opération (`ON DELETE RESTRICT`).
3. **Compte clôturé** : Interdiction de suppression physique ; désactivation logique par passage au statut `'clos'` (`UPDATE`).
4. **Écriture financière validée** : Suppression physique strictement interdite (`permission denied`) ; toute erreur comptable est corrigée par **contrepassation** (virement inverse traçable).
5. **Événement d'audit** : Conservation immuable (`permission denied` sur `DELETE`).

![Suppressions métier contrôlées](../captures/5.2_02_suppressions_metier_controlees.png)
*Figure 24 — Validation SQL des 5 politiques de suppression métier et du mécanisme de contrepassation comptable (`T11`).*

<div style="page-break-after: always;"></div>

# 9. Performances, qualité et réconciliation inter-moteurs

## 9.1 Benchmark d'indexation PostgreSQL sur 50 000 lignes (`12_performance_index.sql`)
Une table isolée `simulation_perf` peuplée de **50 000 mouvements** a permis de mesurer l'impact réel de l'index B-Tree `idx_sim_client` via `EXPLAIN (ANALYZE, BUFFERS)` :

| Scénario mesuré (`simulation_perf` — 50 000 lignes) | Plan d'exécution choisi | Blocs lus (`Buffers`) | Temps d'exécution | Gain observé |
| :--- | :--- | :---: | :---: | :---: |
| **Recherche ciblée client (Avant index)** | `Seq Scan` (balayage complet) | **417 blocs** | **5,268 ms** | Référence |
| **Recherche ciblée client (Après `idx_sim_client`)** | `Bitmap Index Scan` + `Heap Scan` | **52 blocs** | **0,132 ms** | **x40 plus rapide** (8x moins d'I/O) |
| **Requête peu sélective (50 % de la table)** | `Seq Scan` (index ignoré) | 417 blocs | ~6,1 ms | L'optimiseur évite le surcoût index |

![Avant index Seq Scan](../captures/3.2_01_pg_sans_index_seq_scan.png)
*Figure 25 — Plan d'exécution PostgreSQL avant indexation : balayage séquentiel complet (417 blocs lus, 5,268 ms) (`T17`).*

![Après index Bitmap Scan](../captures/3.2_02_pg_avec_index_bitmap_scan.png)
*Figure 26 — Plan d'exécution PostgreSQL après création de `idx_sim_client` : accès ciblé (52 blocs lus, 0,132 ms) (`T17`).*

## 9.2 Bonus MongoDB : Indexation sur 50 000 documents (`02_bonus_performance_mongo.js`)
L'expérimentation bonus sur la collection `simulation_events_bonus` (**50 000 documents**) confirme le même comportement sur NoSQL :

* **Sans index (`COLLSCAN`)** : Parcours complet des **50 000 documents** (`totalDocsExamined: 50000`) en **24 ms**.
* **Avec index `{ id_client: 1 }` (`IXSCAN`)** : Lecture ciblée des seuls **46 documents** correspondants (`totalDocsExamined: 46`) en **1 ms** (gain **x24**).

![Bonus MongoDB avant/après index](../captures/3.2_07_bonus_mongo_avant_apres_index.png)
*Figure 27 — Comparaison `executionStats()` sous `mongosh` sur 50 000 documents : passage de 50 000 à 46 documents examinés.*

## 9.3 Réconciliation inter-moteurs PostgreSQL / MongoDB (`scripts/reconciliation_pg_mongo.sh`)
Le script `reconciliation_pg_mongo.sh` rapproche les opérations documentaires enregistrées dans `historiques_operations` (MongoDB) avec le grand livre PostgreSQL (`VIREMENT`), **sans jamais modifier les soldes financiers SQL**. Lors du test avec deux écarts injectés (`T16`), le script a immédiatement détecté et signalé :

1. Un document fantôme (`VIR-FAUX-999` absent de PostgreSQL) &rarr; mise en quarantaine.
2. Une divergence de montant sur `VIR-EMMA-SAMI-001` (`9999.99 €` dans MongoDB contre `275.50 €` dans PostgreSQL) &rarr; alignement documentaire sur la source de vérité SQL.

![Rapport réconciliation PG/Mongo](../captures/3.2_04_rapport_reconciliation_pg_mongo.png)
*Figure 28 — Détection automatique des divergences documentaires entre MongoDB et PostgreSQL (`T16`).*

<div style="page-break-after: always;"></div>

# 10. Bilan de recette, limites assumées et réponse à la question finale

## 10.1 Synthèse de la recette fonctionnelle et technique (`tests/scenarios_recette.md`)
L'ensemble des **20 scénarios obligatoires (`T01` à `T20`)** a été exécuté et validé avec un taux de réussite de **100 % (20/20)** :

* **13 scénarios nominaux validés** (`T01`, `T03`, `T04`, `T08`, `T10`, `T12`, `T14`, `T15`, `T16`, `T17`, `T18`, `T19`, `T20`).
* **7 scénarios de refus attendus validés** (`T02`, `T05`, `T06`, `T07`, `T09`, `T11`, `T13`), prouvant l'efficacité des verrous transactionnels, référentiels et de contrôle d'accès.
* **Décision motivée de mise en service** : **AVIS FAVORABLE** pour la mise en service du laboratoire reconstruit, assorti de la réserve explicite relative à l'irréversibilité des données historiques antérieures aux sauvegardes.

## 10.2 Limites techniques connues et axes d'amélioration
Par rigueur d'ingénierie, les limites suivantes du laboratoire sont explicitement documentées :

1. **Mutualisation des instances en laboratoire (SPOF)** : Les 8 bases logiques partagent 2 conteneurs Docker ; une panne d'un conteneur interrompt simultanément les 4 environnements associés (à déployer sur 8 conteneurs/serveurs isolés en production, Figure 7).
2. **Stockage externe sur le même disque hôte** : `sauvegardes/copie_externe/` est séparé logiquement mais réside sur le même support physique (à externaliser vers un stockage objet distant S3/MinIO immuable en production).
3. **Environnements `QUALIF`, `PRÉPROD` et `PROD` vides de données métiers** : Conformément au périmètre de recette, le peuplement complet a été concentré sur `neolis_dev` et validé par restauration sur `neolis_restore`, tandis que `QUALIF`, `PRÉPROD` et `PROD` démontrent l'isolation des droits.
4. **Persistence des virements refusés et triggers d'historisation** : Les virements rejetés lèvent une exception transactionnelle (tracée dans les journaux d'audit) sans créer de ligne `refuse` dans `VIREMENT` ; de même, le jeu de données aléatoire initial comporte 85 comptes sous découvert.
5. **Supervision et alertes** : Les alertes de sécurité et de sauvegarde sont journalisées en sortie console et fichiers `.log` (à raccorder à un système de supervision centralisé Prometheus / Alertmanager en production).

## 10.3 Réponse à la question finale : Prévention du retour du stagiaire
> **Question :** *Si le même stagiaire revenait demain avec les accès qui lui sont légitimement nécessaires, quelles protections techniques et organisationnelles empêcheraient une répétition de l'incident ?*

Six verrous complémentaires techniques et organisationnels empêchent désormais toute répétition de l'incident :

1. **Cloisonnement strict des environnements (`DEV` uniquement)** : Le compte `role_stagiaire` n'a aucun privilège `CONNECT` sur `neolis_qualif`, `neolis_preprod` ni `neolis_prod`. Une erreur commise en `DEV` reste strictement confinée à cet environnement.
2. **Application du moindre privilège (`SELECT` seul)** : Dans `neolis_dev`, `role_stagiaire` dispose uniquement du droit de lecture (`SELECT`). Toute tentative de `DELETE`, `UPDATE`, `TRUNCATE` ou `DROP TABLE` est rejetée nativement par PostgreSQL (`ERROR: permission denied`).
3. **Immuabilité comptable et intégrité référentielle (`RESTRICT`)** : Les tables financières (`COMPTE`, `VIREMENT`, `MOUVEMENT`) interdisent toute suppression en cascade, et toute correction comptable impose une écriture inverse de contrepassation.
4. **Journalisation infalsifiable et alerte automatique** : Toute tentative d'action interdite est enregistrée dans `journaux_audit` (collection MongoDB en mode *Append-Only* sans droit `update` ni `delete`), et un seuil de **5 accès refusés en 10 minutes** déclenche immédiatement une alerte vers l'équipe sécurité.
5. **Sauvegardes externes 3-2-1 automatisées et vérifiées** : Même en cas de sinistre sur un environnement, les sauvegardes quotidiennes vérifiées par empreinte **SHA-256** garantissent une reconstruction complète en **8 secondes** (pour un RTO cible de 2 heures).
6. **Gouvernance et revue par les pairs** : Aucun script SQL ou changement de schéma ne peut être déployé en `PRÉPROD` ou `PROD` sans validation par revue de code (`Git`), exécution préalable en `QUALIF` et déploiement par un compte d'exploitation habilité.

## 10.4 Mention des outils d'assistance utilisés
Conformément aux consignes de rigueur documentaire, l'architecture, les scripts SQL/MQL/Bash et la structuration de ce rapport ont été conçus et vérifiés avec l'assistance de modèles d'intelligence artificielle générative (**Google Gemini** et **Claude**), utilisés comme copilotes de vérification syntaxique, d'analyse critique et de structuration documentaire. L'ensemble des commandes, benchmarks, captures d'écran et restaurations a été intégralement exécuté et validé par l'auteur sur son environnement local.