#!/usr/bin/env python3
"""
Générateur reproductible des données de recette initiales - Banque NÉOLIS
Graine fixe (SEED = 42) et paramètres documentés (Livrable 3 de la section 1.2).
S'exécute après 01_schema.sql et 02_referentiels.sql.
"""
import random
from datetime import datetime, timedelta

# ==========================================
# PARAMÈTRES DOCUMENTÉS DU JEU DE RECETTE
# ==========================================
SEED = 42
NB_AGENCES = 5               # Chargées par 02_referentiels.sql
NB_CLIENTS = 120             # Dont 5 volontairement sans compte
NB_CLIENTS_SANS_COMPTE = 5
NB_COMPTES = 180             # Dont 35 comptes joints multi-titulaires
NB_COMPTES_JOINTS = 35
NB_BENEFICIAIRES = 80        # Actifs et désactivés
NB_VIREMENTS = 500           # Validés, en attente, refusés, annulés
NB_CHEQUES = 50              # Acceptés, déposés, en vérification, rejetés
NB_TICKETS = 30              # Ouverts, en cours, fermés
NB_HISTORIQUES = 15          # Changements de statut de comptes

random.seed(SEED)
BASE_DATE = datetime(2026, 1, 1, 9, 0, 0)

PRENOMS = ["Alice", "Lucas", "Emma", "Hugo", "Chloé", "Louis", "Léa", "Gabriel", "Manon", "Arthur",
           "Camille", "Jules", "Sarah", "Raphaël", "Inès", "Léo", "Jade", "Adam", "Louise", "Nathan"]
NOMS = ["Martin", "Bernard", "Dubois", "Thomas", "Robert", "Richard", "Petit", "Durand", "Leroy", "Moreau",
        "Simon", "Laurent", "Lefebvre", "Michel", "Garcia", "David", "Bertrand", "Roux", "Vincent", "Fournier"]

def esc(s):
    return s.replace("'", "''")

lines = [
    "-- ==========================================",
    "-- BANQUE NEOLIS - DONNEES DE RECETTE (03_seed_data.sql)",
    f"-- Généré automatiquement par scripts/generate_seed_data.py (SEED = {SEED})",
    "-- ==========================================",
    "BEGIN;",
    "TRUNCATE TABLE TICKET_SUPPORT, MOUVEMENT, CHEQUE, VIREMENT, BENEFICIAIRE, HISTORIQUE_STATUT, TITULARITE, COMPTE, CLIENT RESTART IDENTITY CASCADE;",
    ""
]

# 1. CLIENTS
for i in range(1, NB_CLIENTS + 1):
    p = random.choice(PRENOMS)
    n = random.choice(NOMS)
    email = f"{p.lower()}.{n.lower()}.{i}@neolis-demo.fr"
    tel = f"06{random.randint(10000000, 99999999)}"
    adr = f"{random.randint(1, 150)} rue de la Banque, {random.choice(['75001 Paris', '69003 Lyon', '13008 Marseille', '33000 Bordeaux'])}"
    statut = random.choices(["actif", "suspendu", "cloture"], weights=[85, 10, 5])[0]
    d_entree = (BASE_DATE - timedelta(days=random.randint(30, 900))).strftime("%Y-%m-%d")
    lines.append(f"INSERT INTO CLIENT (nom, prenom, email, telephone, adresse, statut, date_entree) VALUES ('{esc(n)}', '{esc(p)}', '{esc(email)}', '{tel}', '{esc(adr)}', '{statut}', '{d_entree}');")
lines.append("")

# 2. COMPTES
comptes_types = {}
for i in range(1, NB_COMPTES + 1):
    iban = f"FR763000100794{i:011d}82"
    if i <= NB_COMPTES_JOINTS:
        t_cpt = "joint"
    else:
        t_cpt = random.choices(["courant", "epargne"], weights=[70, 30])[0]
    comptes_types[i] = t_cpt
    statut = random.choices(["actif", "bloque", "clos"], weights=[85, 10, 5])[0]
    d_ouv = (BASE_DATE - timedelta(days=random.randint(15, 800))).strftime("%Y-%m-%d")
    decouvert = random.choice([0.00, 200.00, 500.00, 1000.00]) if t_cpt != "epargne" else 0.00
    id_ag = random.randint(1, NB_AGENCES)
    lines.append(f"INSERT INTO COMPTE (reference_bancaire, devise, type_compte, statut, date_ouverture, solde, decouvert_autorise, id_agence) VALUES ('{iban}', 'EUR', '{t_cpt}', '{statut}', '{d_ouv}', 0.00, {decouvert:.2f}, {id_ag});")
