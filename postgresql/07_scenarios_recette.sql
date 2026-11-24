-- =========================================================================
-- BANQUE NEOLIS - PARTIE 2 : SCENARIOS DE RECETTE ET TESTS (07_scenarios_recette.sql)
-- =========================================================================

-- -------------------------------------------------------------------------
-- SCENARIO 1 : VIREMENT REUSSI (Emma Laurent -> Sami Bensaïd)
-- -------------------------------------------------------------------------

-- 1. Nettoyage des données précédentes
DELETE FROM MOUVEMENT WHERE id_compte IN (9998, 9999);
DELETE FROM VIREMENT WHERE id_compte_source IN (9998, 9999) OR id_compte_dest IN (9998, 9999);
DELETE FROM TITULARITE WHERE id_compte IN (9998, 9999);
DELETE FROM COMPTE WHERE id_compte IN (9998, 9999);
DELETE FROM CLIENT WHERE id_client IN (9998, 9999);

-- 2. Création des clients et comptes du scénario
INSERT INTO CLIENT (id_client, nom, prenom, email, statut) VALUES (9998, 'Laurent', 'Emma', 'emma@test.fr', 'actif');
INSERT INTO CLIENT (id_client, nom, prenom, email, statut) VALUES (9999, 'Bensaïd', 'Sami', 'sami@test.fr', 'actif');

INSERT INTO COMPTE (id_compte, reference_bancaire, type_compte, statut, solde, id_agence) 
VALUES (9998, 'FR7611111111111111111111111', 'courant', 'actif', 1000.00, 1);
INSERT INTO COMPTE (id_compte, reference_bancaire, type_compte, statut, solde, id_agence) 
VALUES (9999, 'FR7622222222222222222222222', 'courant', 'actif', 100.00, 1);

-- 3. VÉRIFICATION AVANT LE VIREMENT (Capture 1)
SELECT 'AVANT' as etape, id_compte, solde FROM COMPTE WHERE id_compte IN (9998, 9999) ORDER BY id_compte;

-- 4. APPEL DE LA PROCÉDURE (Virement de 275.50 €)
CALL executer_virement(
    'IDEM-EMMA-SAMI-001',
    9998,
    9999,
    275.50,
    'VIR-EMMA-SAMI-001'
);

-- 5. VÉRIFICATION APRÈS LE VIREMENT (Capture 2)
SELECT 'APRES' as etape, id_compte, solde FROM COMPTE WHERE id_compte IN (9998, 9999) ORDER BY id_compte;

-- 6. RAPPROCHEMENT VIREMENT / MOUVEMENTS (Capture 3)
SELECT 
    v.reference AS ref_virement,
    v.cle_idempotence,
    v.statut AS statut_virement,
    m.id_mouvement,
    m.id_compte,
    m.sens,
    m.montant,
    m.type_mouvement
FROM VIREMENT v
JOIN MOUVEMENT m ON v.id_virement = m.id_virement
WHERE v.reference = 'VIR-EMMA-SAMI-001'
ORDER BY m.id_mouvement;
