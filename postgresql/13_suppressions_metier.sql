-- 1. Brouillon de bénéficiaire -> DELETE autorisé
INSERT INTO BENEFICIAIRE (id_beneficiaire, nom, reference_destination, statut, id_client)
VALUES (99901, 'Brouillon Test', 'FR7699999999999999999999999', 'actif', 9998);
DELETE FROM BENEFICIAIRE WHERE id_beneficiaire = 99901;

-- 2. Client sans aucun lien -> DELETE autorisé
INSERT INTO CLIENT (id_client, nom, prenom, email, statut)
VALUES (99902, 'Test', 'SansLien', 'sanslien@neolis.fr', 'actif');
DELETE FROM CLIENT WHERE id_client = 99902;

-- 3. Compte clôturé -> Pas de DELETE, passage au statut 'clos'
UPDATE COMPTE SET statut = 'clos' WHERE id_compte = 9999;
SELECT id_compte, reference_bancaire, solde, statut FROM COMPTE WHERE id_compte = 9999;

-- 4. Écriture financière validée -> DELETE bloqué, correction par contrepassation
SET ROLE role_service_client;
DELETE FROM MOUVEMENT WHERE id_mouvement = 1;
RESET ROLE;

UPDATE COMPTE SET statut = 'actif' WHERE id_compte = 9999;
CALL executer_virement('IDEM-CONTREPASSATION-01', 9999, 9998, 24.50, 'VIR-CONTREPASSATION-01');

-- 5. Événement d'audit -> DELETE bloqué
SET ROLE role_auditeur;
DELETE FROM HISTORIQUE_STATUT WHERE id_historique = 1;
RESET ROLE;
