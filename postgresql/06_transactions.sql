-- ========================================================================
-- BANQUE NEOLIS - PARTIE 2 : VIREMENTS TRANSACTIONNELS ET CONCURRENCE
-- =========================================================================

DROP PROCEDURE IF EXISTS executer_virement(VARCHAR, INT, INT, NUMERIC, VARCHAR, VARCHAR);

CREATE OR REPLACE PROCEDURE executer_virement(
    p_cle_idempotence VARCHAR,
    p_id_compte_source INT,
    p_id_compte_dest INT,
    p_montant NUMERIC,
    p_reference VARCHAR
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_solde_source NUMERIC;
    v_decouvert_source NUMERIC;
    v_statut_source VARCHAR;
    v_statut_dest VARCHAR;
    v_id_virement_existant INT;
    v_id_virement INT;
BEGIN
    IF p_id_compte_source = p_id_compte_dest THEN
        RAISE EXCEPTION 'Le compte source et le compte destination doivent être différents.';
    END IF;

    IF p_montant IS NULL OR p_montant <= 0 THEN
        RAISE EXCEPTION 'Le montant doit être strictement positif.';
    END IF;

    SELECT id_virement INTO v_id_virement_existant
    FROM VIREMENT WHERE cle_idempotence = p_cle_idempotence;

    IF FOUND THEN
        RAISE NOTICE 'Virement déjà exécuté avec la clé %. Aucun débit effectué.', p_cle_idempotence;
        RETURN;
    END IF;

    IF p_id_compte_source < p_id_compte_dest THEN
        SELECT solde, decouvert_autorise, statut INTO v_solde_source, v_decouvert_source, v_statut_source
        FROM COMPTE WHERE id_compte = p_id_compte_source FOR UPDATE;
        
        SELECT statut INTO v_statut_dest
        FROM COMPTE WHERE id_compte = p_id_compte_dest FOR UPDATE;
    ELSE
        SELECT statut INTO v_statut_dest
        FROM COMPTE WHERE id_compte = p_id_compte_dest FOR UPDATE;
        
        SELECT solde, decouvert_autorise, statut INTO v_solde_source, v_decouvert_source, v_statut_source
        FROM COMPTE WHERE id_compte = p_id_compte_source FOR UPDATE;
    END IF;

    IF v_statut_source IS NULL OR v_statut_dest IS NULL THEN
        RAISE EXCEPTION 'Compte source ou destination inexistant.';
    END IF;

    IF v_statut_source != 'actif' THEN
        RAISE EXCEPTION 'Compte source bloqué ou clos. Opération interdite.';
    END IF;

    IF v_statut_dest != 'actif' THEN
        RAISE EXCEPTION 'Compte destination bloqué ou clos. Opération interdite.';
    END IF;

    IF (v_solde_source + COALESCE(v_decouvert_source, 0)) < p_montant THEN
        RAISE EXCEPTION 'Solde insuffisant. Disponible: %, Demandé: %', (v_solde_source + COALESCE(v_decouvert_source, 0)), p_montant;
    END IF;

    BEGIN
        INSERT INTO VIREMENT (reference, cle_idempotence, montant, devise, statut, date_creation, date_execution, id_compte_source, id_compte_dest)
        VALUES (p_reference, p_cle_idempotence, p_montant, 'EUR', 'valide', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, p_id_compte_source, p_id_compte_dest)
        RETURNING id_virement INTO v_id_virement;
    EXCEPTION 
        WHEN unique_violation THEN
            RAISE NOTICE 'Doublon simultané intercepté pour la clé %. Aucun débit effectué.', p_cle_idempotence;
            RETURN;
    END;

    UPDATE COMPTE SET solde = solde - p_montant WHERE id_compte = p_id_compte_source;
    INSERT INTO MOUVEMENT (sens, montant, type_mouvement, id_compte, id_virement) 
    VALUES ('debit', p_montant, 'virement_emis', p_id_compte_source, v_id_virement);

    UPDATE COMPTE SET solde = solde + p_montant WHERE id_compte = p_id_compte_dest;
    INSERT INTO MOUVEMENT (sens, montant, type_mouvement, id_compte, id_virement) 
    VALUES ('credit', p_montant, 'virement_recu', p_id_compte_dest, v_id_virement);

    RAISE NOTICE 'Virement % exécuté avec succès. Montant: %', p_reference, p_montant;
END;
$$;