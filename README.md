# Projet Oracle
<img width="491" height="188" alt="image" src="https://github.com/user-attachments/assets/912d877f-7e31-494f-b4da-f098c0c3ff21" />


## Prérequis

- Docker Desktop et Docker CLI, avec un conteneur Oracle Database Free accessible.
- SQL*Plus pour Oracle 26ai Free et le PDB `FREEPDB1` ouvert. Les journaux livrés indiquent Oracle AI Database 26ai Free, version `23.26.4.0.0`.
- Monter la racine du projet dans le conteneur sous `/scripts` : les scripts SQL utilisent ce chemin.
- Pour les lanceurs Python de la partie 3, disposer de Python 3 et des bibliothèques indiquées par les scripts.
- Avant le lancement, copier `secrets_local.example.sql` en `secrets_local.sql` et remplacer localement les valeurs factices. Ce fichier privé est ignoré par Git; ne jamais placer les mots de passe dans le dépôt ou les journaux.

## Comptes Oracle

| Compte | Utilisation |
| --- | --- |
| `SYS AS SYSDBA` | Administration, configuration des accès, contrôles de sécurité et finalisation. |
| `COMMERCE_APP` | Propriétaire du schéma métier; chargement COMPLET, vues et index. |
| `APP_OPERATEUR` | Tests des droits opérateur et de la procédure sécurisée. |
| `APP_REPORTING` | Tests des vues et des refus d’accès aux tables métier. |
| `COMMERCE_INCIDENT` | Scénarios isolés de récupération et d’audit; son import Data Pump complet est requis par `05_securite.sql`. |
| `COMMERCE_TEST` | Scénario isolé de procédure vulnérable. |
| `COMMERCE_RESTORE_CHECK` | Vérifications de restauration. |

## Ordre d’exécution

Depuis la racine du projet, lancer les phases du maître global séparément et avec le compte requis :

1. `ADMIN COMPLET` en `SYS AS SYSDBA`.
2. `DONNEES COMPLET` en `COMMERCE_APP`.
3. `ACCES_ADMIN` en `SYS AS SYSDBA`, puis `ACCES_APP` en `COMMERCE_APP`.
4. `PROCEDURE` en `SYS AS SYSDBA`, puis `TEST_ACCES` en `SYS AS SYSDBA` (le script ouvre les sessions de test).
5. Partie 2 : import initial et point T0 requis, puis suivre scripts/partie2/04_recuperation.sql et ses prérequis.
6. Partie 3 : exécuter le baseline puis les expériences; créer l’index retenu avec la phase `INDEX` en `COMMERCE_APP` après les mesures.
7. Partie 4 : exécuter `scripts/partie4/05_securite.sql` en SYSDBA après l’import complet de `COMMERCE_INCIDENT` et les prérequis du script.
8. Terminer par `FINALISATION` en SYSDBA.

Le maître global s’invoque avec `@scripts/master_global.sql PHASE COMPLET`. `05_securite.sql`, la récupération et les mesures de la partie 3 sont des étapes distinctes; suivre leurs prérequis avant de les lancer.

## Durée du chargement

Le journal `results/rechargement_commerce_app_20261219.log` indique `54.11` secondes pour le chargement applicatif en mode `COMPLET` (environ 55 secondes). Cette durée correspond au chargement; elle exclut la suppression préalable et les validations.
