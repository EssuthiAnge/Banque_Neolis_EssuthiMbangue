# MLD définitif – Banque NÉOLIS

*Convention de notation : clé primaire **<u>soulignée</u>**, clé étrangère précédée d'un **`#`**.*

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

## Règles de passage MCD → MLD appliquées
- **Associations `(1,1)` – `(0,N)` :** L'identifiant de l'entité côté `0,N` migre comme clé étrangère (`#`) du côté `1,1` (`#id_agence` dans `COMPTE`, `#id_compte` dans `HISTORIQUE_STATUT` et `MOUVEMENT`, `#id_client` dans `BENEFICIAIRE`, `#id_compte_source` dans `VIREMENT`, `#id_compte_dest` dans `CHEQUE`).
- **Associations `(0,1)` – `(0,N)` :** L'identifiant côté `0,N` migre comme clé étrangère facultative (`NULL` autorisé) côté `0,1` (`#id_compte_dest` et `#id_beneficiaire` dans `VIREMENT`, `#id_virement` et `#id_cheque` dans `MOUVEMENT`, `#id_virement` dans `TICKET_SUPPORT`).
- **Association porteuse `(0,N)` – `(1,N)` (`détient`) :** Devient la table associative `TITULARITE` avec la clé primaire composée `(<u>#id_client</u>, <u>#id_compte</u>)` et ses 3 attributs propres (`titulaire_principal`, `droit_consultation`, `droit_operation`).
- **Contraintes d'intégrité :** Dans `VIREMENT`, la destination est soit un compte interne (`#id_compte_dest`), soit un bénéficiaire enregistré (`#id_beneficiaire`), soit une référence saisie (`reference_dest_saisie`). Dans `MOUVEMENT`, chaque écriture est liée exclusivement à un `#id_virement` ou à un `#id_cheque` (jamais les deux).
