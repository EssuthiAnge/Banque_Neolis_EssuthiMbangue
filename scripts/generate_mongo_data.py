#!/usr/bin/env python3
import json, random
from datetime import datetime, timedelta
from pathlib import Path

SEED, NB_NAV, NB_AUDIT = 42, 1500, 200
D = Path("mongodb/donnees_recette")
rnd = random.Random(SEED)
DEBUT = datetime(2026, 9, 1, 8, 0, 0)

def dt(max_days=80):
    d = DEBUT + timedelta(days=rnd.randint(0, max_days), seconds=rnd.randint(0, 36000))
    return d.strftime("%Y-%m-%dT%H:%M:%SZ")

nav_file = D / "evenements_navigation.jsonl"
manuel = [l for l in nav_file.read_text(encoding="utf-8").splitlines() if l.strip() and "EVT-GEN-" not in l]
APPAREILS = [("telephone", "Android"), ("telephone", "iOS"), ("desktop", "Linux"), ("desktop", "Windows"), ("tablette", "iOS")]
ORIGINES = ["web", "mobile", "application_bureau"]
TYPES = ["connexion", "consultation_compte", "solde_consulte", "beneficiaire_consulte", "virement_initie", "clic_confirmer"]
gen = []

for i in range(1, NB_NAV - len(manuel) + 1):
    t = rnd.choices(TYPES, weights=[25, 25, 20, 10, 12, 8])[0]
    app = rnd.choice(APPAREILS)
    doc = {"id_evenement": f"EVT-GEN-{i:06d}", "session": f"SESS-GEN-{rnd.randint(1, 400):04d}",
           "id_client": f"CLT-{rnd.randint(1, 120):04d}", "type_evenement": t, "date_evenement": dt(),
           "origine": rnd.choice(ORIGINES), "appareil": {"type": app[0], "os": app[1]},
           "tags": ["generation_seed_42", t]}
    if t == "connexion":
        doc["succes"] = rnd.random() > 0.2
        if not doc["succes"]:
            doc.update({"motif": rnd.choice(["mot_de_passe_incorrect", "compte_suspendu"]),
                        "ip_fictive": f"10.0.{rnd.randint(0,255)}.{rnd.randint(1,254)}",
                        "niveau_risque": rnd.choice(["faible", "moyen", "eleve"])})
    elif t in ("consultation_compte", "solde_consulte"):
        doc["contexte"] = {"compte_masque": f"FR76****{rnd.randint(1000, 9999)}"}
    elif t == "beneficiaire_consulte":
        doc["beneficiaire"] = {"alias": f"benef_{rnd.randint(1, 80):02d}"}
    elif t == "virement_initie":
        doc.update({"correlation_id": f"CORR-GEN-{i:06d}", "montant_saisi": round(rnd.uniform(10, 1200), 2), "canal": rnd.choice(["web", "mobile"])})
    gen.append(json.dumps(doc, ensure_ascii=False))

nav_file.write_text("\n".join(manuel + gen) + "\n", encoding="utf-8")

USERS = ["role_service_client", "role_operateur", "role_auditeur", "role_dev"]
ACTIONS = [("consultation", "autorise", "CLIENT"), ("consultation", "autorise", "COMPTE"), ("execution_virement", "autorise", "VIREMENT"),
           ("modification_statut", "autorise", "COMPTE"), ("acces_refuse", "refuse", "MOUVEMENT"), ("suppression_tentee", "refuse", "MOUVEMENT")]
audit = []

for i in range(1, NB_AUDIT + 1):
    u = rnd.choice(USERS); a, r, c = rnd.choice(ACTIONS)
    audit.append(json.dumps({"id_audit": f"AUD-GEN-{i:05d}", "utilisateur_technique": u, "role": u, "action": a, "ressource": c,
                             "resultat": r, "environnement": rnd.choice(["dev", "qualif", "preprod"]), "date_evenement": dt(),
                             "correlation_id": f"CORR-AUD-{i:05d}", "source_donnees": "generation_seed_42"}))
(D / "journaux_audit.jsonl").write_text("\n".join(audit) + "\n", encoding="utf-8")

defauts = [
 {"id_evenement": "EVT-DEF-001", "session": "SESS-DEF", "id_client": "CLT-0001", "type_evenement": "connexion", "defaut": "horodatage_absent"},
 {"id_evenement": "EVT-DEF-002", "session": "SESS-DEF", "id_client": "CLT-0001", "type_evenement": "connexion", "date_evenement": "31/13/2026", "defaut": "date_invalide"},
 {"id_evenement": "EVT-DEF-003", "id_client": "CLT-0002", "type_evenement": "virement_initie", "date_evenement": "2026-10-01T10:00:00Z", "defaut": "session_absente"},
 {"id_evenement": "EVT-REC-001", "session": "SESS-DEF", "id_client": "CLT-9998", "type_evenement": "connexion", "date_evenement": "2026-10-01T10:00:00Z", "defaut": "doublon_identifiant"}]
(D / "staging_evenements_defauts.jsonl").write_text("\n".join(json.dumps(x) for x in defauts) + "\n", encoding="utf-8")
print(f"navigation={len(manuel)+len(gen)} audit={len(audit)} staging={len(defauts)} (SEED={SEED})")
