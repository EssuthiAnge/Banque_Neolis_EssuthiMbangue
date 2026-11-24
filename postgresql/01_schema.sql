-- ==========================================
-- BANQUE NEOLIS - SCRIPT DE CREATION (01_schema.sql)
-- Conforme au MLD définitif (10 tables)
-- ==========================================

DROP TABLE IF EXISTS TICKET_SUPPORT CASCADE;
DROP TABLE IF EXISTS MOUVEMENT CASCADE;
DROP TABLE IF EXISTS CHEQUE CASCADE;
DROP TABLE IF EXISTS VIREMENT CASCADE;
DROP TABLE IF EXISTS BENEFICIAIRE CASCADE;
DROP TABLE IF EXISTS HISTORIQUE_STATUT CASCADE;
DROP TABLE IF EXISTS TITULARITE CASCADE;
DROP TABLE IF EXISTS COMPTE CASCADE;
DROP TABLE IF EXISTS CLIENT CASCADE;
DROP TABLE IF EXISTS AGENCE CASCADE;

-- 1. AGENCE
CREATE TABLE AGENCE (
    id_agence SERIAL PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    code_interne VARCHAR(20) UNIQUE NOT NULL,
    ville VARCHAR(100) NOT NULL,
    actif BOOLEAN DEFAULT TRUE NOT NULL
);

-- 2. CLIENT
CREATE TABLE CLIENT (
    id_client SERIAL PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    prenom VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    telephone VARCHAR(20),
    adresse TEXT,
    statut VARCHAR(20) NOT NULL CHECK (statut IN ('actif', 'suspendu', 'cloture')),
    date_entree DATE NOT NULL DEFAULT CURRENT_DATE
);

-- 3. COMPTE
CREATE TABLE COMPTE (
    id_compte SERIAL PRIMARY KEY,
    reference_bancaire VARCHAR(34) UNIQUE NOT NULL,
    devise CHAR(3) NOT NULL DEFAULT 'EUR',
    type_compte VARCHAR(20) NOT NULL CHECK (type_compte IN ('courant', 'epargne', 'joint')),
    statut VARCHAR(20) NOT NULL CHECK (statut IN ('actif', 'bloque', 'clos')),
    date_ouverture DATE NOT NULL DEFAULT CURRENT_DATE,
    solde NUMERIC(15,2) NOT NULL DEFAULT 0.00,
    decouvert_autorise NUMERIC(15,2) NOT NULL DEFAULT 0.00 CHECK (decouvert_autorise >= 0),
    id_agence INT NOT NULL,
    CONSTRAINT fk_compte_agence FOREIGN KEY (id_agence) REFERENCES AGENCE(id_agence) ON DELETE RESTRICT
);

-- 4. TITULARITE (Association N-N)
CREATE TABLE TITULARITE (
    id_client INT NOT NULL,
    id_compte INT NOT NULL,
    titulaire_principal BOOLEAN DEFAULT FALSE NOT NULL,
    droit_consultation BOOLEAN DEFAULT TRUE NOT NULL,
    droit_operation BOOLEAN DEFAULT FALSE NOT NULL,
    PRIMARY KEY (id_client, id_compte),
    CONSTRAINT fk_tit_client FOREIGN KEY (id_client) REFERENCES CLIENT(id_client) ON DELETE RESTRICT,
    CONSTRAINT fk_tit_compte FOREIGN KEY (id_compte) REFERENCES COMPTE(id_compte) ON DELETE RESTRICT
);

-- 5. HISTORIQUE_STATUT
CREATE TABLE HISTORIQUE_STATUT (
    id_historique SERIAL PRIMARY KEY,
    ancien_statut VARCHAR(20) NOT NULL,
    nouveau_statut VARCHAR(20) NOT NULL,
    date_changement TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    auteur_technique VARCHAR(100) NOT NULL,
    id_compte INT NOT NULL,
    CONSTRAINT fk_hist_compte FOREIGN KEY (id_compte) REFERENCES COMPTE(id_compte) ON DELETE CASCADE
);

-- 6. BENEFICIAIRE
CREATE TABLE BENEFICIAIRE (
    id_beneficiaire SERIAL PRIMARY KEY,
    nom VARCHAR(150) NOT NULL,
    reference_destination VARCHAR(34) NOT NULL,
    statut VARCHAR(20) NOT NULL CHECK (statut IN ('actif', 'desactive')),
    date_creation TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    date_desactivation TIMESTAMP,
    id_client INT NOT NULL,
    CONSTRAINT fk_benef_client FOREIGN KEY (id_client) REFERENCES CLIENT(id_client) ON DELETE CASCADE
);

-- 7. VIREMENT
CREATE TABLE VIREMENT (
    id_virement SERIAL PRIMARY KEY,
    reference VARCHAR(50) UNIQUE NOT NULL,
    cle_idempotence VARCHAR(100) UNIQUE NOT NULL,
    montant NUMERIC(15,2) NOT NULL CHECK (montant > 0),
    devise CHAR(3) NOT NULL DEFAULT 'EUR',
    statut VARCHAR(20) NOT NULL CHECK (statut IN ('en_attente', 'valide', 'refuse', 'annule')),
    motif_refus VARCHAR(255),
    reference_dest_saisie VARCHAR(34),
    date_creation TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    date_execution TIMESTAMP,
    id_compte_source INT NOT NULL,
    id_compte_dest INT,
    id_beneficiaire INT,
    CONSTRAINT fk_vir_source FOREIGN KEY (id_compte_source) REFERENCES COMPTE(id_compte) ON DELETE RESTRICT,
    CONSTRAINT fk_vir_dest FOREIGN KEY (id_compte_dest) REFERENCES COMPTE(id_compte) ON DELETE RESTRICT,
    CONSTRAINT fk_vir_benef FOREIGN KEY (id_beneficiaire) REFERENCES BENEFICIAIRE(id_beneficiaire) ON DELETE RESTRICT,
    CONSTRAINT chk_vir_comptes_differents CHECK (id_compte_source <> id_compte_dest),
    CONSTRAINT chk_vir_destination CHECK (
        id_compte_dest IS NOT NULL OR id_beneficiaire IS NOT NULL OR reference_dest_saisie IS NOT NULL
    )
);

