-- =========================================================================
-- BANQUE NEOLIS - PARTIE 2 : SCENARIOS D'ECHEC ET ROLLBACK (08_scenarios_echec.sql)
-- =========================================================================

-- -------------------------------------------------------------------------
-- SCENARIO 2 : ECHEC PAR IDEMPOTENCE (Double demande)
-- -------------------------------------------------------------------------
CALL executer_virement('IDEM-EMMA-SAMI-001', 9998, 9999, 275.50, 'VIR-EMMA-SAMI-001');

SELECT '2_APRES_DOUBLE_DEMANDE' AS etape, id_compte, solde 
FROM COMPTE WHERE id_compte IN (9998, 9999) ORDER BY id_compte;

-- -------------------------------------------------------------------------
-- SCENARIO 3 : ECHEC PAR SOLDE INSUFFISANT (Refus métier)
-- -------------------------------------------------------------------------
DO $$
BEGIN
    CALL executer_virement('IDEM-EMMA-SAMI-002', 9998, 9999, 5000.00, 'VIR-EMMA-SAMI-002');
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'REFUS SOLDE INSUFFISANT CAPTURE : %', SQLERRM;
END $$;

SELECT '3_APRES_ECHEC_SOLDE' AS etape, id_compte, solde 
FROM COMPTE WHERE id_compte IN (9998, 9999) ORDER BY id_compte;

SELECT count(*) AS nb_virements_refuses FROM VIREMENT WHERE reference = 'VIR-EMMA-SAMI-002';

-- -------------------------------------------------------------------------
-- SCENARIO 4 : ECHEC INTERMEDIAIRE EN COURS DE TRANSACTION (Atomicité)
-- -------------------------------------------------------------------------
DO $$
BEGIN
    -- Étape A : Débit temporaire d'Emma (-200.00 €)
    UPDATE COMPTE SET solde = solde - 200.00 WHERE id_compte = 9998;
    
    -- Étape B : Panne/Erreur simulée avant de créditer Sami (montant négatif interdit)
    INSERT INTO MOUVEMENT (sens, montant, type_mouvement, id_compte) 
    VALUES ('credit', -50.00, 'erreur_simulee', 9999);
EXCEPTION WHEN OTHERS THEN
    -- PostgreSQL annule automatiquement l'UPDATE de l'étape A (ROLLBACK du sous-bloc)
    RAISE NOTICE 'ECHEC INTERMEDIAIRE CAPTURE (ROLLBACK EFFECTUE) : %', SQLERRM;
END $$;

SELECT '4_APRES_ECHEC_INTERMEDIAIRE' AS etape, id_compte, solde 
FROM COMPTE WHERE id_compte IN (9998, 9999) ORDER BY id_compte;
-- SCENARIO 5 : COMPTE SOURCE BLOQUE
BEGIN;
UPDATE COMPTE SET statut = 'bloque' WHERE id_compte = 9998;
DO $$
BEGIN
CALL executer_virement('IDEM-BLOQUE-001', 9998, 9999, 10.00, 'VIR-BLOQUE-001');
EXCEPTION WHEN OTHERS THEN
RAISE NOTICE 'REFUS COMPTE BLOQUE CAPTURE : %', SQLERRM;
END $$;
ROLLBACK;
SELECT '5_APRES_REFUS_BLOQUE' AS etape, id_compte, solde, statut FROM COMPTE WHERE id_compte IN (9998, 9999) ORDER BY id_compte;

-- SCENARIO 6 : COMPTE DESTINATION INEXISTANT
DO $$
BEGIN
CALL executer_virement('IDEM-DEST-INCONNUE-001', 9998, 8888888, 10.00, 'VIR-DEST-001');
EXCEPTION WHEN OTHERS THEN
RAISE NOTICE 'REFUS DESTINATION INEXISTANTE CAPTURE : %', SQLERRM;
END $$;
SELECT '6_APRES_REFUS_DESTINATION' AS etape, id_compte, solde FROM COMPTE WHERE id_compte IN (9998, 9999) ORDER BY id_compte;
