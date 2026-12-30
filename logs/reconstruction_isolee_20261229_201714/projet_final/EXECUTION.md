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
| 1 | SYSDBA | `@scripts/master_global.sql ADMIN COMPLET` : controle de schema absent et creation administrative |
| 2 | COMMERCE_APP, nouvelle session | `@scripts/master_global.sql DONNEES COMPLET` : schema, generateur v2, validations, sans composite |
| 3 | SYSDBA | `@scripts/master_global.sql ACCES_ADMIN COMPLET` : roles, comptes, CREATE VIEW temporaire |
| 4 | COMMERCE_APP | `@scripts/master_global.sql ACCES_APP COMPLET` : vues et droits objet |
| 4b | SYSDBA | `@scripts/master_global.sql PROCEDURE COMPLET` : procedure securisee et EXECUTE avant tests |
| 5 | SYSDBA puis comptes via fichier local | `@scripts/master_global.sql TEST_ACCES COMPLET` |
| 6 | Data Pump, scenario incident dedie | Recuperation manuelle : suivre `results/documentation/rapport_recuperation_six_essais.md`, garder dump, T0/T1, phases, RTO/RPO et validations ; ne pas lancer le vieux scenario de suppression COMMERCE_APP |
| 7 | Python, COMMERCE_PASSWORD dans environnement | `python scripts/partie3/baseline_runner.py` puis `python scripts/partie3/experiences_reprise_runner.py` ; le baseline doit preceder tout composite |
| 8 | Python, memes parametres | `python scripts/partie3/ab_cout_runner.py` : cout/robustesse ; ce lanceur laisse le composite final present |
| 9 | COMMERCE_APP | `@scripts/master_global.sql INDEX COMPLET` : creation idempotente de l'index retenu apres les mesures, pas avant |
| 10 | Revue manuelle de securite | `scripts/partie4/05_securite.sql` fourni separement ; il change profils, politiques, procedures et etats des comptes ; son execution n'est pas automatisee par le maitre |
| 11 | SYSDBA, apres tous les tests | `@scripts/master_global.sql FINALISATION COMPLET` : revoke CREATE VIEW/CREATE TABLE et verrouillage proprietaire |

La reconstruction finale utilise COMPLET. TEST est reserve a un essai distinct. Sur un jeu COMPLET deja conforme, DONNEES verifie les controles et ignore le chargement ; un jeu peuple incomplet ou non conforme doit provoquer une erreur, sans suppression automatique.
Avant les lanceurs Python definir ORACLE_CONTAINER et ORACLE_CONFIRM_TARGET avec la meme cible isolee ; les controles existants verifient cette identite. Les six droits V$ de mesure sont des prerequis administratifs temporaires, a accorder separement apres revue puis revoquer a la cloture. Aucun octroi supplementaire n'est automatise ici.
Les lanceurs PowerShell historiques d'optimisation ne sont pas le protocole final ; utiliser les lanceurs Python ci-dessus.

## Limites du rendu

Data Pump, les preparations de COMMERCE_INCIDENT/COMMERCE_TEST et la securite restent des etapes specialisees a superviser ; le maitre ne recree pas leurs resultats historiques.
Le dump et les outils Oracle/Docker/Python sont des prerequis externes. Les fichiers .par de partie 2 restent conserves.

## Corrections de coherence

Scenario principal : scripts/partie2/incident_scenario.sql, IDs 910000001 a 910000300, 900 lignes et suppression juillet 2025. La source historique 3 commandes et les recup_* de fevrier sont hors parcours principal. Les preuves associees sont results/logs/incident_trials_20261220_140907 et results/documentation/essais_recuperation_horodatages.csv. Les anciens dumps et SCN sont historiques, pas des parametres reutilisables pour une nouvelle sauvegarde.

Avant reprise avec compte verrouille : phase MAINTENANCE en SYSDBA ; puis session applicative distincte. Cela deverrouille le compte ; les gardes de chaque phase conservent les objets conformes et refusent les etats partiels. Ces gardes ne sont pas encore validees par une relance Oracle reelle. FINALISATION reste la derniere phase.

Creer une seule fois secrets_local.sql a la racine, fichier ignore par Git. Variables SQL*Plus attendues : CONFIRMATION (INSTANCE_ISOLEE), p_initial_pwd, p_operateur_pwd, p_reporting_pwd, incident_pwd. Fournir les valeurs par DEFINE, hors journal et avec ECHO/VERIFY OFF. Aucun fichier de secrets ni aucune valeur n'est genere par le projet. Ne jamais ajouter ce fichier a Git. Les valeurs contenant esperluette, guillemet double ou retour ligne ne sont pas prises en charge par ce mecanisme de substitution.

Les PAUSE et invites ACCEPT ont ete retires du parcours modifie. Les sessions, preparatifs Data Pump, controles d'isolement et revue de securite restent supervises. 05_securite.sql ne cree pas de tables incident par CTAS : il exige un import Data Pump complet de COMMERCE_INCIDENT, avec les six tables dont le marqueur et les 34 contraintes valides (32 metier et 2 de provenance). La preparation des sessions et des secrets reste necessaire ; le lancement complet sans intervention n'est pas valide. La demonstration vulnerable fournie reste inchangee et n'est pas automatisee par le maitre.

## Preparation privee et dependances

Copier secrets_local.example.sql en secrets_local.sql puis remplacer les valeurs factices localement. Le premier est publiable ; le second doit rester ignore et hors archive. Aucun secret reel n'est genere. Charger ce fichier uniquement avec ECHO et VERIFY OFF, avant SPOOL. Les exemples ne sont pas des identifiants utilisables.

Les lanceurs canoniques de scripts/partie3 lisent leurs entrees fixes dans scripts/partie3/ressources et leurs sources dans scripts/partie3. work devient leur destination de sorties creee automatiquement ; les scripts historiques sous work ne sont pas les entrees du clone propre. La synthese baseline livree est une reference historique, pas la preuve d'un nouveau baseline : pour une nouvelle campagne, mettre a jour explicitement cette reference apres mesure reelle. Le lanceur audit attend COMMERCE_INCIDENT_PASSWORD pour sa session incident. Les dependances ne sont pas commitees par cette correction : les ajouter apres revue, sans ajouter work en bloc.

Chargement : un schema absent ou cinq tables vides peut etre charge. Un jeu deja peuple aux volumes attendus et avec 34 contraintes validees passe les controles de volumes, integrite et distributions puis est conserve. Un jeu partiel ou non conforme provoque une erreur ; aucune suppression automatique. L'absence d'import COMMERCE_INCIDENT provoque desormais une erreur avant modification du profil ; aucun schema ni table incident n'est cree par CTAS. Importer le schema complet via Data Pump en amont.

La duree 54,11 s est explicitement rattachee au mode COMPLET par results/rechargement_commerce_app_20261219.log, lignes 6 a 11 : substitution COMPLET, 200000 commandes, 899211 lignes, DUREE_SECONDES=54.11. Elle mesure le chargeur, pas la suppression prealable ni toutes les validations.

## Prealable reseau observe pendant le test isole

Le premier demarrage sans reseau a echoue avant les scripts du projet avec ORA-00600 [ksipc: no private ips avail for use]. Un reseau Docker interne dedie, sans port publie et sans autre conteneur, fournit une interface IP. Le garde de cible accepte ce cas apres verification de Internal et de la liste des conteneurs. Cette observation ne valide pas encore la reconstruction.