-- 8. CHEQUE
CREATE TABLE CHEQUE (
    id_cheque SERIAL PRIMARY KEY,
    reference VARCHAR(50) UNIQUE NOT NULL,
    montant NUMERIC(15,2) NOT NULL CHECK (montant > 0),
    date_depot DATE NOT NULL DEFAULT CURRENT_DATE,
    statut VARCHAR(20) NOT NULL CHECK (statut IN ('depose', 'en_verification', 'accepte', 'rejete')),
    motif_rejet VARCHAR(255),
    id_compte_dest INT NOT NULL,
    CONSTRAINT fk_cheque_compte FOREIGN KEY (id_compte_dest) REFERENCES COMPTE(id_compte) ON DELETE RESTRICT
);

-- 9. MOUVEMENT
CREATE TABLE MOUVEMENT (
    id_mouvement SERIAL PRIMARY KEY,
    sens VARCHAR(10) NOT NULL CHECK (sens IN ('debit', 'credit')),
    montant NUMERIC(15,2) NOT NULL CHECK (montant > 0),
    type_mouvement VARCHAR(20) NOT NULL,
    date_mouvement TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    id_compte INT NOT NULL,
    id_virement INT,
    id_cheque INT,
    CONSTRAINT fk_mvt_compte FOREIGN KEY (id_compte) REFERENCES COMPTE(id_compte) ON DELETE RESTRICT,
    CONSTRAINT fk_mvt_virement FOREIGN KEY (id_virement) REFERENCES VIREMENT(id_virement) ON DELETE RESTRICT,
    CONSTRAINT fk_mvt_cheque FOREIGN KEY (id_cheque) REFERENCES CHEQUE(id_cheque) ON DELETE RESTRICT,
    CONSTRAINT chk_mvt_source CHECK (
        (id_virement IS NOT NULL AND id_cheque IS NULL) OR 
        (id_virement IS NULL AND id_cheque IS NOT NULL)
    )
);

-- 10. TICKET_SUPPORT
CREATE TABLE TICKET_SUPPORT (
    id_ticket SERIAL PRIMARY KEY,
    numero VARCHAR(20) UNIQUE NOT NULL,
    auteur VARCHAR(100) NOT NULL,
    objet VARCHAR(255) NOT NULL,
    statut VARCHAR(20) NOT NULL CHECK (statut IN ('ouvert', 'en_cours', 'ferme')),
    date_creation TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    id_virement INT,
    CONSTRAINT fk_ticket_virement FOREIGN KEY (id_virement) REFERENCES VIREMENT(id_virement) ON DELETE SET NULL
);


-- 11. Vue 1 : Service Clients (inclut les clients sans compte grâce aux LEFT JOIN)
CREATE OR REPLACE VIEW v_service_clients AS
SELECT 
    c.id_client,
    c.nom,
    c.prenom,
    c.email,
    c.statut AS statut_client,
    cpt.id_compte,
    cpt.reference_bancaire,
    cpt.type_compte,
    cpt.statut AS statut_compte,
    cpt.solde,
    cpt.decouvert_autorise,
    t.titulaire_principal,
    t.droit_consultation,
    t.droit_operation,
    a.nom AS agence
FROM CLIENT c
LEFT JOIN TITULARITE t ON c.id_client = t.id_client
LEFT JOIN COMPTE cpt ON t.id_compte = cpt.id_compte
LEFT JOIN AGENCE a ON cpt.id_agence = a.id_agence;

--12  Vue 2 : Equipe d'Audit (mouvements consolidés virements + chèques)
CREATE OR REPLACE VIEW v_audit_operations AS
SELECT 
    m.id_mouvement,
    m.date_mouvement,
    m.type_mouvement,
    m.sens,
    m.montant,
    cpt.reference_bancaire AS compte_concerne,
    a.code_interne AS code_agence,
    v.reference AS ref_virement,
    v.statut AS statut_virement,
    v.motif_refus AS motif_refus_virement,
    ch.reference AS ref_cheque,
    ch.statut AS statut_cheque,
    ch.motif_rejet AS motif_rejet_cheque
FROM MOUVEMENT m
JOIN COMPTE cpt ON m.id_compte = cpt.id_compte
JOIN AGENCE a ON cpt.id_agence = a.id_agence
LEFT JOIN VIREMENT v ON m.id_virement = v.id_virement
LEFT JOIN CHEQUE ch ON m.id_cheque = ch.id_cheque;

-- Fonction métier : Total des virements émis validés sur une période (bornes incluses)
CREATE OR REPLACE FUNCTION total_virements_emis(p_id_compte INT, p_date_debut DATE, p_date_fin DATE)
RETURNS NUMERIC AS $$
DECLARE
    total NUMERIC;
BEGIN
    SELECT COALESCE(SUM(montant), 0) INTO total
    FROM VIREMENT
    WHERE id_compte_source = p_id_compte
      AND statut = 'valide'
      AND date_creation::date BETWEEN p_date_debut AND p_date_fin;
      
    RETURN total;
END;
$$ LANGUAGE plpgsql;
