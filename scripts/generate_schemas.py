import math
from PIL import Image, ImageDraw, ImageFont

try:
    FONT_TITLE = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 20)
    FONT_HEAD  = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 14)
    FONT_TEXT  = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 13)
except Exception:
    FONT_TITLE = FONT_HEAD = FONT_TEXT = ImageFont.load_default()

def arrow(draw, x1, y1, x2, y2, color="#1B365D", width=2):
    draw.line([(x1, y1), (x2, y2)], fill=color, width=width)
    angle = math.atan2(y2 - y1, x2 - x1)
    size = 11
    p1 = (x2 - size * math.cos(angle - math.pi / 6), y2 - size * math.sin(angle - math.pi / 6))
    p2 = (x2 - size * math.cos(angle + math.pi / 6), y2 - size * math.sin(angle + math.pi / 6))
    draw.polygon([(x2, y2), p1, p2], fill=color)

def box(draw, x, y, w, h, title, lines, fill="#F4F7FA", outline="#1B365D", header="#1B365D"):
    draw.rounded_rectangle([x, y, x+w, y+h], radius=8, fill=fill, outline=outline, width=2)
    draw.rounded_rectangle([x, y, x+w, y+30], radius=8, fill=header)
    draw.rectangle([x, y+18, x+w, y+30], fill=header)
    bbox = draw.textbbox((0, 0), title, font=FONT_HEAD)
    tw = bbox[2] - bbox[0]
    draw.text((x + (w - tw)/2, y + 7), title, fill="#FFFFFF", font=FONT_HEAD)
    for idx, line in enumerate(lines):
        draw.text((x + 12, y + 40 + idx*21), line, fill="#1F2937", font=FONT_TEXT)

# 2. VIREMENT TRANSACTIONNEL ACID
img = Image.new("RGB", (1120, 580), "#FFFFFF")
d = ImageDraw.Draw(img)
d.text((250, 18), "DÉROULEMENT TRANSACTIONNEL ACID (executer_virement)", fill="#1B365D", font=FONT_TITLE)

box(d, 30, 70, 310, 105, "1. Contrôle Idempotence", ["Vérification cle_idempotence", "Doublon -> sortie sans débit"], fill="#E8F1F8")
box(d, 400, 70, 330, 105, "2. Verrouillage Pessimiste", ["SELECT ... FOR UPDATE", "Ordre croissant id_compte (anti-deadlock)"], fill="#E8F1F8")
box(d, 780, 70, 310, 105, "3. Règles Métier & Provisions", ["Comptes actifs ? Source != Dest ?", "Solde + Découvert >= Montant ?"], fill="#FFF4E5", outline="#B25900", header="#B25900")
box(d, 60, 245, 450, 145, "CAS VALIDE : Double Écriture & COMMIT", ["INSERT VIREMENT (statut = 'valide')", "UPDATE COMPTE source (-M) & dest (+M)", "INSERT 2 MOUVEMENTS (1 débit = 1 crédit)", "-> COMMIT atomique + libération verrous"], fill="#E6F4EA", outline="#137333", header="#137333")
box(d, 600, 245, 460, 145, "CAS DÉFAUT / CONCURRENCE : ROLLBACK", ["Solde insuffisant / Compte bloqué / Erreur", "Exception SQL levée -> ROLLBACK intégral", "Libération des verrous FOR UPDATE", "-> Aucun solde modifié"], fill="#FCE8E6", outline="#C5221F", header="#C5221F")
box(d, 60, 440, 450, 105, "4. Publication Post-COMMIT (MongoDB)", ["Insertion dans historiques_operations", "Lien par reference_pg + correlation_id"], fill="#F3E8FD", outline="#7627BB", header="#7627BB")

arrow(d, 340, 122, 400, 122)
arrow(d, 730, 122, 780, 122)
arrow(d, 850, 175, 320, 245, "#137333", 2)
d.text((510, 195), "OUI (Valide)", fill="#137333", font=FONT_HEAD)
arrow(d, 960, 175, 850, 245, "#C5221F", 2)
d.text((925, 205), "NON / ERREUR", fill="#C5221F", font=FONT_HEAD)
arrow(d, 285, 390, 285, 440, "#137333", 2)
img.save("schemas/flux_virement_transactionnel.png")

# 3. FLUX HYBRIDE POSTGRESQL <-> MONGODB
img = Image.new("RGB", (1120, 440), "#FFFFFF")
d = ImageDraw.Draw(img)
d.text((220, 18), "FLUX HYBRIDE POSTGRESQL <-> MONGODB & RÉCONCILIATION", fill="#1B365D", font=FONT_TITLE)

box(d, 30, 75, 310, 130, "1. Parcours Client (MongoDB)", ["evenements_navigation", "- Connexion, consultation, clic", "- Génération correlation_id"], fill="#E8F1F8")
box(d, 405, 75, 310, 130, "2. Exécution Financière (PostgreSQL)", ["Source de vérité ACID", "- Validation VIREMENT + MOUVEMENT", "- Attribution reference_pg + COMMIT"], fill="#E6F4EA", outline="#137333", header="#137333")
box(d, 780, 75, 310, 130, "3. Journalisation Post-COMMIT", ["MongoDB (Append-Only)", "- historiques_operations (reference_pg)", "- journaux_audit (traces RBAC)"], fill="#F3E8FD", outline="#7627BB", header="#7627BB")
box(d, 180, 270, 760, 135, "4. Contrôle Asynchrone & Réconciliation (scripts/reconciliation_pg_mongo.sh)", [
    "- Comparaison croisée des références (reference_pg) et montants entre PostgreSQL et MongoDB",
    "- Détection des écarts documentaires (ex: VIR-FAUX-999) sans modifier les soldes SQL",
    "- Quarantaine et alerte d'audit en cas de divergence détectée"
], fill="#FFF4E5", outline="#B25900", header="#B25900")

arrow(d, 340, 140, 405, 140)
d.text((348, 118), "corr_id", fill="#1B365D", font=FONT_HEAD)
arrow(d, 715, 140, 780, 140, "#137333")
d.text((720, 118), "COMMIT", fill="#137333", font=FONT_HEAD)
arrow(d, 560, 205, 560, 270)
arrow(d, 880, 205, 770, 270)
img.save("schemas/flux_pg_mongo.png")
print("2 schemas PNG generes avec succes !")
