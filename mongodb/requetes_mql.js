// =========================================================================
// BANQUE NEOLIS - RECUEIL CONSOLIDE DES REQUETES MQL (PARTIE 4 & 6.2)
// =========================================================================
// Ce fichier regroupe et commente l'ensemble des requetes MQL executees
// sur la base neolis_dev (detaillees dans 03_requetes_mql_4_1.js et 04_requetes_mql_4_2.js).

const dbN = db.getSiblingDB("neolis_dev");

// [F1] Consultation des evenements de navigation d'un client et d'une session
// Objectif : Reconstituer chronologiquement le parcours utilisateur (sort date_evenement: 1)
dbN.evenements_navigation.find(
  { id_client: "CLT-9998", session: "SESS-EMMA-01" },
  { _id: 0, id_evenement: 1, type_evenement: 1, date_evenement: 1, correlation_id: 1 }
).sort({ date_evenement: 1 });

// [F2] Filtrage multi-criteres (type, periode BSON Date, origine, appareil, compte masque)
// Objectif : Isoler les consultations de compte effectuees sur ordinateur sur une journee
dbN.evenements_navigation.find({
  type_evenement: "consultation_compte",
  origine: "web",
  "appareil.type": "desktop",
  "contexte.compte_masque": "FR76****1111",
  date_evenement: { $gte: new Date("2026-11-26T00:00:00Z"), $lte: new Date("2026-11-26T23:59:59Z") }
});

// [F3] Recherche des historiques de virements (entrant/sortant) avec reference PostgreSQL
// Objectif : Assurer la tracabilite croisee entre le journal documentaire et le registre SQL
dbN.historiques_operations.find(
  { sens: "sortant", reference_pg: { $exists: true } },
  { _id: 0, id_op_doc: 1, sens: 1, montant: 1, reference_pg: 1, correlation_id: 1 }
);

// [F4] Suivi des remises de cheques en cours de verification
// Objectif : Lister les cheques deposes necessitant un controle documentaire
dbN.evenements_cheques.find(
  { statut_documentaire: "en_verification" },
  { _id: 0, reference_cheque: 1, id_client: 1, montant: 1, statut_documentaire: 1 }
);

// [F5] Analyse des journaux d'audit et detection d'anomalies (>= 5 refus en 10 min)
// Objectif : Compter les tentatives refusees par utilisateur technique sans pipeline d'agregation
const ilYa10Min = new Date(Date.now() - 10 * 60 * 1000);
dbN.journaux_audit.countDocuments({
  utilisateur_technique: "role_stagiaire",
  resultat: "refuse",
  date_evenement: { $gte: ilYa10Min }
});
