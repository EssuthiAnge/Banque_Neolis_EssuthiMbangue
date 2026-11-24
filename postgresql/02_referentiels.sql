-- ==========================================
-- BANQUE NEOLIS - DONNEES DE REFERENCE & INDEX (02_referentiels.sql)
-- Conforme au livrable 2 de la section 1.2
-- ==========================================

-- 1. Données de référence : Agences bancaires NÉOLIS
INSERT INTO AGENCE (nom, code_interne, ville, actif) VALUES
    ('Agence Paris Opéra', 'AG-PAR-01', 'Paris', TRUE),
    ('Agence Lyon Part-Dieu', 'AG-LYO-02', 'Lyon', TRUE),
    ('Agence Marseille Prado', 'AG-MAR-03', 'Marseille', TRUE),
    ('Agence Bordeaux Centre', 'AG-BOR-04', 'Bordeaux', TRUE),
    ('Agence Lille Flandres', 'AG-LIL-05', 'Lille', FALSE)
ON CONFLICT (code_interne) DO NOTHING;

-- 2. Indexation des clés étrangères et colonnes de recherche fréquentes
CREATE INDEX IF NOT EXISTS idx_compte_agence ON COMPTE(id_agence);
CREATE INDEX IF NOT EXISTS idx_hist_compte ON HISTORIQUE_STATUT(id_compte);
CREATE INDEX IF NOT EXISTS idx_benef_client ON BENEFICIAIRE(id_client);
CREATE INDEX IF NOT EXISTS idx_vir_source ON VIREMENT(id_compte_source);
CREATE INDEX IF NOT EXISTS idx_vir_dest ON VIREMENT(id_compte_dest);
CREATE INDEX IF NOT EXISTS idx_vir_benef ON VIREMENT(id_beneficiaire);
CREATE INDEX IF NOT EXISTS idx_vir_statut ON VIREMENT(statut);
CREATE INDEX IF NOT EXISTS idx_cheque_compte ON CHEQUE(id_compte_dest);
CREATE INDEX IF NOT EXISTS idx_mvt_compte ON MOUVEMENT(id_compte);
CREATE INDEX IF NOT EXISTS idx_mvt_virement ON MOUVEMENT(id_virement);
CREATE INDEX IF NOT EXISTS idx_mvt_cheque ON MOUVEMENT(id_cheque);
CREATE INDEX IF NOT EXISTS idx_ticket_virement ON TICKET_SUPPORT(id_virement);
