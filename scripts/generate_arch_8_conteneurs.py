import math
from PIL import Image, ImageDraw, ImageFont

try:
    FONT_TITLE = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 22)
    FONT_BOLD  = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 13)
    FONT_REG   = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 12)
    FONT_SM    = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 11)
except Exception:
    FONT_TITLE = FONT_BOLD = FONT_REG = FONT_SM = ImageFont.load_default()

W, H = 1480, 920
img = Image.new("RGB", (W, H), "#FFFFFF")
d = ImageDraw.Draw(img)

def center_text(x, y, w, text, font, fill="#111111"):
    tw = d.textlength(text, font=font)
    d.text((x + (w - tw) / 2, y), text, fill=fill, font=font)

def arrow_down(x, y1, y2, color="#333333", dashed=False):
    if dashed:
        y = y1
        while y < y2 - 8:
            d.line([(x, y), (x, min(y + 6, y2 - 6))], fill=color, width=2)
            y += 11
    else:
        d.line([(x, y1), (x, y2)], fill=color, width=2)
    d.polygon([(x, y2), (x - 5, y2 - 8), (x + 5, y2 - 8)], fill=color)

# Titre principal
center_text(0, 18, W, "Architecture cible entreprise (8 conteneurs isolés) — Banque NÉOLIS", FONT_TITLE, "#111111")

# Clients en haut (DBeaver & MongoDB Compass)
d.rounded_rectangle([120, 62, 410, 118], radius=8, fill="#F5F7FA", outline="#334155", width=2)
center_text(120, 72, 290, "DBeaver", FONT_BOLD)
center_text(120, 92, 290, "client SQL (ports 5434 à 5437)", FONT_SM, "#475569")

d.rounded_rectangle([1070, 62, 1360, 118], radius=8, fill="#F5F7FA", outline="#334155", width=2)
center_text(1070, 72, 290, "MongoDB Compass", FONT_BOLD)
center_text(1070, 92, 290, "client documentaire (ports 27018 à 27021)", FONT_SM, "#475569")

# Cadre Poste hôte Linux
d.rounded_rectangle([40, 148, W - 40, 665], radius=12, fill="#FAFAFA", outline="#1F2937", width=2)
center_text(40, 158, W - 80, "Poste hôte Linux / Infrastructure Entreprise — Docker Compose — 4 réseaux isolés (net_dev / qualif / preprod / prod)", FONT_BOLD, "#111111")

arrow_down(265, 118, 148)
arrow_down(1215, 118, 148)

envs = [
    ("DEV", "#D5E8D4", "#82B366", "5434", "27018", "adm_dev / role_stagiaire", "développement et essais"),
    ("QUALIF", "#FFF2CC", "#D6B656", "5435", "27019", "adm_qualif (stagiaire bloqué)", "recette stabilisée"),
    ("PRÉPROD", "#FFE6CC", "#D79B00", "5436", "27020", "adm_preprod (stagiaire bloqué)", "répétition de livraison"),
    ("PROD", "#F8CECC", "#B85450", "5437", "27021", "adm_prod / role_operateur", "accès strictement limité")
]

col_w = 325
gap = 25
start_x = 62

