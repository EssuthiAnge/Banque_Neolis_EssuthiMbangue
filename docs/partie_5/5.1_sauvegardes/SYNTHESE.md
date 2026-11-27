# Synthèse – Partie 5.1 : Stratégie de sauvegarde et restauration

## 1. Métadonnées des sauvegardes réalisées
- **PostgreSQL (`pg_dump -Fc`)** : Exécuté par `postgre_root` sur `neolis_dev`, format binaire compressé, vérifié par empreinte **SHA-256** (`sauvegardes/postgresql/`).
- **MongoDB (`mongodump`)** : Exécuté par `mongo_root` sur `neolis_dev` (collections de navigation, opérations, chèques, audit et simulation), archivé dans `sauvegardes/mongodb/`.
- **Avertissement historique** : Ces sauvegardes protègent uniquement le laboratoire reconstruit ; elles ne permettent pas de retrouver les soldes historiques supprimés avant leur création.

## 2. Conservation externe et principe 3-2-1
- **3 copies** : Données actives dans les volumes Docker + copie locale sur l'hôte (`sauvegardes/postgresql/` et `sauvegardes/mongodb/`) + copie externe séparée par moteur (`sauvegardes/copie_externe/postgresql/` et `sauvegardes/copie_externe/mongodb/`).
- **2 supports différents** : Disque SSD local et stockage externe isolé (synchronisable vers un stockage objet distant chiffré).
- **1 copie hors site** : Dépôt externe déconnecté de l'environnement actif.

## 3. Automatisation, intégrité et objectifs RTO / RPO
- **Fréquence et rotation** : Sauvegarde quotidienne automatisée à 02h00 via `cron` / `anacron`, rétention de 7 jours en quotidien et 4 semaines en hebdomadaire.
- **Intégrité et alerte** : Contrôle automatique via `sha256sum -c` avant toute restauration ; arrêt immédiat (`set -euo pipefail`) et alerte administrateur en cas d'échec.
- **Adéquation RTO / RPO** :
  - **RPO cible (24h)** : Soutenu par la sauvegarde quotidienne nocturne.
  - **RTO cible (2h)** : Largement soutenu (restaurations complètes mesurées en quelques secondes en laboratoire).
