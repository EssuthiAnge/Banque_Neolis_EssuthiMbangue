-- =========================================================================
-- BANQUE NEOLIS - PARTIE 1.3 : REQUETES, VUES, FONCTION & ALTER TABLE
-- =========================================================================

-- -------------------------------------------------------------------------
-- A. TRAVAIL D'ADMINISTRATION : ALTER TABLE VERSIONNE & IDEMPOTENT
-- Besoin métier : Le service support et l'audit demandent l'ajout d'une
-- colonne optionnelle "canal_initiation" sur VIREMENT ('web', 'mobile', 'agence')
-- pour tracer le canal d'émission sans perdre l'historique existant.
-- Distinction : ALTER TABLE modifie la structure (DDL), UPDATE modifie les valeurs (DML).
-- -------------------------------------------------------------------------
ALTER TABLE VIREMENT
    ADD COLUMN IF NOT EXISTS canal_initiation VARCHAR(20) NOT NULL DEFAULT 'web'
    CHECK (canal_initiation IN ('web', 'mobile', 'agence'));

-- Mise à jour métier (DML) sur une partie des virements existants pour illustrer le canal
UPDATE VIREMENT SET canal_initiation = 'mobile' WHERE id_virement % 3 = 0;
UPDATE VIREMENT SET canal_initiation = 'agence' WHERE id_virement % 7 = 0;

-- -------------------------------------------------------------------------
-- B. VUE DEDIEE AU SUPPORT (complète v_service_clients et v_audit_operations)
-- Intérêt : Masque les colonnes techniques internes et expose directement
-- les tickets avec le virement et le client associé.
-- -------------------------------------------------------------------------
CREATE OR REPLACE VIEW v_support_tickets AS
SELECT
    ts.numero AS numero_ticket,
    ts.statut AS statut_ticket,
    ts.objet,
    ts.auteur,
    ts.date_creation AS date_ouverture_ticket,
    v.reference AS reference_virement,
    v.montant AS montant_virement,
    v.statut AS statut_virement,
    v.motif_refus,
    cpt.reference_bancaire AS iban_source
FROM TICKET_SUPPORT ts
LEFT JOIN VIREMENT v ON ts.id_virement = v.id_virement
LEFT JOIN COMPTE cpt ON v.id_compte_source = cpt.id_compte;

-- =========================================================================
-- C. LES 10 REQUETES MINIMALES IMPOSEES PAR LE CAHIER DES CHARGES
-- =========================================================================

-- R1. Afficher tous les clients et leurs comptes, y compris ceux sans compte (LEFT JOIN)
SELECT c.id_client, c.nom, c.prenom, c.statut AS statut_client,
       cpt.reference_bancaire, cpt.type_compte, cpt.solde
FROM CLIENT c
LEFT JOIN TITULARITE t ON c.id_client = t.id_client
LEFT JOIN COMPTE cpt ON t.id_compte = cpt.id_compte
ORDER BY cpt.id_compte NULLS FIRST, c.id_client
LIMIT 15;

-- R2. Lister les virements envoyés avec client émetteur, compte source, destination et statut
SELECT v.reference, v.montant, v.statut, v.date_creation,
       c.nom || ' ' || c.prenom AS client_emetteur,
       cpt_src.reference_bancaire AS compte_source,
       COALESCE(cpt_dst.reference_bancaire, b.reference_destination, v.reference_dest_saisie) AS destination
FROM VIREMENT v
JOIN COMPTE cpt_src ON v.id_compte_source = cpt_src.id_compte
JOIN TITULARITE t ON cpt_src.id_compte = t.id_compte AND t.titulaire_principal = TRUE
JOIN CLIENT c ON t.id_client = c.id_client
LEFT JOIN COMPTE cpt_dst ON v.id_compte_dest = cpt_dst.id_compte
LEFT JOIN BENEFICIAIRE b ON v.id_beneficiaire = b.id_beneficiaire
ORDER BY v.date_creation DESC
LIMIT 15;

-- R3. Lister les virements reçus par un client et distinguer les comptes joints
SELECT c.id_client, c.nom || ' ' || c.prenom AS client_beneficiaire,
       cpt.reference_bancaire AS compte_credite,
       CASE WHEN cpt.type_compte = 'joint' THEN 'Compte Joint' ELSE 'Compte Individuel' END AS nature_compte,
       t.titulaire_principal,
       v.reference AS ref_virement, v.montant, v.date_execution
FROM VIREMENT v
JOIN COMPTE cpt ON v.id_compte_dest = cpt.id_compte
JOIN TITULARITE t ON cpt.id_compte = t.id_compte
JOIN CLIENT c ON t.id_client = c.id_client
WHERE v.statut = 'valide'
ORDER BY c.id_client, v.date_execution DESC
LIMIT 15;

-- R4. Rechercher les comptes sans opération dans une période donnée (ex: Octobre 2026)
SELECT cpt.id_compte, cpt.reference_bancaire, cpt.type_compte, cpt.statut, cpt.solde
FROM COMPTE cpt
WHERE NOT EXISTS (
    SELECT 1
    FROM MOUVEMENT m
    WHERE m.id_compte = cpt.id_compte
      AND m.date_mouvement BETWEEN '2026-10-01 00:00:00' AND '2026-10-31 23:59:59'
)
ORDER BY cpt.id_compte
LIMIT 15;