for i, (env, bg, border, pg_port, mg_port, users, desc) in enumerate(envs):
    x = start_x + i * (col_w + gap)
    # Cadre réseau environnement
    d.rounded_rectangle([x, 192, x + col_w, 645], radius=10, fill="#FFFFFF", outline=border, width=2)
    center_text(x, 200, col_w, f"Réseau isolé : net_{env.lower().replace('é','e')}", FONT_BOLD, "#374151")

    # Conteneur PostgreSQL dédié (#1..4)
    d.rounded_rectangle([x + 14, 226, x + col_w - 14, 412], radius=8, fill="#FFFFFF", outline="#1B6CA8", width=2)
    center_text(x + 14, 234, col_w - 28, f"Conteneur PostgreSQL 17 ({env})", FONT_BOLD, "#1B6CA8")
    center_text(x + 14, 252, col_w - 28, f"hôte 127.0.0.1:{pg_port} → conteneur 5432", FONT_SM, "#475569")

    d.rounded_rectangle([x + 26, 275, x + col_w - 26, 355], radius=6, fill=bg, outline=border, width=2)
    center_text(x + 26, 283, col_w - 52, f"neolis_{env.lower().replace('é','e')} ({env})", FONT_BOLD)
    center_text(x + 26, 303, col_w - 52, users, FONT_SM)
    center_text(x + 26, 322, col_w - 52, desc, FONT_SM, "#374151")

    center_text(x + 14, 368, col_w - 28, "Instance dédiée (0 partage CPU/RAM)", FONT_SM, "#374151")
    center_text(x + 14, 386, col_w - 28, "REVOKE PUBLIC + postgre_root init", FONT_SM, "#475569")

    # Conteneur MongoDB dédié (#5..8)
    d.rounded_rectangle([x + 14, 428, x + col_w - 14, 614], radius=8, fill="#FFFFFF", outline="#2E7D32", width=2)
    center_text(x + 14, 436, col_w - 28, f"Conteneur MongoDB 7.0 ({env})", FONT_BOLD, "#2E7D32")
    center_text(x + 14, 454, col_w - 28, f"hôte 127.0.0.1:{mg_port} → conteneur 27017", FONT_SM, "#475569")

    d.rounded_rectangle([x + 26, 477, x + col_w - 26, 557], radius=6, fill=bg, outline=border, width=2)
    center_text(x + 26, 485, col_w - 52, f"neolis_{env.lower().replace('é','e')} ({env})", FONT_BOLD)
    center_text(x + 26, 505, col_w - 52, "6 collections (navigation, audit...)", FONT_SM)
    center_text(x + 26, 524, col_w - 52, "Isolation réseau & rôles dédiés", FONT_SM, "#374151")

    center_text(x + 14, 570, col_w - 28, "Instance dédiée (0 partage mémoire)", FONT_SM, "#374151")
    center_text(x + 14, 588, col_w - 28, "Journal audit Append-Only isolé", FONT_SM, "#475569")

    # Flèches vers les volumes dédiés
    arrow_down(x + 85, 645, 695)
    arrow_down(x + 240, 645, 695)

# Volumes persistants & sauvegardes locales par environnement
d.rounded_rectangle([62, 695, 710, 755], radius=8, fill="#F8FAFC", outline="#1B6CA8", width=2)
center_text(62, 706, 648, "4 Volumes PostgreSQL dédiés (vol_pg_dev / qualif / preprod / prod)", FONT_BOLD, "#1B6CA8")
center_text(62, 728, 648, "+ exports horodatés sauvegardes/postgresql/<env>_<date>.dump + SHA-256", FONT_SM, "#374151")

d.rounded_rectangle([770, 695, 1418, 755], radius=8, fill="#F8FAFC", outline="#2E7D32", width=2)
center_text(770, 706, 648, "4 Volumes MongoDB dédiés (vol_mongo_dev / qualif / preprod / prod)", FONT_BOLD, "#2E7D32")
center_text(770, 728, 648, "+ exports horodatés sauvegardes/mongodb/<env>_<date>/", FONT_SM, "#374151")

# Flèches pointillées rouges vers copie externe 3-2-1
arrow_down(386, 755, 815, "#C5221F", dashed=True)
arrow_down(1094, 755, 815, "#C5221F", dashed=True)

# Bandeau bas Copie externe 3-2-1
d.rounded_rectangle([240, 815, 1240, 882], radius=8, fill="#FFF5F5", outline="#C5221F", width=2)
center_text(240, 827, 1000, "Copie externe isolée (principe 3-2-1) — 8 conteneurs indépendants", FONT_BOLD, "#C5221F")
center_text(240, 850, 1000, "Zéro point de défaillance unique : une panne sur DEV n'affecte jamais QUALIF, PRÉPROD ou PROD", FONT_SM, "#374151")

img.save("schemas/architecture_cible_8_conteneurs.png")
print("Architecture 8 conteneurs (style draw.io) generee : schemas/architecture_cible_8_conteneurs.png")
