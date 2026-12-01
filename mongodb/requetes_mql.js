// BANQUE NEOLIS - REQUETES MQL CONSOLIDEES (4.1, 4.2 & STAGING)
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

// ======== 4.2 ========
// =========================================================================
// BANQUE NEOLIS - PARTIE 4.2 : HISTORIQUES, AUDIT ET ANOMALIES
// =========================================================================


// -------------------------------------------------------------------------
// 0. PREPARATION DU JEU D'AUDIT (Tests d'anomalie et tentatives de suppression)
// -------------------------------------------------------------------------
dbN.journaux_audit.deleteMany({ test_42: true });
const maintenant = new Date();

// Jeu A : 5 acces refuses en moins de 10 minutes pour role_stagiaire (-> DECLENCHE L'ALERTE)
for (let i = 0; i < 5; i++) {
  dbN.journaux_audit.insertOne({
    test_42: true,
    utilisateur_technique: "role_stagiaire",
    environnement: "preprod",
    action: "acces_refuse",
    resultat: "refuse",
    date_evenement: new Date(maintenant.getTime() - i * 60000)
  });
}

// Jeu B : 2 acces refuses en moins de 10 minutes pour role_admin_labo (-> PAS D'ALERTE)
for (let i = 0; i < 2; i++) {
  dbN.journaux_audit.insertOne({
    test_42: true,
    utilisateur_technique: "role_admin_labo",
    environnement: "dev",
    action: "acces_refuse",
    resultat: "refuse",
    date_evenement: new Date(maintenant.getTime() - i * 60000)
  });
}

// Jeu C : 1 tentative de suppression dans un environnement sensible
dbN.journaux_audit.insertOne({
  test_42: true,
  utilisateur_technique: "role_stagiaire",
  environnement: "prod",
  action: "suppression_tentee",
  resultat: "refuse",
  cible: "VIREMENT",
  date_evenement: maintenant
});

// -------------------------------------------------------------------------
// 1. RECHERCHES ET CONTROLES DOCUMENTAIRES REQUIS
// -------------------------------------------------------------------------

// 1.1 Compter les connexions reussies et refusees sur la periode de recette
print("--- 1.1 COMPTAGE CONNEXIONS REUSSIES vs REFUSEES ---");
const dateDebut = new Date("2026-11-26T00:00:00Z");
const dateFin = new Date("2026-11-26T23:59:59Z");

const connReussies = dbN.evenements_navigation.countDocuments({
  type_evenement: "connexion",
  succes: true,
  date_evenement: { $gte: dateDebut, $lte: dateFin }
});
const connRefusees = dbN.evenements_navigation.countDocuments({
  type_evenement: "connexion",
  succes: false,
  date_evenement: { $gte: dateDebut, $lte: dateFin }
});
print("Connexions reussies (26/11/2026) : " + connReussies);
print("Connexions refusees (26/11/2026) : " + connRefusees);

// 1.2 Retrouver les evenements de la session SESS-EMMA-01 tries par date
print("\n--- 1.2 PARCOURS CHRONOLOGIQUE DE LA SESSION SESS-EMMA-01 ---");
printjson(dbN.evenements_navigation.find(
  { session: "SESS-EMMA-01" },
  { _id: 0, id_evenement: 1, type_evenement: 1, date_evenement: 1, correlation_id: 1 }
).sort({ date_evenement: 1 }).toArray());

// 1.3 Verifier si la session comporte plusieurs consultations de compte/solde
print("\n--- 1.3 COMPTAGE CONSULTATIONS DE COMPTE (SESS-EMMA-01) ---");
const nbConsultations = dbN.evenements_navigation.countDocuments({
  session: "SESS-EMMA-01",
  type_evenement: "consultation_compte",
  date_evenement: { $gte: dateDebut, $lte: dateFin }
});
print("Consultations de compte dans SESS-EMMA-01 : " + nbConsultations + " (Plusieurs consultations : " + (nbConsultations > 1) + ")");

