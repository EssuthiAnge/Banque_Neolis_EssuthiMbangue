-- =========================================================================
-- BANQUE NEOLIS - PARTIE 3.1 : ROLES, PRIVILEGES ET MOINDRE PRIVILEGE
-- =========================================================================
-- SECURITE : Aucun mot de passe en clair dans ce script.
-- =========================================================================

-- 1. Nettoyage prealable
DROP ROLE IF EXISTS role_admin_labo;
DROP ROLE IF EXISTS role_service_client;
DROP ROLE IF EXISTS role_operateur;
DROP ROLE IF EXISTS role_auditeur;
DROP ROLE IF EXISTS role_dev;
DROP ROLE IF EXISTS role_stagiaire;

-- 2. Creation des 6 profils exiges par le sujet
CREATE ROLE role_admin_labo WITH LOGIN CREATEDB CREATEROLE; -- Pas de SUPERUSER
CREATE ROLE role_service_client WITH LOGIN;
CREATE ROLE role_operateur WITH LOGIN;
CREATE ROLE role_auditeur WITH LOGIN;
CREATE ROLE role_dev WITH LOGIN;
CREATE ROLE role_stagiaire WITH LOGIN;

-- 3. Cloisonnement strict des environnements (Empecher l'acces par defaut PUBLIC)
REVOKE CONNECT ON DATABASE neolis_dev FROM PUBLIC;
REVOKE CONNECT ON DATABASE neolis_qualif FROM PUBLIC;
REVOKE CONNECT ON DATABASE neolis_preprod FROM PUBLIC;
REVOKE CONNECT ON DATABASE neolis_prod FROM PUBLIC;

-- 4. Attribution des privileges sur neolis_dev (Moindre privilege)

-- A. Administrateur du laboratoire
GRANT ALL PRIVILEGES ON DATABASE neolis_dev TO role_admin_labo;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO role_admin_labo;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO role_admin_labo;

-- B. Service Clients : lecture fiches/operations, corrections limitees, zero suppression
GRANT CONNECT ON DATABASE neolis_dev TO role_service_client;
GRANT USAGE ON SCHEMA public TO role_service_client;
GRANT SELECT ON CLIENT, COMPTE, TITULARITE, BENEFICIAIRE, VIREMENT, CHEQUE, MOUVEMENT, TICKET_SUPPORT, v_service_clients TO role_service_client;
GRANT UPDATE (nom, prenom, email, telephone, adresse, statut) ON CLIENT TO role_service_client;
GRANT UPDATE (statut, date_desactivation) ON BENEFICIAIRE TO role_service_client;

-- C. Operateur Virements : execution securisee uniquement (SECURITY DEFINER), zero ecriture directe
ALTER PROCEDURE executer_virement(VARCHAR, INT, INT, NUMERIC, VARCHAR) SECURITY DEFINER;
GRANT CONNECT ON DATABASE neolis_dev TO role_operateur;
GRANT USAGE ON SCHEMA public TO role_operateur;
GRANT SELECT ON COMPTE, VIREMENT, BENEFICIAIRE TO role_operateur;
GRANT EXECUTE ON PROCEDURE executer_virement(VARCHAR, INT, INT, NUMERIC, VARCHAR) TO role_operateur;

-- D. Auditeur : lecture des traces et vues d'audit uniquement
GRANT CONNECT ON DATABASE neolis_dev TO role_auditeur;
GRANT USAGE ON SCHEMA public TO role_auditeur;
GRANT SELECT ON v_audit_operations, HISTORIQUE_STATUT, VIREMENT, MOUVEMENT, CHEQUE TO role_auditeur;

-- E. Developpeur : creation et modification dans DEV, lecture limitee dans QUALIF
GRANT CONNECT ON DATABASE neolis_dev TO role_dev;
GRANT USAGE, CREATE ON SCHEMA public TO role_dev;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO role_dev;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO role_dev;
GRANT CONNECT ON DATABASE neolis_qualif TO role_dev;

-- F. Stagiaire : acces d'essai strictement limite a DEV, sans droits destructeurs
GRANT CONNECT ON DATABASE neolis_dev TO role_stagiaire;
GRANT USAGE ON SCHEMA public TO role_stagiaire;
GRANT SELECT ON CLIENT, COMPTE, BENEFICIAIRE, AGENCE TO role_stagiaire;
GRANT INSERT ON CLIENT, BENEFICIAIRE TO role_stagiaire;
GRANT USAGE, SELECT ON SEQUENCE client_id_client_seq, beneficiaire_id_beneficiaire_seq TO role_stagiaire;

-- 5. Demonstration : accorder puis retirer un droit cible (GRANT -> REVOKE)
GRANT DELETE ON BENEFICIAIRE TO role_stagiaire;
REVOKE DELETE ON BENEFICIAIRE FROM role_stagiaire;

-- 6. Audit des privileges effectifs
SELECT grantee, table_name, privilege_type
FROM information_schema.role_table_grants
WHERE grantee LIKE 'role_%'
ORDER BY grantee, table_name, privilege_type;
