import re, markdown, weasyprint
from pathlib import Path

md_text = Path("rapport/rapport_source.md").read_text(encoding="utf-8")

# 1. Garantir une ligne vide avant chaque liste à puces ou numérotée pour un rendu HTML aéré
lines = md_text.splitlines()
fixed_lines = []
for i, line in enumerate(lines):
    is_list = bool(re.match(r'^(\* |- |\d+\. )', line.strip()))
    if is_list and fixed_lines:
        prev = fixed_lines[-1].strip()
        prev_is_list = bool(re.match(r'^(\* |- |\d+\. )', prev))
        if prev != "" and not prev_is_list and not prev.startswith("#"):
            fixed_lines.append("")
    fixed_lines.append(line)

clean_md = "\n".join(fixed_lines)
Path("rapport/rapport_source.md").write_text(clean_md, encoding="utf-8")

html_body = markdown.markdown(clean_md, extensions=['tables', 'fenced_code'])
base_dir = Path("rapport").resolve()

html_full = f"""<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="utf-8">
<style>
  @page {{
    size: A4;
    margin: 20mm 15mm 20mm 15mm;
    @top-left {{
      content: "BANQUE NÉOLIS — Dossier d'Architecture & Résilience";
      font-size: 8.5px;
      color: #64748B;
      border-bottom: 0.5pt solid #CBD5E1;
      padding-bottom: 4px;
    }}
    @top-right {{
      content: "PostgreSQL 17 & MongoDB 7.0";
      font-size: 8.5px;
      color: #64748B;
      border-bottom: 0.5pt solid #CBD5E1;
      padding-bottom: 4px;
    }}
    @bottom-left {{
      content: "ESSUTHI MBANGUE Ange Armel — M1 CPDIA";
      font-size: 8.5px;
      color: #475569;
      border-top: 0.5pt solid #CBD5E1;
      padding-top: 4px;
    }}
    @bottom-right {{
      content: "Page " counter(page) " / " counter(pages);
      font-size: 8.5px;
      font-weight: bold;
      color: #1B365D;
      border-top: 0.5pt solid #CBD5E1;
      padding-top: 4px;
    }}
  }}
  @page :first {{
    @top-left {{ content: none; border: none; }}
    @top-right {{ content: none; border: none; }}
    @bottom-left {{ content: none; border: none; }}
    @bottom-right {{ content: none; border: none; }}
  }}
  body {{
    font-family: "DejaVu Sans", Arial, sans-serif;
    font-size: 9.8pt;
    line-height: 1.45;
    color: #1E293B;
  }}
  h1 {{
    color: #1B365D;
    font-size: 16pt;
    border-left: 5px solid #1B365D;
    border-bottom: 1.5pt solid #CBD5E1;
    background-color: #F8FAFC;
    padding: 7px 12px;
    margin-top: 20px;
    margin-bottom: 10px;
    page-break-after: avoid;
    break-after: avoid;
  }}
  h2 {{
    color: #1E40AF;
    font-size: 12pt;
    border-bottom: 1pt solid #E2E8F0;
    padding-bottom: 3px;
    margin-top: 15px;
    page-break-after: avoid;
    break-after: avoid;
  }}
  h3 {{
    color: #334155;
    font-size: 10.5pt;
    margin-top: 11px;
    page-break-after: avoid;
    break-after: avoid;
  }}
  p {{
    margin-top: 5px;
    margin-bottom: 8px;
    text-align: justify;
  }}
  ul, ol {{
    margin-top: 6px;
    margin-bottom: 10px;
    padding-left: 20px;
  }}
  li {{
    margin-bottom: 4px;
    text-align: left;
  }}
  table {{
    width: 100%;
    table-layout: auto;
    border-collapse: collapse;
    margin: 12px 0;
    font-size: 8.2pt;
  }}
  thead {{
    display: table-header-group;
  }}
  tr {{
    page-break-inside: avoid;
    break-inside: avoid;
  }}
  th {{
    background-color: #1B365D;
    color: #FFFFFF;
    font-weight: bold;
    padding: 6px 6px;
    text-align: left;
    border: 1px solid #1B365D;
  }}
  td {{
    padding: 5px 6px;
    border: 1px solid #CBD5E1;
    vertical-align: top;
    overflow-wrap: break-word;
  }}
  td:first-child {{
    white-space: nowrap;
  }}
  tr:nth-child(even) td {{
    background-color: #F8FAFC;
  }}
  code {{
    background-color: #F1F5F9;
    border: 0.5pt solid #E2E8F0;
    padding: 1px 3px;
    border-radius: 3px;
    font-family: "DejaVu Sans Mono", monospace;
    font-size: 7.8pt;
    color: #0F172A;
  }}
  p:has(img) {{
    page-break-inside: avoid;
    break-inside: avoid;
    text-align: center;
    margin-top: 10px;
    margin-bottom: 2px;
  }}
  img {{
    max-width: 94%;
    max-height: 330px;
    display: block;
    margin: 0 auto;
    border: 1pt solid #CBD5E1;
    border-radius: 5px;
    padding: 3px;
    background: #FFFFFF;
  }}
  img + em {{
    display: block;
    text-align: center;
    font-size: 8.5pt;
    font-style: italic;
    color: #475569;
    margin-top: 4px;
    margin-bottom: 12px;
    page-break-before: avoid;
    break-before: avoid;
  }}
  blockquote {{
    border-left: 4px solid #1B365D;
    background-color: #F1F5F9;
    padding: 8px 14px;
    margin: 12px 0;
    border-radius: 0 5px 5px 0;
    color: #1E293B;
    page-break-inside: avoid;
    break-inside: avoid;
    text-align: left;
  }}
</style>
</head>
<body>
{html_body}
</body>
</html>
"""

output_pdf = "rapport/Rapport_Projet_Banque_Neolis.pdf"
weasyprint.HTML(string=html_full, base_url=str(base_dir) + "/").write_pdf(output_pdf)
print("PDF Premium corrige avec succes :", output_pdf)
