from PIL import Image, ImageDraw, ImageFont

try:
    FONT_TITLE = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 22)
    FONT_BOLD  = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 17)
    FONT_REG   = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 17)
    FONT_LEG   = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 14)
except Exception:
    FONT_TITLE = FONT_BOLD = FONT_REG = FONT_LEG = ImageFont.load_default()

tables = [
    ("AGENCE", [
        ("id_agence", "pk"), ("nom", "attr"), ("code_interne", "attr"), ("ville", "attr"), ("actif", "attr")
    ]),
    ("CLIENT", [
        ("id_client", "pk"), ("nom", "attr"), ("prenom", "attr"), ("email", "attr"),
        ("telephone", "attr"), ("adresse", "attr"), ("statut", "attr"), ("date_entree", "attr")
    ]),
    ("COMPTE", [
        ("id_compte", "pk"), ("reference_bancaire", "attr"), ("devise", "attr"), ("type_compte", "attr"),
        ("statut", "attr"), ("date_ouverture", "attr"), ("solde", "attr"), ("decouvert_autorise", "attr"), ("#id_agence", "fk")
    ]),
    ("TITULARITE", [
        ("#id_client", "pkfk"), ("#id_compte", "pkfk"), ("titulaire_principal", "attr"),
        ("droit_consultation", "attr"), ("droit_operation", "attr")
    ]),
    ("HISTORIQUE_STATUT", [
        ("id_historique", "pk"), ("ancien_statut", "attr"), ("nouveau_statut", "attr"),
        ("date_changement", "attr"), ("auteur_technique", "attr"), ("#id_compte", "fk")
    ]),
    ("BENEFICIAIRE", [
        ("id_beneficiaire", "pk"), ("nom", "attr"), ("reference_destination", "attr"), ("statut", "attr"),
        ("date_creation", "attr"), ("date_desactivation", "attr"), ("#id_client", "fk")
    ]),
    ("VIREMENT", [
        ("id_virement", "pk"), ("reference", "attr"), ("cle_idempotence", "attr"), ("montant", "attr"),
        ("devise", "attr"), ("statut", "attr"), ("motif_refus", "attr"), ("reference_dest_saisie", "attr"),
        ("date_creation", "attr"), ("date_execution", "attr"), ("#id_compte_source", "fk"),
        ("#id_compte_dest", "fk"), ("#id_beneficiaire", "fk")
    ]),
    ("CHEQUE", [
        ("id_cheque", "pk"), ("reference", "attr"), ("montant", "attr"), ("date_depot", "attr"),
        ("statut", "attr"), ("motif_rejet", "attr"), ("#id_compte_dest", "fk")
    ]),
    ("MOUVEMENT", [
        ("id_mouvement", "pk"), ("sens", "attr"), ("montant", "attr"), ("type_mouvement", "attr"),
        ("date_mouvement", "attr"), ("#id_compte", "fk"), ("#id_virement", "fk"), ("#id_cheque", "fk")
    ]),
    ("TICKET_SUPPORT", [
        ("id_ticket", "pk"), ("numero", "attr"), ("auteur", "attr"), ("objet", "attr"),
        ("statut", "attr"), ("date_creation", "attr"), ("#id_virement", "fk")
    ])
]

img = Image.new("RGB", (1360, 760), "#FFFFFF")
d = ImageDraw.Draw(img)

d.text((40, 28), "MLD définitif – Banque NÉOLIS :", fill="#111111", font=FONT_TITLE)
d.text((40, 62), "Légende :  Clé primaire soulignée en vert   |   #Clé étrangère en rouge   |   #Clé primaire + étrangère en vert souligné", fill="#4B5563", font=FONT_LEG)

y = 110
MAX_X = 1310

for name, cols in tables:
    x = 40
    header = f"{name} ("
    d.text((x, y), header, fill="#111111", font=FONT_BOLD)
    x += d.textlength(header, font=FONT_BOLD)

    for i, (col, kind) in enumerate(cols):
        sep = ", " if i < len(cols) - 1 else ")"
        w_col = d.textlength(col, font=FONT_BOLD if kind != "attr" else FONT_REG)
        w_sep = d.textlength(sep, font=FONT_REG)

        if x + w_col + w_sep > MAX_X:
            y += 28
            x = 85

        if kind == "pk":
            color, font, underline = "#2E7D32", FONT_BOLD, True
        elif kind == "fk":
            color, font, underline = "#C62828", FONT_BOLD, False
        elif kind == "pkfk":
            color, font, underline = "#2E7D32", FONT_BOLD, True
        else:
            color, font, underline = "#111111", FONT_REG, False

        d.text((x, y), col, fill=color, font=font)
        if underline:
            d.line([(x, y + 21), (x + w_col, y + 21)], fill=color, width=2)
        x += w_col
        d.text((x, y), sep, fill="#111111", font=FONT_REG)
        x += w_sep

    y += 52

img.save("schemas/MLD_banque_neolis.png")
print("MLD style cours genere avec succes : schemas/MLD_banque_neolis.png")
