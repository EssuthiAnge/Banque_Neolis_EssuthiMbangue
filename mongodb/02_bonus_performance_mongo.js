// =========================================================================
// BANQUE NEOLIS - BONUS MONGODB (+0.5) : SIMULATION ET INDEXATION (50 000 docs)
// =========================================================================

const dbN = db.getSiblingDB("neolis_dev");

// 1. Nettoyage préalable
dbN.simulation_events_bonus.drop();
print("Collection 'simulation_events_bonus' nettoyée.");

// 2. Génération de 50 000 documents (par lots de 1000)
let batch = [];
for (let i = 1; i <= 50000; i++) {
    batch.push({
        id_evenement: "EVT-BONUS-" + i,
        id_client: "CLIENT-" + (i % 1000),
        type_evenement: (i % 2 === 0) ? "connexion" : "consultation_solde",
        date_evenement: new Date(Date.now() - (i * 60000)),
        appareil: { type: (i % 3 === 0) ? "mobile" : "desktop", os: "Linux" },
        montant: Math.floor(Math.random() * 1000)
    });
    
    if (batch.length === 1000) {
        dbN.simulation_events_bonus.insertMany(batch);
        batch = [];
    }
}
print("50 000 documents insérés.");

// 3. Recherche sélective SANS index
print("\n--- EXPLAIN AVANT INDEX (id_client = 'CLIENT-42') ---");
let expBefore = dbN.simulation_events_bonus.find({ id_client: "CLIENT-42" }).explain("executionStats");
print("Plan : " + expBefore.queryPlanner.winningPlan.stage);
print("Temps d'exécution (ms) : " + expBefore.executionStats.executionTimeMillis);
print("Documents examinés : " + expBefore.executionStats.totalDocsExamined);
print("Documents retournés : " + expBefore.executionStats.nReturned);

// 4. Création de l'index ascendant sur id_client
print("\n--- CRÉATION DE L'INDEX ---");
dbN.simulation_events_bonus.createIndex({ id_client: 1 });
print("Index '{ id_client: 1 }' créé.");

// 5. Recherche sélective AVEC index
print("\n--- EXPLAIN APRÈS INDEX (id_client = 'CLIENT-42') ---");
let expAfter = dbN.simulation_events_bonus.find({ id_client: "CLIENT-42" }).explain("executionStats");
let wp = expAfter.queryPlanner.winningPlan;
let planDetail = wp.inputStage ? (wp.stage + " -> " + wp.inputStage.stage) : wp.stage;
print("Plan : " + planDetail);
print("Temps d'exécution (ms) : " + expAfter.executionStats.executionTimeMillis);
print("Documents examinés : " + expAfter.executionStats.totalDocsExamined);
print("Documents retournés : " + expAfter.executionStats.nReturned);
