// =========================================================================
// BANQUE NEOLIS - PARTIE 3.1 : ROLES ET PRIVILEGES MONGODB (SECURISE)
// =========================================================================
// Aucun secret en dur : les mots de passe proviennent du fichier ignoré .env

const dbNeolis = db.getSiblingDB("neolis_dev");

// 1. Nettoyage préalable (pour rendre le script rejouable)
["mongo_admin", "mongo_app", "mongo_auditeur", "mongo_stagiaire"].forEach(u => {
  try { dbNeolis.dropUser(u); } catch (e) {}
});
try { dbNeolis.dropRole("role_ecriture_audit_seule"); } catch (e) {}

// 2. Rôle personnalisé : Insertion d'événements et d'audit SANS modification ni suppression
dbNeolis.createRole({
  role: "role_ecriture_audit_seule",
  privileges: [
    { resource: { db: "neolis_dev", collection: "evenements_navigation" }, actions: ["find", "insert"] },
    { resource: { db: "neolis_dev", collection: "journaux_audit" }, actions: ["find", "insert"] }
  ],
  roles: []
});

// 3. Création des 4 profils MongoDB
dbNeolis.createUser({
  user: "mongo_admin",
  pwd: process.env.MONGO_ROLE_ADMIN_PASSWORD,
  roles: [{ role: "dbOwner", db: "neolis_dev" }]
});

dbNeolis.createUser({
  user: "mongo_app",
  pwd: process.env.MONGO_ROLE_APP_PASSWORD,
  roles: [{ role: "role_ecriture_audit_seule", db: "neolis_dev" }]
});

dbNeolis.createUser({
  user: "mongo_auditeur",
  pwd: process.env.MONGO_ROLE_AUDITEUR_PASSWORD,
  roles: [{ role: "read", db: "neolis_dev" }]
});

dbNeolis.createUser({
  user: "mongo_stagiaire",
  pwd: process.env.MONGO_ROLE_STAGIAIRE_PASSWORD,
  roles: [{ role: "read", db: "neolis_dev" }]
});

print("Utilisateurs et role immuable d'audit MongoDB crees avec succes !");
