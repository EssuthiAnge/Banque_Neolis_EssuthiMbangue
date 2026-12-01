import matplotlib.pyplot as plt
import matplotlib.patches as patches

def save_fig(fig, path):
    fig.savefig(path, dpi=220, bbox_inches='tight', facecolor='white')
    plt.close(fig)
    print(f"Schema genere : {path}")

# 1. MLD BANQUE NEOLIS
fig, ax = plt.subplots(figsize=(16, 10))
ax.set_xlim(0, 16); ax.set_ylim(0, 10); ax.axis('off')
ax.text(8, 9.6, "MODELE LOGIQUE DE DONNEES (MLD) - BANQUE NEOLIS (PostgreSQL 17)", ha='center', fontsize=14, fontweight='bold', color='#1B365D')

tables = [
    ("AGENCE", 0.5, 7.6, 3.0, 1.5, ["PK id_agence (SERIAL)", "UK code_interne", "nom, ville, actif"]),
    ("CLIENT", 0.5, 4.6, 3.0, 2.1, ["PK id_client (SERIAL)", "UK email", "nom, prenom, statut", "telephone, adresse, date_entree"]),
    ("TITULARITE", 4.4, 5.4, 3.1, 1.5, ["PK/FK id_client -> CLIENT", "PK/FK id_compte -> COMPTE", "titulaire_principal, droits"]),
    ("COMPTE", 8.4, 6.2, 3.4, 2.4, ["PK id_compte (SERIAL)", "UK reference_bancaire (IBAN)", "FK id_agence -> AGENCE", "type_compte, statut, solde", "decouvert_autorise, devise"]),
    ("HISTORIQUE_STATUT", 12.4, 7.4, 3.2, 1.6, ["PK id_historique (SERIAL)", "FK id_compte -> COMPTE", "ancien/nouveau_statut, auteur"]),
    ("BENEFICIAIRE", 4.4, 2.7, 3.1, 1.7, ["PK id_beneficiaire (SERIAL)", "FK id_client -> CLIENT", "nom, reference_destination, statut"]),
    ("VIREMENT", 8.4, 2.6, 3.5, 2.7, ["PK id_virement (SERIAL)", "UK reference, cle_idempotence", "FK id_compte_source/dest", "FK id_beneficiaire -> BENEFICIAIRE", "montant (>0), statut, motif_refus"]),
    ("CHEQUE", 12.4, 4.8, 3.2, 1.7, ["PK id_cheque (SERIAL)", "UK reference", "FK id_compte_dest -> COMPTE", "montant (>0), statut, motif_rejet"]),
    ("MOUVEMENT", 12.4, 1.8, 3.2, 2.1, ["PK id_mouvement (SERIAL)", "FK id_compte, id_virement, id_cheque", "sens (debit/credit), montant (>0)", "CHK exclusivite virement/cheque"]),
    ("TICKET_SUPPORT", 4.4, 0.4, 3.2, 1.5, ["PK id_ticket (SERIAL)", "UK numero", "FK id_virement (ON DELETE SET NULL)", "auteur, objet, statut"])
]