lines.append("")

# 3. TITULARITES (les clients 116..120 restent volontairement sans compte)
clients_eligibles = list(range(1, NB_CLIENTS - NB_CLIENTS_SANS_COMPTE + 1))
for id_cpt in range(1, NB_COMPTES + 1):
    c1 = random.choice(clients_eligibles)
    lines.append(f"INSERT INTO TITULARITE (id_client, id_compte, titulaire_principal, droit_consultation, droit_operation) VALUES ({c1}, {id_cpt}, TRUE, TRUE, TRUE);")
    if comptes_types[id_cpt] == "joint":
        c2 = random.choice([c for c in clients_eligibles if c != c1])
        droit_op = random.choice(["TRUE", "FALSE"])
        lines.append(f"INSERT INTO TITULARITE (id_client, id_compte, titulaire_principal, droit_consultation, droit_operation) VALUES ({c2}, {id_cpt}, FALSE, TRUE, {droit_op});")
lines.append("")

# 4. HISTORIQUE_STATUT
for i in range(1, NB_HISTORIQUES + 1):
    id_cpt = random.randint(1, NB_COMPTES)
    anc, nouv = random.choice([("actif", "bloque"), ("bloque", "actif"), ("actif", "clos")])
    dt = (BASE_DATE + timedelta(days=random.randint(1, 250))).strftime("%Y-%m-%d %H:%M:%S")
    lines.append(f"INSERT INTO HISTORIQUE_STATUT (ancien_statut, nouveau_statut, date_changement, auteur_technique, id_compte) VALUES ('{anc}', '{nouv}', '{dt}', 'batch_conformite', {id_cpt});")
lines.append("")

# 5. BENEFICIAIRES
for i in range(1, NB_BENEFICIAIRES + 1):
    id_cli = random.choice(clients_eligibles)
    nom_b = f"{random.choice(PRENOMS)} {random.choice(NOMS)} (Externe)"
    iban_b = f"FR761234500001{i:011d}99"
    statut = random.choices(["actif", "desactive"], weights=[80, 20])[0]
    d_crea = (BASE_DATE + timedelta(days=random.randint(1, 100))).strftime("%Y-%m-%d %H:%M:%S")
    d_desact = f"'{(BASE_DATE + timedelta(days=random.randint(101, 200))).strftime('%Y-%m-%d %H:%M:%S')}'" if statut == "desactive" else "NULL"
    lines.append(f"INSERT INTO BENEFICIAIRE (nom, reference_destination, statut, date_creation, date_desactivation, id_client) VALUES ('{esc(nom_b)}', '{iban_b}', '{statut}', '{d_crea}', {d_desact}, {id_cli});")
lines.append("")

# 6. CHEQUES + MOUVEMENTS CREDITS
for i in range(1, NB_CHEQUES + 1):
    ref = f"CHQ-2026-{i:05d}"
    montant = round(random.uniform(50.0, 2500.0), 2)
    d_dep = (BASE_DATE + timedelta(days=random.randint(1, 280))).strftime("%Y-%m-%d")
    statut = random.choices(["accepte", "depose", "en_verification", "rejete"], weights=[60, 15, 15, 10])[0]
    motif = "'Provision insuffisante tireur'" if statut == "rejete" else "NULL"
    id_cpt = random.randint(1, NB_COMPTES)
    lines.append(f"INSERT INTO CHEQUE (reference, montant, date_depot, statut, motif_rejet, id_compte_dest) VALUES ('{ref}', {montant:.2f}, '{d_dep}', '{statut}', {motif}, {id_cpt});")
    if statut == "accepte":
        lines.append(f"INSERT INTO MOUVEMENT (sens, montant, type_mouvement, date_mouvement, id_compte, id_cheque) VALUES ('credit', {montant:.2f}, 'remise_cheque', '{d_dep} 14:00:00', {id_cpt}, {i});")
lines.append("")

