# Projet Oracle

## Structure

- `scripts/partie1/` : schéma, générateur v2, validations et habilitations (l'ancien `03_acces.sql` n'est pas copié).
- `scripts/partie2/` : récupération/Data Pump.
- `scripts/partie3/` : baseline et expériences d'optimisation.
- `scripts/partie4/` : profil, audit et sécurité.
- `tests/` : tests d'intégrité et d'accès ; `tools/` : utilitaires de lancement.
- `results/`, `backup/`, `docs/` : preuves historiques, inchangées.

## Ordre de référence

1. En schéma applicatif dédié, lancer `scripts/partie1/master.sql TEST` ; ce maître appelle le schéma, le chargement v2 et les validations. Le mode COMPLET exige sa procédure de reconstruction contrôlée.
2. Exécuter les sections d'accès (`partie1/03_acces_*`), puis les tests dans `tests/`.
3. Effectuer la récupération (`partie2`), le baseline avant les expériences (`partie3`), puis la sécurité et l'audit (`partie4`).

Les scripts SQL sont à lancer selon leur prérequis Oracle et depuis la racine du projet. Les chemins `/scripts` désignent le montage interne Docker.

## Secret de connexion

Définir `COMMERCE_PASSWORD` dans l'environnement de l'utilisateur avant un lanceur. La valeur n'est jamais stockée dans ce dépôt, les scripts ni les journaux.
