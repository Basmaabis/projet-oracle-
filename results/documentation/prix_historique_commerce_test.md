# Prix historiques et chargements complets dans COMMERCE_TEST

Date d’exécution : 19 décembre 2026. Le changement de générateur et toutes les opérations de données ont été limités à COMMERCE_TEST dans FREEPDB1. COMMERCE_APP n’a été ni modifié ni rechargé.

## Générateur

Le facteur de date est linéaire et déterministe :

```sql
v_price_factor := 0.90 + 0.10 *
  ((date_commande - DATE '2024-01-01') /
   (DATE '2025-12-31' - DATE '2024-01-01'));

prix_unitaire := LEAST(
  CEIL(prix_courant * v_price_factor * 100) / 100,
  prix_courant - 0.01
);
```

Le facteur va de 0,90 à 1,00 sur la période. L’arrondi au centime supérieur préserve la borne basse. Le plafond assure que chaque ligne est au moins un centime moins chère que le prix courant. Les produits générés ont des prix courants d’au moins 5,00. Sur le dernier jeu, le prix historique minimal observé est 4,55 et le ratio historique/courant mesuré va de 0,900000 à 0,999990.

SHA-256 de `test_distributions.sql` vérifié avant et après les exécutions : `6d5860735ac6c0fa2aeaceca2c4b0a6987e50d19e31ac15ee92e74ea83d8147d`, identique à l’empreinte requise. Ce fichier n’a pas été modifié.

## Chargements finaux

| Mesure | COMPLET 1 | COMPLET 2 |
|---|---:|---:|
| Clients | 20 000 | 20 000 |
| Catégories | 30 | 30 |
| Produits | 5 000 | 5 000 |
| Commandes | 200 000 | 200 000 |
| Lignes de commande | 899 211 | 899 211 |
| Durée du bloc de chargement | 75,95 s | 72,68 s |
| Durée murale, purge, chargement et validations inclus | 166,92 s | 223,63 s |
| Hash ordonné des commandes | 18061870331848114754 | 18061870331848114754 |
| Lignes au prix historique différent du prix courant | 899 211 | 899 211 |
| Prix historiques invalides, nul ou égal/supérieur au prix courant | 0 | 0 |
| Facteur historique observé min–max | 0,900000–0,999990 | 0,900000–0,999990 |
| Résultat SQL*Plus | code 0 | code 0 |

## Seuils figés

Les seuils ont été exécutés sans modification dans chaque chargement final. Tous sont PASS.

| Contrôle | Résultat mesuré par run |
|---|---:|
| Clients avec 200–900 commandes | 10 |
| Clients à 4 commandes ou moins | 66,67 % |
| Part des commandes du top 1 % des clients | 7,99 % |
| Annulations globales | 5,01 % |
| Mois avec annulations hors 4–6 % | 0 sur 24 |
| Pics saisonniers à au moins 1,5× la moyenne | 2 en 2024, 2 en 2025 |
| Quantités vendues par les 20 % de produits les plus vendus | 66,97 % |
| Totaux de quantité distincts par produit | 1 074 |
| Dates minimale et maximale | 2024-01-01, 2025-12-31 |
| Mois avec au moins trois statuts | 24 sur 24 |
| Produits par catégorie | 166–167 |
| Clients dont le profil stocké est incohérent | 0 |
| Lignes par commande | 3–6, aucune hors plage |
| Quantités invalides | 0 |
| Gros clients avec au moins trois statuts distincts | minimum observé 5 statuts |
| Seuil des 600 000 lignes | dépassé, 899 211 |

## Preuve des prix et exemples

Le contrôle joint chaque ligne à son produit courant. Les 899 211 lignes diffèrent du prix actuel, et aucune n’a un prix nul, négatif ou égal/supérieur au prix courant.

| Commande | Date | Produit | Prix historique | Prix courant | Baisse mesurée |
|---:|---|---:|---:|---:|---:|
| 1 | 2024-01-01 | 2 | 473,13 | 525,69 | 10,00 % |
| 1 | 2024-01-01 | 14 | 299,96 | 333,28 | 10,00 % |
| 1 | 2024-01-01 | 34 | 739,36 | 821,51 | 10,00 % |
| 85 | 2024-01-01 | 1 | 129,16 | 143,51 | 10,00 % |

Facteur moyen historique/courant mesuré :

| Année | Lignes | Facteur moyen | Facteur min–max | Baisse moyenne |
|---|---:|---:|---:|---:|
| 2024 | 449 028 | 0,927436 | 0,900000–0,951304 | 7,2564 % |
| 2025 | 450 183 | 0,977458 | 0,950137–0,999990 | 2,2542 % |

Les commandes plus anciennes ont ainsi des prix historiques plus bas en moyenne.

## Totaux calculés par commande

Aucune colonne de montant n’est stockée dans COMMANDES. Chaque montant de commande est donc calculé par somme de `quantite * prix_unitaire` pour ses lignes. La somme de ces montants égale la somme de toutes les extensions de ligne, sans écart, et aucune commande n’est sans ligne.

| Mesure | COMPLET 1 | COMPLET 2 |
|---|---:|---:|
| Commandes avec total calculé | 200 000 | 200 000 |
| Somme des totaux de commande | 1 286 325 854,00 | 1 286 325 854,00 |
| Somme de `quantite × prix_unitaire` | 1 286 325 854,00 | 1 286 325 854,00 |
| Différence | 0,00 | 0,00 |
| Commandes sans ligne | 0 | 0 |
| Total de commande minimum | 151,80 | 151,80 |
| Total de commande maximum | 21 648,98 | 21 648,98 |

## Fichiers et preuves

Générateur modifié : `work/oracle_part1/02_chargement_v2.sql`, SHA-256 `b1e0a0a5fe42cd77759544c8e0c5964f2c2a13c422baa1d379acd25aeff363cf`. L’empreinte locale et celle de `/scripts/02_chargement_v2.sql` concordent.

Le mot de passe de COMMERCE_TEST a été réinitialisé pour cette tâche avec l’autorisation donnée. Aucun mot de passe ne figure dans les scripts ou les journaux.

Journaux finaux :

- `work/oracle_part1/logs/chargement_prix_historique_complet_final_1.log`
- `work/oracle_part1/logs/chargement_prix_historique_complet_final_2.log`
- `work/oracle_part1/logs/controle_final_prix_date.log`

Les premiers essais avec `ROUND` ont donné un facteur observé minimum de 0,899671. La formule a été corrigée en `CEIL` puis les deux chargements finaux ont été refaits. Un premier pilote contenait aussi une erreur ORA-00937 dans sa requête de synthèse des totaux. Cette requête a été corrigée avant les exécutions finales, qui sont terminées avec le code SQL*Plus 0.
