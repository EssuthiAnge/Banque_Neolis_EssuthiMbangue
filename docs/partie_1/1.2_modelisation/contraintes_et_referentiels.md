# Contraintes d'intégrité et données de référence – Banque NÉOLIS

## 1. Données de référence (`02_referentiels.sql`)
Les données de référence constituent le socle organisationnel fixe avant toute ouverture de compte client :
- **Table `AGENCE` :** Contient les 5 agences bancaires de NÉOLIS (`AG-PAR-01` à `AG-LIL-05`), incluant leur statut d'activité (`actif = TRUE/FALSE`, permettant de conserver l'historique d'une agence fermée sans casser les comptes rattachés).

## 2. Explication des clés étrangères (`FOREIGN KEY`) et politiques de suppression

| Table enfant | Colonne FK | Table parente | Politique `ON DELETE` | Justification métier |
| :--- | :--- | :--- | :--- | :--- |
| `COMPTE` | `id_agence` | `AGENCE` | `RESTRICT` | Interdit de supprimer une agence tant qu'elle gère au moins un compte. |
| `TITULARITE` | `id_client` | `CLIENT` | `RESTRICT` | Empêche la suppression d'un client détenant encore des comptes. |
| `TITULARITE` | `id_compte` | `COMPTE` | `RESTRICT` | Empêche la suppression d'un compte tant que des titulaires y sont rattachés. |
| `HISTORIQUE_STATUT` | `id_compte` | `COMPTE` | `CASCADE` | L'historique de statut appartient exclusivement au cycle de vie du compte. |
| `BENEFICIAIRE` | `id_client` | `CLIENT` | `CASCADE` | Le carnet de bénéficiaires est propre au client. |
| `VIREMENT` | `id_compte_source` | `COMPTE` | `RESTRICT` | Garantit la traçabilité comptable : un compte émetteur ne peut jamais être effacé. |
| `VIREMENT` | `id_compte_dest` | `COMPTE` | `RESTRICT` | Garantit la traçabilité du compte bénéficiaire interne (facultatif si virement externe). |
| `VIREMENT` | `id_beneficiaire` | `BENEFICIAIRE` | `RESTRICT` | Interdit de supprimer un bénéficiaire déjà utilisé dans un ordre de virement. |
| `CHEQUE` | `id_compte_dest` | `COMPTE` | `RESTRICT` | Conserve la trace du compte bénéficiaire de la remise de chèque. |
| `MOUVEMENT` | `id_compte` | `COMPTE` | `RESTRICT` | Protège le grand livre comptable contre toute suppression d'écriture. |
| `MOUVEMENT` | `id_virement` | `VIREMENT` | `RESTRICT` | Relie un mouvement de virement à son ordre d'origine. |
| `MOUVEMENT` | `id_cheque` | `CHEQUE` | `RESTRICT` | Relie un mouvement de chèque à la remise validée. |
| `TICKET_SUPPORT` | `id_virement` | `VIREMENT` | `SET NULL` | Conserve le ticket support même si un virement brouillon est purgé. |

## 3. Contraintes d'unicité (`UNIQUE`)
- **`AGENCE.code_interne` :** Identifie chaque agence de façon unique dans le système d'information.
- **`CLIENT.email` :** Empêche la création de doublons de profils clients sur la même adresse de connexion.
- **`COMPTE.reference_bancaire` :** Garantit l'unicité mondiale de chaque IBAN/référence de compte.
- **`VIREMENT.reference` :** Assure un numéro de suivi unique pour chaque ordre de virement.
- **`VIREMENT.cle_idempotence` :** Protège contre les doubles exécutions lors d'un renvoi réseau ou d'un double-clic utilisateur.
- **`CHEQUE.reference` :** Évite qu'un même chèque soit encaissé deux fois.
- **`TICKET_SUPPORT.numero` :** Garantit un identifiant unique de suivi pour le service support.

## 4. Contrôles de montants et règles métier (`CHECK`)
- **`VIREMENT.montant > 0` :** Interdit tout virement d'un montant nul ou négatif.
- **`CHEQUE.montant > 0` :** Interdit toute remise de chèque d'un montant nul ou négatif.
- **`MOUVEMENT.montant > 0` :** Le signe comptable est porté par la colonne `sens` (`debit` ou `credit`), le montant reste strictement positif.
- **`COMPTE.decouvert_autorise >= 0` :** Interdit un plafond de découvert négatif.
- **`chk_vir_comptes_differents` (`id_compte_source <> id_compte_dest`) :** Empêche un compte de s'auto-virer des fonds.
- **`chk_vir_destination` :** Exige qu'au moins une destination soit renseignée (`id_compte_dest`, `id_beneficiaire` ou `reference_dest_saisie`).
- **`chk_mvt_source` :** Contrainte d'exclusion garantissant qu'un mouvement provient **soit** d'un virement (`id_virement IS NOT NULL AND id_cheque IS NULL`), **soit** d'un chèque (`id_virement IS NULL AND id_cheque IS NOT NULL`), jamais des deux simultanément.

## 5. Contrôles des statuts et domaines de valeurs (`CHECK ... IN`)
- **`CLIENT.statut` :** `('actif', 'suspendu', 'cloture')`
- **`COMPTE.type_compte` :** `('courant', 'epargne', 'joint')`
- **`COMPTE.statut` :** `('actif', 'bloque', 'clos')`
- **`BENEFICIAIRE.statut` :** `('actif', 'desactive')`
- **`VIREMENT.statut` :** `('en_attente', 'valide', 'refuse', 'annule')`
- **`CHEQUE.statut` :** `('depose', 'en_verification', 'accepte', 'rejete')`
- **`MOUVEMENT.sens` :** `('debit', 'credit')`
- **`TICKET_SUPPORT.statut` :** `('ouvert', 'en_cours', 'ferme')`