-- R5a. Calculer le nombre de virements et le volume par statut
SELECT statut, COUNT(*) AS nb_virements, COALESCE(SUM(montant), 0.00) AS montant_total
FROM VIREMENT
GROUP BY statut
ORDER BY nb_virements DESC;

-- R5b. Calculer le nombre de virements par agence
SELECT a.code_interne, a.nom AS agence, COUNT(v.id_virement) AS nb_virements_emis
FROM AGENCE a
LEFT JOIN COMPTE cpt ON a.id_agence = cpt.id_agence
LEFT JOIN VIREMENT v ON cpt.id_compte = v.id_compte_source
GROUP BY a.id_agence, a.code_interne, a.nom
ORDER BY nb_virements_emis DESC;

-- R5c. Calculer le nombre de virements par jour (top 10 jours les plus actifs)
SELECT date_creation::date AS jour, COUNT(*) AS nb_virements, SUM(montant) AS volume_journalier
FROM VIREMENT
GROUP BY date_creation::date
ORDER BY nb_virements DESC, jour DESC
LIMIT 10;

-- R6. Identifier les comptes dont le total des débits dépasse un seuil (ex: 2000 EUR)
SELECT cpt.id_compte, cpt.reference_bancaire, cpt.type_compte,
       SUM(m.montant) AS total_debits, COUNT(m.id_mouvement) AS nb_debits
FROM COMPTE cpt
JOIN MOUVEMENT m ON cpt.id_compte = m.id_compte
WHERE m.sens = 'debit'
GROUP BY cpt.id_compte, cpt.reference_bancaire, cpt.type_compte
HAVING SUM(m.montant) > 2000.00
ORDER BY total_debits DESC;

-- R7. Lister les bénéficiaires jamais utilisés et ceux qui ont été désactivés
SELECT b.id_beneficiaire, b.nom, b.reference_destination, b.statut, b.date_desactivation,
       CASE
           WHEN b.statut = 'desactive' AND NOT EXISTS (SELECT 1 FROM VIREMENT v WHERE v.id_beneficiaire = b.id_beneficiaire)
               THEN 'Désactivé et jamais utilisé'
           WHEN b.statut = 'desactive'
               THEN 'Désactivé (déjà utilisé)'
           ELSE 'Actif mais jamais utilisé'
       END AS diagnostic_beneficiaire
FROM BENEFICIAIRE b
WHERE b.statut = 'desactive'
   OR NOT EXISTS (SELECT 1 FROM VIREMENT v WHERE v.id_beneficiaire = b.id_beneficiaire)
ORDER BY b.statut DESC, b.id_beneficiaire
LIMIT 20;

-- R8. Afficher le total des dépôts de chèques par statut et la part encore en vérification (%)
SELECT statut,
       COUNT(*) AS nb_cheques,
       SUM(montant) AS montant_total,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS part_nombre_pct,
       ROUND(100.0 * SUM(montant) / SUM(SUM(montant)) OVER (), 2) AS part_montant_pct
FROM CHEQUE
GROUP BY statut
ORDER BY nb_cheques DESC;

-- R9. Rechercher des clients ayant plusieurs comptes (agrégation HAVING COUNT > 1)
SELECT c.id_client, c.nom, c.prenom,
       COUNT(t.id_compte) AS nb_comptes,
       STRING_AGG(cpt.type_compte || ' (' || cpt.reference_bancaire || ')', ', ') AS detail_comptes
FROM CLIENT c
JOIN TITULARITE t ON c.id_client = t.id_client
JOIN COMPTE cpt ON t.id_compte = cpt.id_compte
GROUP BY c.id_client, c.nom, c.prenom
HAVING COUNT(t.id_compte) > 1
ORDER BY nb_comptes DESC, c.id_client
LIMIT 15;

-- R10. Classer les agences par nombre d'opérations puis conserver les 3 premières
SELECT a.code_interne, a.nom AS agence, a.ville,
       COUNT(m.id_mouvement) AS nb_operations,
       COALESCE(SUM(m.montant), 0.00) AS volume_cumule
FROM AGENCE a
LEFT JOIN COMPTE cpt ON a.id_agence = cpt.id_agence
LEFT JOIN MOUVEMENT m ON cpt.id_compte = m.id_compte
GROUP BY a.id_agence, a.code_interne, a.nom, a.ville
ORDER BY nb_operations DESC
LIMIT 3;

-- D. Appel de démonstration de la fonction métier PL/pgSQL total_virements_emis
SELECT cpt.id_compte, cpt.reference_bancaire,
       total_virements_emis(cpt.id_compte, '2026-01-01', '2026-12-31') AS cumul_virements_emis_2026
FROM COMPTE cpt
WHERE total_virements_emis(cpt.id_compte, '2026-01-01', '2026-12-31') > 0
ORDER BY cumul_virements_emis_2026 DESC
LIMIT 10;
