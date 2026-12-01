CREATE SCHEMA IF NOT EXISTS staging;
DROP TABLE IF EXISTS staging.virement_import, staging.beneficiaire_import, staging.cheque_import CASCADE;

CREATE TABLE staging.virement_import (ligne SERIAL PRIMARY KEY, reference TEXT, cle_idempotence TEXT, montant TEXT,
  date_creation TEXT, id_compte_source TEXT, defaut_attendu TEXT);
CREATE TABLE staging.beneficiaire_import (ligne SERIAL PRIMARY KEY, nom TEXT, reference_destination TEXT, id_client TEXT, defaut_attendu TEXT);
CREATE TABLE staging.cheque_import (ligne SERIAL PRIMARY KEY, reference TEXT, montant TEXT, id_compte_dest TEXT, defaut_attendu TEXT);

INSERT INTO staging.virement_import (reference, cle_idempotence, montant, date_creation, id_compte_source, defaut_attendu) VALUES
 ('VIR-STG-001', 'IDEM-STG-001', '50.00',  '2026-11-20 10:00:00', '1',      'aucun'),
 ('VIR-STG-002', 'IDEM-STG-002', '0',      '2026-11-20 10:00:00', '1',      'montant nul'),
 ('VIR-STG-003', 'IDEM-STG-003', '-25.00', '2026-11-20 10:00:00', '1',      'montant negatif'),
 ('VIR-STG-004', 'IDEM-STG-004', '30.00',  '31/13/2026',          '1',      'format de date invalide'),
 ('VIR-STG-005', 'IDEM-KEY-42-000001', '30.00', '2026-11-20 10:00:00', '1', 'doublon de cle d''idempotence'),
 ('',            'IDEM-STG-006', '30.00',  '2026-11-20 10:00:00', '1',      'reference absente'),
 ('VIR-STG-007', 'IDEM-STG-007', '30.00',  '2026-11-20 10:00:00', '999999', 'compte source inexistant');

INSERT INTO staging.beneficiaire_import (nom, reference_destination, id_client, defaut_attendu) VALUES
 ('Benef Valide',      'FR7699999000000000000001', '1',      'aucun'),
 ('Benef Incoherent',  'FR7699999000000000000002', '999999', 'identifiant client incoherent'),
 ('Benef Sans Ref',    '',                         '1',      'reference absente');

INSERT INTO staging.cheque_import (reference, montant, id_compte_dest, defaut_attendu) VALUES
 ('CHQ-STG-001', '120.00', '1',      'aucun'),
 (NULL,          '120.00', '1',      'reference absente'),
 ('CHQ-STG-003', '-10.00', '1',      'montant negatif');

CREATE OR REPLACE VIEW staging.v_rapport_controle AS
SELECT 'virement' AS source, s.ligne, s.reference AS cle, s.defaut_attendu,
  CASE
    WHEN s.reference IS NULL OR btrim(s.reference) = '' THEN 'reference absente'
    WHEN s.montant !~ '^-?[0-9]+(\.[0-9]{1,2})?$' THEN 'montant non numerique'
    WHEN s.montant::numeric <= 0 THEN 'montant nul ou negatif'
    WHEN s.date_creation !~ '^\d{4}-\d{2}-\d{2}( \d{2}:\d{2}:\d{2})?$' THEN 'format de date invalide'
    WHEN EXISTS (SELECT 1 FROM public.virement v WHERE v.cle_idempotence = s.cle_idempotence) THEN 'doublon de cle d''idempotence'
    WHEN NOT EXISTS (SELECT 1 FROM public.compte c WHERE c.id_compte::text = s.id_compte_source) THEN 'compte source inexistant'
  END AS motif_rejet
FROM staging.virement_import s
UNION ALL
SELECT 'beneficiaire', b.ligne, b.nom, b.defaut_attendu,
  CASE
    WHEN b.reference_destination IS NULL OR btrim(b.reference_destination) = '' THEN 'reference absente'
    WHEN NOT EXISTS (SELECT 1 FROM public.client c WHERE c.id_client::text = b.id_client) THEN 'identifiant client incoherent'
  END
FROM staging.beneficiaire_import b
UNION ALL
SELECT 'cheque', h.ligne, h.reference, h.defaut_attendu,
  CASE
    WHEN h.reference IS NULL OR btrim(h.reference) = '' THEN 'reference absente'
    WHEN h.montant !~ '^-?[0-9]+(\.[0-9]{1,2})?$' THEN 'montant non numerique'
    WHEN h.montant::numeric <= 0 THEN 'montant nul ou negatif'
  END
FROM staging.cheque_import h;

SELECT source, ligne, cle, motif_rejet FROM staging.v_rapport_controle WHERE motif_rejet IS NOT NULL ORDER BY source, ligne;
SELECT source, count(*) FILTER (WHERE motif_rejet IS NULL) AS valides, count(*) FILTER (WHERE motif_rejet IS NOT NULL) AS rejetees
FROM staging.v_rapport_controle GROUP BY source ORDER BY source;
SELECT (SELECT count(*) FROM public.virement) AS virements, (SELECT count(*) FROM public.cheque) AS cheques,
       (SELECT count(*) FROM public.beneficiaire) AS beneficiaires, (SELECT count(*) FROM public.mouvement) AS mouvements;
