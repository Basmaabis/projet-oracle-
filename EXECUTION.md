# Execution de la copie a rendre

Ce parcours est prepare statiquement : aucune reconstruction Oracle n'a ete executee.
Ne pas lancer sur la base existante. Utiliser une instance isolee et vide avec OMF configure.
Le maitre global est `scripts/master_global.sql` : une phase par lancement, jamais toutes les phases automatiquement.
Les scripts peuvent effectuer du DDL, des chargements ou des suppressions : lire chaque phase avant execution.

## Chemins et sessions

La racine contient `scripts`, `tools`, `work` et `results`. Les chemins Python sont resolus depuis le fichier du lanceur, sans dependance a Documents/Codex.
Monter la racine complete du rendu sur `/scripts` pour les scripts historiques utilisant `/scripts/tests` et les journaux `/scripts/logs`.
Les appels `@@` du maitre restent relatifs au fichier SQL. `logs/` contient les nouveaux controles locaux ; `scripts/logs/` est conserve pour un montage du seul sous-dossier scripts, mais ce montage ne suffit pas aux anciens chemins : preferer la racine complete.
Les fichiers generes vont dans `work`, `outputs` ou `logs`. Les preuves historiques dans `results` ne doivent pas etre regenerees ou ecrasees.
Les secrets sont saisis aux invites masquees ou fournis par variables d'environnement ; aucun secret ne doit etre passe en argument de commande.

## Ordre global

| Ordre | Session / lanceur | Action |
|---|---|---|
| 1 | SYSDBA | `@scripts/master_global.sql ADMIN TEST` : controle de schema absent et creation administrative |
| 2 | COMMERCE_APP, nouvelle session | `@scripts/master_global.sql DONNEES TEST` : schema, generateur v2, validations, sans composite |
| 3 | SYSDBA | `@scripts/master_global.sql ACCES_ADMIN TEST` : roles, comptes, CREATE VIEW temporaire |
| 4 | COMMERCE_APP | `@scripts/master_global.sql ACCES_APP TEST` : vues et droits objet |
| 5 | SYSDBA puis comptes aux invites | `@scripts/master_global.sql TEST_ACCES TEST` |
| 6 | Data Pump, scenario incident dedie | Recuperation manuelle : suivre `results/documentation/rapport_recuperation_six_essais.md`, garder dump, T0/T1, phases, RTO/RPO et validations ; ne pas lancer le vieux scenario de suppression COMMERCE_APP |
| 7 | Python, COMMERCE_PASSWORD dans environnement | `python scripts/partie3/baseline_runner.py` puis `python scripts/partie3/experiences_reprise_runner.py` ; le baseline doit preceder tout composite |
| 8 | Python, memes parametres | `python scripts/partie3/ab_cout_runner.py` : cout/robustesse ; ce lanceur laisse le composite final present |
| 9 | COMMERCE_APP | `@scripts/master_global.sql INDEX TEST` : creation idempotente de l'index retenu apres les mesures, pas avant |
| 10 | Revue manuelle de securite | `scripts/partie4/05_securite.sql` fourni separement ; il change profils, politiques, procedures et etats des comptes ; son execution n'est pas automatisee par le maitre |
| 11 | SYSDBA, apres tous les tests | `@scripts/master_global.sql FINALISATION TEST` : revoke CREATE VIEW/CREATE TABLE et verrouillage proprietaire |

Remplacer TEST par COMPLET au premier chargement complet uniquement dans une autre instance vide, ou apres une procedure de reconstruction explicitement autorisee. Ne pas relancer DONNEES COMPLET sur le schema TEST peuple : le garde doit refuser.
Avant les lanceurs Python definir ORACLE_CONTAINER et ORACLE_CONFIRM_TARGET avec la meme cible isolee ; les controles existants verifient cette identite. Les six droits V$ de mesure sont des prerequis administratifs temporaires, a accorder separement apres revue puis revoquer a la cloture. Aucun octroi supplementaire n'est automatise ici.
Les lanceurs PowerShell historiques d'optimisation ne sont pas le protocole final ; utiliser les lanceurs Python ci-dessus.

## Limites du rendu

Data Pump, les preparations de COMMERCE_INCIDENT/COMMERCE_TEST et la securite restent des etapes specialisees a superviser ; le maitre ne recree pas leurs resultats historiques.
Le dump et les outils Oracle/Docker/Python sont des prerequis externes. Les fichiers .par de partie 2 restent conserves.
Le rapport academique consolide doit encore etre ajoute. Les scans et controles statiques ne prouvent pas une reconstruction reelle.
