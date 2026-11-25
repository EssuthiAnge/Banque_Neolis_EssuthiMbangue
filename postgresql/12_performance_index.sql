-- =========================================================================
-- BANQUE NEOLIS - PARTIE 3.2 : INDEXATION ET PERFORMANCE POSTGRESQL
-- =========================================================================

-- 1. Creation d'une table de simulation independante des ecritures bancaires
DROP TABLE IF EXISTS simulation_perf;
CREATE TABLE simulation_perf (
    id_sim SERIAL PRIMARY KEY,
    code_client VARCHAR(50) NOT NULL,
    date_operation DATE NOT NULL,
    montant NUMERIC(15,2) NOT NULL,
    statut VARCHAR(20) NOT NULL
);

-- 2. Insertion de 50 000 lignes (1000 clients distincts ; 99% de statut 'valide')
INSERT INTO simulation_perf (code_client, date_operation, montant, statut)
SELECT 
    'CLIENT-' || (i % 1000),
    CURRENT_DATE - (i % 365),
    (random() * 1000)::numeric(15,2),
    CASE WHEN i % 100 <> 0 THEN 'valide' ELSE 'refuse' END
FROM generate_series(1, 50000) AS i;

ANALYZE simulation_perf;

-- =========================================================================
-- ETAPE A : RECHERCHE SELECTIVE SANS INDEX SECONDAIRE (~50 lignes sur 50 000)
-- =========================================================================
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM simulation_perf WHERE code_client = 'CLIENT-42';

-- =========================================================================
-- ETAPE B : CREATION DE L'INDEX B-TREE SUR code_client
-- =========================================================================
CREATE INDEX idx_sim_client ON simulation_perf(code_client);
ANALYZE simulation_perf;

-- =========================================================================
-- ETAPE C : MEME RECHERCHE SELECTIVE AVEC INDEX B-TREE
-- =========================================================================
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM simulation_perf WHERE code_client = 'CLIENT-42';

-- =========================================================================
-- ETAPE D : SECOND EXEMPLE - POURQUOI POSTGRESQL IGNORE L'INDEX (Seq Scan)
-- =========================================================================
-- On cree un index sur statut, mais comme 99% des lignes sont 'valide',
-- PostgreSQL ignore volontairement l'index et prefere un Seq Scan.
CREATE INDEX idx_sim_statut ON simulation_perf(statut);
ANALYZE simulation_perf;

EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM simulation_perf WHERE statut = 'valide';