// 1.4 Distinguer les historiques de virements entrant et sortant avec reference PG
print("\n--- 1.4 HISTORIQUES VIREMENTS SORTANT vs ENTRANT (AVEC REF POSTGRESQL) ---");
print("Virements sortants :");
printjson(dbN.historiques_operations.find({ sens: "sortant" }, { _id: 0, id_op_doc: 1, sens: 1, montant: 1, reference_pg: 1, correlation_id: 1 }).toArray());
print("Virements entrants :");
printjson(dbN.historiques_operations.find({ sens: "entrant" }, { _id: 0, id_op_doc: 1, sens: 1, montant: 1, reference_pg: 1, correlation_id: 1 }).toArray());

// 1.5 Rechercher les remises de cheques en cours de verification
print("\n--- 1.5 REMISES DE CHEQUES EN VERIFICATION ---");
printjson(dbN.evenements_cheques.find({ statut_documentaire: "en_verification" }, { _id: 0 }).toArray());

// 1.6 Filtrer les journaux d'audit par utilisateur, environnement, action et resultat
print("\n--- 1.6 FILTRE JOURNAUX D'AUDIT (role_stagiaire / preprod / refuse) ---");
printjson(dbN.journaux_audit.find(
  { utilisateur_technique: "role_stagiaire", environnement: "preprod", resultat: "refuse" },
  { _id: 0, utilisateur_technique: 1, environnement: 1, action: 1, resultat: 1, date_evenement: 1 }
).toArray());

// 1.7 Rapport des operations suppression_tentee et acces_refuse
print("\n--- 1.7 RAPPORT TENTATIVES DE SUPPRESSION ET ACCES REFUSES ---");
printjson(dbN.journaux_audit.find(
  { action: { $in: ["suppression_tentee", "acces_refuse"] } },
  { _id: 0, utilisateur_technique: 1, environnement: 1, action: 1, resultat: 1 }
).toArray());

// -------------------------------------------------------------------------
// 2. DETECTION ELEMENTAIRE D'ANOMALIES (Regle : >= 5 refus en 10 minutes)
// -------------------------------------------------------------------------
print("\n--- 2. DETECTION D'ANOMALIES (REGLE : >= 5 ACCES REFUSES EN 10 MIN) ---");
const ilYa10Min = new Date(maintenant.getTime() - 10 * 60 * 1000);

["role_stagiaire", "role_admin_labo"].forEach(user => {
  const nbRefus = dbN.journaux_audit.countDocuments({
    utilisateur_technique: user,
    resultat: "refuse",
    date_evenement: { $gte: ilYa10Min }
  });
  if (nbRefus >= 5) {
    print("[ALERTE DECLENCHEE] Utilisateur: " + user + " -> " + nbRefus + " acces refuses en 10 min (Seuil: 5)");
  } else {
    print("[NORMAL - PAS D'ALERTE] Utilisateur: " + user + " -> " + nbRefus + " acces refuses en 10 min (Seuil: 5)");
  }
});

// -------------------------------------------------------------------------
// 3. TRACABILITE CROISEE (Correlation ID + Reference PostgreSQL)
// -------------------------------------------------------------------------
print("\n--- 3. TRACABILITE CROISEE (CORR-EMMA-275 <-> VIR-EMMA-SAMI-001) ---");
print("Etape 1 - Clic / Action client (evenements_navigation) :");
printjson(dbN.evenements_navigation.find({ correlation_id: "CORR-EMMA-275" }, { _id: 0, id_evenement: 1, type_evenement: 1, correlation_id: 1 }).toArray());

print("Etape 2 - Trace de traitement (historiques_operations) :");
printjson(dbN.historiques_operations.find({ correlation_id: "CORR-EMMA-275" }, { _id: 0, id_op_doc: 1, statut_doc: 1, reference_pg: 1, correlation_id: 1 }).toArray());

// ======== STAGING : documents defectueux (collection staging_evenements) ========
print("\n--- STAGING : horodatage absent ou non converti ---");
printjson(dbN.staging_evenements.find({ $or: [{ date_evenement: { $exists: false } }, { date_evenement: { $type: "string" } }] }, { _id: 0, id_evenement: 1, defaut: 1 }).toArray());
print("--- STAGING : session absente ---");
printjson(dbN.staging_evenements.find({ session: { $exists: false } }, { _id: 0, id_evenement: 1, defaut: 1 }).toArray());
