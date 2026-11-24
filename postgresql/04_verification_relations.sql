-- ==========================================
-- BANQUE NEOLIS - VERIFICATION DES RELATIONS & REQUETES AVANCEES (04_verification_relations.sql)
-- Conforme au livrable 4 de la section 1.2
-- ==========================================

-- 1. Liste des 10 tables créées et nombre de lignes obtenu
SELECT 'AGENCE' AS table_name, COUNT(*) AS nb_lignes FROM AGENCE
UNION ALL SELECT 'CLIENT', COUNT(*) FROM CLIENT
UNION ALL SELECT 'COMPTE', COUNT(*) FROM COMPTE
UNION ALL SELECT 'TITULARITE', COUNT(*) FROM TITULARITE
UNION ALL SELECT 'HISTORIQUE_STATUT', COUNT(*) FROM HISTORIQUE_STATUT
UNION ALL SELECT 'BENEFICIAIRE', COUNT(*) FROM BENEFICIAIRE
UNION ALL SELECT 'VIREMENT', COUNT(*) FROM VIREMENT
UNION ALL SELECT 'CHEQUE', COUNT(*) FROM CHEQUE
UNION ALL SELECT 'MOUVEMENT', COUNT(*) FROM MOUVEMENT
UNION ALL SELECT 'TICKET_SUPPORT', COUNT(*) FROM TICKET_SUPPORT
ORDER BY table_name;

-- 2. Vérification d'intégrité comptable : aucun écart entre COMPTE.solde et SUM(MOUVEMENT)
SELECT COUNT(*) AS nb_comptes_en_ecart
FROM COMPTE c
WHERE c.solde <> COALESCE((
    SELECT SUM(CASE WHEN m.sens = 'credit' THEN m.montant ELSE -m.montant END)
    FROM MOUVEMENT m
    WHERE m.id_compte = c.id_compte
), 0.00);

-- 3. Jointure externe : retrouver tous les clients, y compris ceux sans compte
SELECT c.id_client, c.nom, c.prenom, COUNT(t.id_compte) AS nb_comptes
FROM CLIENT c
LEFT JOIN TITULARITE t ON c.id_client = t.id_client
GROUP BY c.id_client, c.nom, c.prenom
ORDER BY nb_comptes ASC, c.id_client
LIMIT 10;

-- 4. NOT EXISTS : identification des clients sans aucune opération (ni virement émis, ni chèque reçu)
SELECT c.id_client, c.nom, c.prenom, c.email
FROM CLIENT c
WHERE NOT EXISTS (
    SELECT 1
    FROM TITULARITE t
    JOIN MOUVEMENT m ON m.id_compte = t.id_compte
    WHERE t.id_client = c.id_client
)
ORDER BY c.id_client;

-- 5. EXISTS + sous-requête corrélée : clients détenant au moins un compte joint actif
SELECT c.id_client, c.nom, c.prenom
FROM CLIENT c
WHERE EXISTS (
    SELECT 1
    FROM TITULARITE t
    JOIN COMPTE cpt ON cpt.id_compte = t.id_compte
    WHERE t.id_client = c.id_client
      AND cpt.type_compte = 'joint'
      AND cpt.statut = 'actif'
)
ORDER BY c.id_client;

-- 6. Regroupement et montants agrégés par agence
SELECT a.code_interne, a.nom AS agence,
       COUNT(DISTINCT cpt.id_compte) AS nb_comptes,
       COALESCE(SUM(cpt.solde), 0.00) AS encours_total
FROM AGENCE a
LEFT JOIN COMPTE cpt ON cpt.id_agence = a.id_agence
GROUP BY a.id_agence, a.code_interne, a.nom
ORDER BY encours_total DESC;
