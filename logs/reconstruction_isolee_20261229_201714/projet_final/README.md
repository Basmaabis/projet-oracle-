# Projet Oracle

## Structure

- `scripts/partie1/` : schÃ©ma, gÃ©nÃ©rateur v2, validations et habilitations (l'ancien `03_acces.sql` n'est pas copiÃ©).
- `scripts/partie2/` : rÃ©cupÃ©ration/Data Pump.
- `scripts/partie3/` : baseline et expÃ©riences d'optimisation.
- `scripts/partie4/` : profil, audit et sÃ©curitÃ©.
- `scripts/tests/` : tests SQL d'intÃ©gritÃ© et d'accÃ¨s ; `tests/` : utilitaire Python de rÃ©sumÃ© des tests ; `tools/` : utilitaires de lancement.
- `results/` : preuves historiques, inchangÃ©es.

## Ordre de rÃ©fÃ©rence

1. En schÃ©ma applicatif dÃ©diÃ©, lancer `scripts/partie1/master.sql COMPLET` ; ce maÃ®tre appelle le schÃ©ma, le chargement v2 et les validations. Le mode COMPLET exige sa procÃ©dure de reconstruction contrÃ´lÃ©e.
2. ExÃ©cuter les sections d'accÃ¨s (`partie1/03_acces_*`), puis les tests SQL dans `scripts/tests/`.
3. Effectuer la rÃ©cupÃ©ration (`partie2`), le baseline avant les expÃ©riences (`partie3`), puis la sÃ©curitÃ© et l'audit (`partie4`).

Les scripts SQL sont Ã  lancer selon leur prÃ©requis Oracle et depuis la racine du projet. Les chemins `/scripts` dÃ©signent le montage interne Docker.

## Secret de connexion

DÃ©finir `COMMERCE_PASSWORD` dans l'environnement de l'utilisateur avant un lanceur. La valeur n'est jamais stockÃ©e dans ce dÃ©pÃ´t, les scripts ni les journaux.

## Lancement global

Voir [EXECUTION.md](EXECUTION.md) et le [maitre global par phase](scripts/master_global.sql). Le chargement de partie 1 ne cree plus le composite : baseline et experiences avant la phase INDEX. Les sessions administratives et applicatives restent distinctes. Les dossiers logs sont prepares ; aucune reconstruction reelle validee.

## Environnement et preuves livrÃ©es

Oracle AI Database 26ai Free, version 23.26.4.0.0 ; PDB FREEPDB1. PropriÃ©taire mÃ©tier COMMERCE_APP ; comptes APP_OPERATEUR et APP_REPORTING ; schÃ©mas de travail COMMERCE_INCIDENT, COMMERCE_TEST et COMMERCE_RESTORE_CHECK. Les Ã©tats des comptes sont historiques et ne sont pas supposÃ©s actuels.

Chargement COMPLET applicatif : 54,11 secondes, selon results/rechargement_commerce_app_20261219.log, ligne DUREE_SECONDES=54.11. Volumes de rÃ©fÃ©rence : 20 000 clients, 30 catÃ©gories, 5 000 produits, 200 000 commandes et 899 211 lignes. Cette mesure n'est pas une nouvelle exÃ©cution.

Ordre : administration et chargement COMPLET, accÃ¨s et vues, phase PROCEDURE, tests d'accÃ¨s, rÃ©cupÃ©ration dÃ©diÃ©e, baseline sans composite, expÃ©riences, index retenu, sÃ©curitÃ© supervisÃ©e, FINALISATION. En reprise, MAINTENANCE en SYSDBA permet de dÃ©verrouiller le propriÃ©taire sans recrÃ©er ses donnÃ©es. Voir EXECUTION.md pour les limites et le fichier local de secrets ignorÃ©. Reconstruction rÃ©elle complÃ¨te : non testÃ©e.

Les entrées fixes des lanceurs de partie 3 sont livrées dans `scripts/partie3/ressources/` ; `work/` sert aux nouvelles sorties. Pour les secrets privés, utiliser le modèle [secrets_local.example.sql](secrets_local.example.sql) et suivre [EXECUTION.md](EXECUTION.md). Le fichier réel secrets_local.sql reste ignoré. La durée historique 54,11 s correspond au chargeur COMPLET (journal livré, lignes 6 à 11), hors suppression préalable et validations.