for name, x, y, w, h, fields in tables:
    ax.add_patch(patches.FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.05", ec="#1B365D", fc="#F4F7FA", lw=1.5))
    ax.add_patch(patches.Rectangle((x, y + h - 0.38), w, 0.38, ec="#1B365D", fc="#1B365D"))
    ax.text(x + w/2, y + h - 0.2, name, ha='center', va='center', color='white', fontweight='bold', fontsize=9.5)
    for idx, f in enumerate(fields):
        ax.text(x + 0.12, y + h - 0.62 - idx*0.33, f, va='center', fontsize=8, color='#222222')

arrows = [
    ((3.5, 8.2), (8.4, 7.8)), ((3.5, 6.0), (4.4, 6.1)), ((7.5, 6.2), (8.4, 7.0)),
    ((11.8, 8.0), (12.4, 8.1)), ((3.5, 5.0), (4.4, 3.8)), ((7.5, 3.5), (8.4, 3.8)),
    ((10.1, 6.2), (10.1, 5.3)), ((11.8, 6.5), (12.4, 5.7)), ((11.9, 3.4), (12.4, 3.0)),
    ((14.0, 4.8), (14.0, 3.9)), ((8.4, 2.8), (7.6, 1.5))
]
for p1, p2 in arrows:
    ax.annotate("", xy=p2, xytext=p1, arrowprops=dict(arrowstyle="->", color="#4A6B82", lw=1.2))
save_fig(fig, "schemas/MLD_banque_neolis.png")

# 2. VIREMENT TRANSACTIONNEL ACID
fig, ax = plt.subplots(figsize=(14, 8))
ax.set_xlim(0, 14); ax.set_ylim(0, 8); ax.axis('off')
ax.text(7, 7.6, "DEROULEMENT TRANSACTIONNEL ACID D'UN VIREMENT (executer_virement)", ha='center', fontsize=13, fontweight='bold', color='#1B365D')

steps = [
    (0.5, 6.1, 3.2, 0.9, "1. Controle Idempotence\nVerification cle_idempotence\n(Doublon -> sortie sans debit)", "#E8F1F8", "#1B365D"),
    (4.3, 6.1, 3.4, 0.9, "2. Verrouillage Pessimiste\nSELECT ... FOR UPDATE\nOrdre croissant id_compte (anti-deadlock)", "#E8F1F8", "#1B365D"),
    (8.3, 6.1, 5.2, 0.9, "3. Regles Metier & Provisions\nComptes actifs ? Source != Dest ? Montant > 0 ?\nSolde + Decouvert >= Montant ?", "#FFF4E5", "#B25900"),
    (1.2, 3.6, 5.0, 1.3, "CAS VALIDE : Double Ecriture & COMMIT\n- INSERT VIREMENT (statut='valide')\n- UPDATE COMPTE source (-M) & dest (+M)\n- INSERT 2 MOUVEMENTS (1 debit = 1 credit)\n-> COMMIT atomique", "#E6F4EA", "#137333"),
    (7.8, 3.6, 5.0, 1.3, "CAS DEFAUT / CONCURRENCE : ROLLBACK\n- Solde insuffisant / Compte bloque / Erreur\n- Exception SQL levee -> ROLLBACK total\n- Liberation des verrous FOR UPDATE\n-> Aucun solde modifie", "#FCE8E6", "#C5221F"),
    (1.2, 1.2, 5.0, 1.1, "4. Publication Post-COMMIT (MongoDB)\nInsertion document dans historiques_operations\navec reference_pg + correlation_id", "#F3E8FD", "#7627BB")
]
for x, y, w, h, txt, fc, ec in steps:
    ax.add_patch(patches.FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.08", ec=ec, fc=fc, lw=1.6))
    ax.text(x + w/2, y + h/2, txt, ha='center', va='center', fontsize=8.8, fontweight='bold', color='#111111')

ax.annotate("", xy=(4.3, 6.55), xytext=(3.7, 6.55), arrowprops=dict(arrowstyle="->", lw=1.8, color="#1B365D"))
ax.annotate("", xy=(8.3, 6.55), xytext=(7.7, 6.55), arrowprops=dict(arrowstyle="->", lw=1.8, color="#1B365D"))
ax.annotate("OUI", xy=(3.7, 4.95), xytext=(9.5, 6.1), arrowprops=dict(arrowstyle="->", lw=1.8, color="#137333"), fontsize=9, fontweight='bold', color='#137333')
ax.annotate("NON / ERREUR", xy=(10.3, 4.95), xytext=(11.2, 6.1), arrowprops=dict(arrowstyle="->", lw=1.8, color="#C5221F"), fontsize=9, fontweight='bold', color='#C5221F')
ax.annotate("Apres COMMIT", xy=(3.7, 2.35), xytext=(3.7, 3.6), arrowprops=dict(arrowstyle="->", lw=1.8, color="#7627BB"), fontsize=9, fontweight='bold', color='#7627BB')
save_fig(fig, "schemas/flux_virement_transactionnel.png")

# 3. FLUX HYBRIDE POSTGRESQL <-> MONGODB
fig, ax = plt.subplots(figsize=(14, 7))
ax.set_xlim(0, 14); ax.set_ylim(0, 7); ax.axis('off')
ax.text(7, 6.6, "FLUX D'EVENEMENTS HYBRIDE POSTGRESQL <-> MONGODB & RECONCILIATION", ha='center', fontsize=13, fontweight='bold', color='#1B365D')

boxes = [
    (0.5, 4.2, 3.6, 1.6, "1. Parcours Client (MongoDB)\nevenements_navigation\n- Connexion, consultation, clic\n- Generation correlation_id", "#E8F1F8", "#1B365D"),
    (5.2, 4.2, 3.6, 1.6, "2. Execution Financiere (PostgreSQL)\nSource de verite ACID\n- Validation VIREMENT + MOUVEMENT\n- Attribution reference_pg + COMMIT", "#E6F4EA", "#137333"),
    (9.9, 4.2, 3.6, 1.6, "3. Journalisation Post-COMMIT\nMongoDB (Append-Only)\n- historiques_operations (reference_pg)\n- journaux_audit (traces RBAC)", "#F3E8FD", "#7627BB"),
    (3.2, 1.2, 7.6, 1.6, "4. Controle Asynchrone & Reconciliation (reconciliation_pg_mongo.sh)\n- Comparaison reference_pg et montants entre PostgreSQL et MongoDB\n- Detection des ecarts documentaires (ex: VIR-FAUX-999) sans modifier les soldes SQL\n- Quarantaine et alerte d'audit en cas de divergence", "#FFF4E5", "#B25900")
]
for x, y, w, h, txt, fc, ec in boxes:
    ax.add_patch(patches.FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.08", ec=ec, fc=fc, lw=1.6))
    ax.text(x + w/2, y + h/2, txt, ha='center', va='center', fontsize=8.8, fontweight='bold', color='#111111')

ax.annotate("correlation_id", xy=(5.2, 5.0), xytext=(4.1, 5.0), arrowprops=dict(arrowstyle="->", lw=1.8, color="#1B365D"), fontsize=8.5, fontweight='bold')
ax.annotate("Post-COMMIT\nuniquement", xy=(9.9, 5.0), xytext=(8.8, 5.0), arrowprops=dict(arrowstyle="->", lw=1.8, color="#137333"), fontsize=8.5, fontweight='bold', color='#137333')
ax.annotate("Lecture seule SQL", xy=(6.5, 2.85), xytext=(6.8, 4.2), arrowprops=dict(arrowstyle="<->", lw=1.6, color="#B25900"), fontsize=8.5, fontweight='bold')
ax.annotate("Audit & Ecarts", xy=(9.5, 2.85), xytext=(11.5, 4.2), arrowprops=dict(arrowstyle="<->", lw=1.6, color="#B25900"), fontsize=8.5, fontweight='bold')
save_fig(fig, "schemas/flux_pg_mongo.png")
