# Projet Oracle

## Structure

- `scripts/partie1/` : schÃ©ma, gÃ©nÃ©rateur v2, validations et habilitations (l'ancien `03_acces.sql` n'est pas copiÃ©).
- `scripts/partie2/` : rÃ©cupÃ©ration/Data Pump.
- `scripts/partie3/` : baseline et expÃ©riences d'optimisation.
- `scripts/partie4/` : profil, audit et sÃ©curitÃ©.
- `scripts/tests/` : tests SQL d'intÃ©gritÃ© et d'accÃ¨s ; `tests/` : utilitaire Python de rÃ©sumÃ© des tests ; `tools/` : utilitaires de lancement.
- `results/` : preuves historiques, inchangÃ©es.

## Ordre de rÃ©fÃ©rence

1. En schÃ©ma applicatif dÃ©diÃ©, lancer `scripts/partie1/master.sql TEST` ; ce maÃ®tre appelle le schÃ©ma, le chargement v2 et les validations. Le mode COMPLET exige sa procÃ©dure de reconstruction contrÃ´lÃ©e.
2. ExÃ©cuter les sections d'accÃ¨s (`partie1/03_acces_*`), puis les tests SQL dans `scripts/tests/`.
3. Effectuer la rÃ©cupÃ©ration (`partie2`), le baseline avant les expÃ©riences (`partie3`), puis la sÃ©curitÃ© et l'audit (`partie4`).

Les scripts SQL sont Ã  lancer selon leur prÃ©requis Oracle et depuis la racine du projet. Les chemins `/scripts` dÃ©signent le montage interne Docker.

## Secret de connexion

DÃ©finir `COMMERCE_PASSWORD` dans l'environnement de l'utilisateur avant un lanceur. La valeur n'est jamais stockÃ©e dans ce dÃ©pÃ´t, les scripts ni les journaux.

## Lancement global

Voir [EXECUTION.md](EXECUTION.md) et le [maitre global par phase](scripts/master_global.sql). Le chargement de partie 1 ne cree plus le composite : baseline et experiences avant la phase INDEX. Les sessions administratives et applicatives restent distinctes. Les dossiers logs sont prepares ; aucune reconstruction reelle validee.