# 7. VIREMENTS + MOUVEMENTS DEBIT/CREDIT
for i in range(1, NB_VIREMENTS + 1):
    ref = f"VIR-2026-{i:06d}"
    idem = f"IDEM-KEY-{SEED}-{i:06d}"
    montant = round(random.uniform(10.0, 1200.0), 2)
    statut = random.choices(["valide", "en_attente", "refuse", "annule"], weights=[70, 12, 12, 6])[0]
    motif = f"'{random.choice(['Plafond journalier dépassé', 'Solde insuffisant', 'Compte source bloqué'])}'" if statut == "refuse" else "NULL"
    d_crea = BASE_DATE + timedelta(days=random.randint(1, 300), hours=random.randint(0, 23))
    d_exec = f"'{(d_crea + timedelta(minutes=5)).strftime('%Y-%m-%d %H:%M:%S')}'" if statut == "valide" else "NULL"
    c_src = random.randint(1, NB_COMPTES)
    if random.random() < 0.65:
        c_dst = random.choice([c for c in range(1, NB_COMPTES + 1) if c != c_src])
        c_dst_sql, ben_sql, ref_saisie_sql = str(c_dst), "NULL", "NULL"
    else:
        c_dst = None
        c_dst_sql = "NULL"
        ben_id = random.randint(1, NB_BENEFICIAIRES)
        ben_sql = str(ben_id)
        ref_saisie_sql = f"'FR769999900001{i:011d}11'"
    lines.append(f"INSERT INTO VIREMENT (reference, cle_idempotence, montant, devise, statut, motif_refus, reference_dest_saisie, date_creation, date_execution, id_compte_source, id_compte_dest, id_beneficiaire) VALUES ('{ref}', '{idem}', {montant:.2f}, 'EUR', '{statut}', {motif}, {ref_saisie_sql}, '{d_crea.strftime('%Y-%m-%d %H:%M:%S')}', {d_exec}, {c_src}, {c_dst_sql}, {ben_sql});")
    if statut == "valide":
        dt_mvt = (d_crea + timedelta(minutes=5)).strftime("%Y-%m-%d %H:%M:%S")
        lines.append(f"INSERT INTO MOUVEMENT (sens, montant, type_mouvement, date_mouvement, id_compte, id_virement) VALUES ('debit', {montant:.2f}, 'virement_emis', '{dt_mvt}', {c_src}, {i});")
        if c_dst is not None:
            lines.append(f"INSERT INTO MOUVEMENT (sens, montant, type_mouvement, date_mouvement, id_compte, id_virement) VALUES ('credit', {montant:.2f}, 'virement_recu', '{dt_mvt}', {c_dst}, {i});")
lines.append("")

# 8. TICKETS SUPPORT
objets = ["Virement en attente anormalement longue", "Contestation motif de refus", "Demande déblocage compte", "Question plafond compte joint", "Erreur référence bénéficiaire"]
for i in range(1, NB_TICKETS + 1):
    num = f"TCK-2026-{i:04d}"
    auteur = f"client_{random.randint(1, NB_CLIENTS)}@neolis-demo.fr"
    obj = random.choice(objets)
    statut = random.choices(["ouvert", "en_cours", "ferme"], weights=[35, 35, 30])[0]
    d_crea = (BASE_DATE + timedelta(days=random.randint(5, 300))).strftime("%Y-%m-%d %H:%M:%S")
    id_vir = str(random.randint(1, NB_VIREMENTS)) if random.random() < 0.7 else "NULL"
    lines.append(f"INSERT INTO TICKET_SUPPORT (numero, auteur, objet, statut, date_creation, id_virement) VALUES ('{num}', '{auteur}', '{esc(obj)}', '{statut}', '{d_crea}', {id_vir});")
lines.append("")

# 9. RECALCUL EXACT DES SOLDES DEPUIS LES MOUVEMENTS
lines.extend([
    "UPDATE COMPTE c SET solde = COALESCE((",
    "    SELECT SUM(CASE WHEN m.sens = 'credit' THEN m.montant ELSE -m.montant END)",
    "    FROM MOUVEMENT m WHERE m.id_compte = c.id_compte",
    "), 0.00);",
    "COMMIT;"
])

with open("postgresql/03_seed_data.sql", "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\n")

print("postgresql/03_seed_data.sql généré avec succès (SEED = 42) !")
