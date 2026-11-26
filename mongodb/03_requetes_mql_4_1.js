// =========================================================================
// BANQUE NEOLIS - PARTIE 4.1 : REQUETES MQL OBLIGATOIRES
// =========================================================================

const dbN = db.getSiblingDB("neolis_dev");

// 1. Inserer un evenement de connexion et un evenement de consultation de compte
print("--- 1. INSERTION DE DEUX EVENEMENTS DE TEST ---");
printjson(dbN.evenements_navigation.insertMany([
  {
    id_evenement: "EVT-TEST-01",
    session: "SESS-TEST-41",
    id_client: "CLT-9998",
    type_evenement: "connexion",
    date_evenement: new Date("2026-11-26T14:00:00Z"),
    origine: "mobile",
    appareil: { type: "telephone", os: "Android" },
    succes: true,
    tags: ["test", "auth"]
  },
  {
    id_evenement: "EVT-TEST-02",
    session: "SESS-TEST-41",
    id_client: "CLT-9998",
    type_evenement: "consultation_compte",
    date_evenement: new Date("2026-11-26T14:01:00Z"),
    origine: "mobile",
    appareil: { type: "telephone", os: "Android" },
    contexte: { compte_masque: "FR76****1111" },
    tags: ["test", "consultation"]
  }
]));

// 2. Rechercher les evenements d'un client de recette et d'une session donnee
print("\n--- 2. RECHERCHE CLIENT CLT-9998 & SESSION SESS-EMMA-01 ---");
printjson(dbN.evenements_navigation.find({
  id_client: "CLT-9998",
  session: "SESS-EMMA-01"
}).toArray());

// 3. Filtrer par type, periode (BSON Date), origine, appareil et compte masque
print("\n--- 3. FILTRE COMBINE (TYPE, PERIODE, ORIGINE, APPAREIL, COMPTE MASQUE) ---");
printjson(dbN.evenements_navigation.find({
  type_evenement: "consultation_compte",
  origine: "web",
  "appareil.type": "desktop",
  "contexte.compte_masque": "FR76****1111",
  date_evenement: {
    $gte: new Date("2026-11-26T00:00:00Z"),
    $lte: new Date("2026-11-26T23:59:59Z")
  }
}).toArray());

// 4. Projection : afficher uniquement les champs utiles au support (1 = inclure, 0 = exclure)
print("\n--- 4. PROJECTION SUPPORT (_id: 0, champs utiles: 1) ---");
printjson(dbN.evenements_navigation.find(
  { id_client: "CLT-9998" },
  { _id: 0, id_evenement: 1, session: 1, type_evenement: 1, date_evenement: 1, "contexte.compte_masque": 1 }
).toArray());

// 5. Chercher des documents contenant un tag et un champ imbrique particulier
print("\n--- 5A. RECHERCHE PAR TAG ('virement') ---");
printjson(dbN.evenements_navigation.find({ tags: "virement" }, { _id: 0, id_evenement: 1, tags: 1 }).toArray());

print("\n--- 5B. RECHERCHE PAR CHAMP IMBRIQUE ('appareil.os': 'Android') ---");
printjson(dbN.evenements_navigation.find({ "appareil.os": "Android" }, { _id: 0, id_evenement: 1, appareil: 1 }).toArray());

// 6. Modifier temporairement un document de test, verifier puis retablir sa valeur
print("\n--- 6. MODIFICATION TEMPORAIRE -> VERIFICATION -> RETABLISSEMENT ---");
dbN.evenements_navigation.updateOne({ id_evenement: "EVT-TEST-01" }, { $set: { succes: false } });
print("Apres modification temporaire (succes=false) :");
printjson(dbN.evenements_navigation.findOne({ id_evenement: "EVT-TEST-01" }, { _id: 0, id_evenement: 1, succes: 1 }));

dbN.evenements_navigation.updateOne({ id_evenement: "EVT-TEST-01" }, { $set: { succes: true } });
print("Apres retablissement (succes=true) :");
printjson(dbN.evenements_navigation.findOne({ id_evenement: "EVT-TEST-01" }, { _id: 0, id_evenement: 1, succes: 1 }));

// 7. Ajouter un document de demonstration puis le supprimer avec deleteOne sans toucher aux autres
print("\n--- 7. AJOUT TEMPORAIRE PUIS SUPPRESSION CONTROLEE (deleteOne) ---");
dbN.evenements_navigation.insertOne({ id_evenement: "EVT-A-SUPPRIMER", session: "SESS-TMP" });
print("Volume avant deleteOne : " + dbN.evenements_navigation.countDocuments());
printjson(dbN.evenements_navigation.deleteOne({ id_evenement: "EVT-A-SUPPRIMER" }));
print("Volume apres deleteOne (intact) : " + dbN.evenements_navigation.countDocuments());
