-- =========================================================================
-- BANQUE NEOLIS - PARTIE 2 : CONCURRENCE, VERROUS ET ISOLATION (09_concurrence.sql)
-- =========================================================================
-- NOTE D'EXECUTION : Ce script doit etre execute pas a pas dans deux
-- editeurs SQL DBeaver independants (Session A et Session B) en mode Auto-Commit.
-- =========================================================================

-- -------------------------------------------------------------------------
-- 1. SESSION A (Editeur SQL n°1 - Transaction initiatrice)
-- -------------------------------------------------------------------------
-- Verifier le PID unique de la session A :
SELECT pg_backend_pid() AS pid_session_a;

-- Ouvrir une transaction manuelle et poser un verrou exclusif sur la ligne :
BEGIN;
SELECT solde FROM COMPTE WHERE id_compte = 9998 FOR UPDATE;
UPDATE COMPTE SET solde = solde - 100.00 WHERE id_compte = 9998;
-- NE PAS EXECUTER COMMIT TOUT DE SUITE : la transaction reste ouverte.


-- -------------------------------------------------------------------------
-- 2. SESSION B (Editeur SQL n°2 - Transaction concurrente)
-- -------------------------------------------------------------------------
-- Verifier que le PID est different de la Session A :
SELECT pg_backend_pid() AS pid_session_b;

-- ETAPE 2A : Lecture simple (MVCC / Isolation READ COMMITTED)
-- Resultat observe : retourne 724.50 EUR sans bloquer. La Session B ne voit pas
-- les modifications non validees de la Session A (protection contre les Dirty Reads).
SELECT id_compte, solde FROM COMPTE WHERE id_compte = 9998;

-- ETAPE 2B : Lecture avec verrouillage exclusif (FOR UPDATE)
-- Resultat observe : la requete se met en attente (bloquee) tant que la
-- Session A detient le verrou sur l'enregistrement id_compte = 9998.
SELECT id_compte, solde FROM COMPTE WHERE id_compte = 9998 FOR UPDATE;


-- -------------------------------------------------------------------------
-- 3. SESSION A : VALIDATION DE LA TRANSACTION
-- -------------------------------------------------------------------------
-- Rend les modifications durables (ecriture dans le WAL) et libere les verrous :
COMMIT;


-- -------------------------------------------------------------------------
-- 4. SESSION B : DEBLOCAGE, NOUVELLE VISIBILITE ET NETTOYAGE
-- -------------------------------------------------------------------------
-- Resultat observe : des le COMMIT de A, le SELECT ... FOR UPDATE de B se
-- debloque et affiche desormais 624.50 EUR (donnees validees visibles).

-- Remise a l'etat initial du compte de test :
UPDATE COMPTE SET solde = 724.50 WHERE id_compte = 9998;

