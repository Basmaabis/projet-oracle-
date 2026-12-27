# Validation du générateur Oracle v2

Date d’exécution : 19 décembre 2026. Tous les essais de génération ont été réalisés dans `COMMERCE_TEST`, PDB `FREEPDB1`. Aucun effacement ni rechargement n’a visé `COMMERCE_APP`.

## Sauvegarde préalable

L’export Data Pump de `COMMERCE_APP` s’est terminé avec succès en 34 secondes. Le fichier `commerce_app_pre_distribution_fix_20261219.dmp` fait 20 578 304 octets dans le répertoire Oracle `DATA_PUMP_DIR`, sous `/opt/oracle/admin/FREE/dpdump/5E1706E2311507E3E0630B00580ADA81/`. Son SHA-256 est `0fdd694ae21a26cb5f989f11f3882efad793f025d7f12d61a059091d7aab3ed7`.

Le journal Data Pump confirme les lignes suivantes.

| Table | Lignes exportées |
|---|---:|
| CLIENTS | 20 000 |
| CATEGORIES | 30 |
| PRODUITS | 5 000 |
| COMMANDES | 200 000 |
| LIGNES_COMMANDE | 600 000 |
| COMMERCE_PROJECT_MARKER | 1 |

Journal local : `projet-oracle/work/oracle_part1/logs/commerce_app_pre_distribution_fix_20261219.log`.

## Mode TEST v2

Le test a été exécuté deux fois avec `DBMS_RANDOM.SEED(23042024)` et les mêmes paramètres. Chaque exécution a produit 20 000 clients, 30 catégories, 5 000 produits, 100 000 commandes et 449 555 lignes. Les durées du bloc de chargement mesurées avec `DBMS_UTILITY.GET_TIME` étaient de 12,67 secondes puis 15,98 secondes.

| Contrôle | Résultat observé | Statut |
|---|---:|---|
| Clients à 200–900 commandes | 10 | PASS |
| Clients à 4 commandes ou moins | 69,16 % | PASS, minimum 40 % |
| Commandes du top 1 % des clients | 9,37 % | PASS, sous 15 % |
| Annulations globales | 4,92 % | PASS |
| Annulations mensuelles | 4,20–5,57 %, aucun mois hors seuil | PASS, seuil 4–6 % |
| Pics mensuels au moins 1,5 fois la moyenne | 2 en 2024 et 2 en 2025 | PASS |
| Commandes lors des pics | juillet 2024 8 431, décembre 2024 8 235, juillet 2025 8 280, décembre 2025 8 309 | mesuré |
| Quantité vendue par les 20 % de produits les plus vendus | 67,26 % | PASS, seuil 60–85 % |
| Quantités totales distinctes par produit | 774 | PASS, minimum 100 |
| Dates minimale et maximale | 2024-01-01 et 2025-12-31 | PASS |
| Lignes par commande | 3 à 6, aucune commande hors plage | PASS |
| Quantités par ligne | entières de 1 à 5, aucune invalide | PASS |
| Produits par catégorie | 166 ou 167 chacun | PASS, répartition en nombre équilibrée |
| Part de quantité vendue par catégorie | 3,21–4,80 % | mesuré, aucun seuil n’a été imposé |
| Commandes anciennes non annulées marquées LIVREE | 75,11 % | PASS, au moins 65 % |
| Commandes récentes marquées LIVREE | 0 | PASS |

Profils enregistrés après la génération : 10 `GROS` avec 313 à 894 commandes, 13 831 `OCCASIONNEL` avec 1 à 4 commandes, et 6 159 `REGULIER` avec 5 à 19 commandes. Le champ profil est contrôlé contre le nombre de commandes effectivement généré.

Les sommes des empreintes SHA-256 des lignes donnent les mêmes cinq valeurs sur les deux chargements. Valeurs comparées : `CATEGORIES` 16284828163975548916, `CLIENTS` 11568887273745382366052, `PRODUITS` 2901288373425136913367, `COMMANDES` 57522806381523243826508, `LIGNES_COMMANDE` 259235937785802014688624. Il s’agit d’une somme de valeurs d’empreinte par ligne, ce qui fournit un contrôle reproductible avec un risque théorique de collision lié à l’agrégation.

La courbe de Lorenz des quantités cumulées par décile de produits, du moins vendu au plus vendu, est de 2,04 %, 4,68 %, 7,71 %, 11,14 %, 15,07 %, 19,69 %, 25,34 %, 32,74 %, 44,12 % et 100 %.

Les journaux finaux sont dans `projet-oracle/work/oracle_part1/logs/` avec le suffixe `_final3.log`. Le journal complémentaire est `verification_v2_complementaire_final3.log`.

## Mode COMPLET v2 dans COMMERCE_TEST

Le mode COMPLET a été exécuté deux fois dans le seul schéma `COMMERCE_TEST`, avec la même graine. Les données du schéma de test ont été supprimées par lots enfant-parent entre les chargements. Les durées mesurées étaient **30,67 s** et **29,31 s**.

| Contrôle à pleine échelle | Résultat observé | Statut |
|---|---:|---|
| Clients, catégories, produits | 20 000, 30, 5 000 | PASS |
| Commandes et lignes | 200 000 et 899 211 | PASS |
| Clients à 200–900 commandes | 10 | PASS |
| Clients à 4 commandes ou moins | 66,67 % | PASS |
| Part des commandes du top 1 % | 7,99 % | PASS |
| Annulations globales | 5,01 % | PASS |
| Annulations par mois | 4,65–5,48 %, aucun mois hors seuil | PASS |
| Pics saisonniers | 2 en 2024, 2 en 2025 | PASS |
| Quantités du top 20 % de produits | 66,97 % | PASS |
| Quantités totales distinctes par produit | 1 074 | PASS |
| Dates minimale et maximale | 2024-01-01 et 2025-12-31 | PASS |
| Mois avec au moins trois statuts | 24 sur 24 | PASS |
| Statuts distincts pour chacun des dix gros clients | minimum 5 | PASS |
| Produits par catégorie | 166 ou 167 | PASS |
| Profils stockés incohérents | 0 | PASS |

Les profils observés sont 10 `GROS` avec 313–894 commandes, 13 333 `OCCASIONNEL` avec 1–4 commandes, et 6 657 `REGULIER` avec 5–54 commandes.

### Matrice mois × statut

| Mois | Annulée | En attente | Payée | Expédiée | Livrée |
|---|---:|---:|---:|---:|---:|
| 2024-01 | 333 | 147 | 471 | 957 | 4 727 |
| 2024-02 | 325 | 99 | 529 | 970 | 4 754 |
| 2024-03 | 337 | 136 | 495 | 942 | 4 914 |
| 2024-04 | 337 | 127 | 504 | 945 | 4 669 |
| 2024-05 | 330 | 121 | 445 | 941 | 4 811 |
| 2024-06 | 309 | 125 | 492 | 926 | 4 758 |
| 2024-07 | 881 | 304 | 1 296 | 2 339 | 11 927 |
| 2024-08 | 325 | 143 | 540 | 910 | 4 670 |
| 2024-09 | 356 | 123 | 507 | 970 | 4 878 |
| 2024-10 | 307 | 136 | 497 | 918 | 4 740 |
| 2024-11 | 366 | 125 | 490 | 962 | 4 730 |
| 2024-12 | 824 | 306 | 1 232 | 2 339 | 11 840 |
| 2025-01 | 333 | 318 | 1 241 | 1 953 | 2 879 |
| 2025-02 | 350 | 321 | 1 299 | 1 919 | 2 832 |
| 2025-03 | 354 | 347 | 1 260 | 2 003 | 2 816 |
| 2025-04 | 343 | 330 | 1 257 | 1 900 | 2 846 |
| 2025-05 | 332 | 323 | 1 302 | 1 818 | 2 910 |
| 2025-06 | 324 | 326 | 1 251 | 1 904 | 2 863 |
| 2025-07 | 797 | 796 | 3 143 | 4 627 | 7 065 |
| 2025-08 | 345 | 352 | 1 297 | 1 859 | 2 805 |
| 2025-09 | 317 | 300 | 1 279 | 1 855 | 2 911 |
| 2025-10 | 336 | 326 | 1 234 | 1 902 | 2 933 |
| 2025-11 | 318 | 2 752 | 2 189 | 1 253 | 83 |
| 2025-12 | 842 | 7 159 | 5 603 | 3 111 | 0 |

Le générateur v2 choisit le statut selon l’âge de la commande et un tirage aléatoire. Il ne dérive plus le statut d’un reste `MOD` partagé avec la date. Les différences mensuelles restent attendues, car l’âge des commandes varie avec leurs dates. La matrice montre au moins trois statuts par mois et les annulations entre 4 % et 6 % dans chaque mois.

### Hash ordonné et prix historiques

L’empreinte ordonnée porte sur `(id_commande, id_client, date_commande, statut)`, triée sur ces quatre champs. Elle vaut `18061870331848114754` pour 200 000 lignes lors des deux chargements. Il s’agit d’un checksum ordonné 64 bits construit à partir d’empreintes SHA-256 de lignes, et non d’un SHA-256 global.

Avant modification du prix courant, `prix_unitaire <> prix_courant` concerne **0 ligne**. Dans une transaction COMMERCE_TEST, le prix courant du produit 1 a été temporairement augmenté de 1. Les **36 076 lignes** associées ont alors conservé leur prix historique. Exemples observés, commandes 2, 7, 16, 17 et 21, prix historique 143,51 contre prix courant 144,51. Après `ROLLBACK`, le compte de divergences est revenu à 0.

### USER_SEGMENTS après le second COMPLET

| Segment | Type | Mo |
|---|---|---:|
| CATEGORIES | TABLE | 0,063 |
| CLIENTS | TABLE | 2 |
| COMMANDES | TABLE | 7 |
| LIGNES_COMMANDE | TABLE | 22 |
| PRODUITS | TABLE | 0,25 |
| COMMERCE_PROJECT_MARKER | TABLE | 0,063 |
| IX_COMMANDES_CLIENT_DATE | INDEX | 7 |
| IX_LIGNES_PRODUIT | INDEX | 21 |
| IX_PRODUITS_CATEGORIE | INDEX | 0,25 |
| PK_CATEGORIES | INDEX | 0,063 |
| PK_CLIENTS | INDEX | 0,438 |
| PK_COMMANDES | INDEX | 4 |
| PK_COMMERCE_PROJECT_MARKER | INDEX | 0,063 |
| PK_LIGNES_COMMANDE | INDEX | 29 |
| PK_PRODUITS | INDEX | 0,188 |
| UQ_CATEGORIES_NOM | INDEX | 0,063 |
| UQ_CLIENTS_EMAIL | INDEX | 2 |
| **Total tables** | 6 segments | **31,375** |
| **Total index** | 11 segments | **64,063** |

`TS_COMMERCE_TEST` a un fichier de 128 Mo, extensible jusqu’à 1 024 Mo, avec 27 Mo libres après le second chargement. Le quota de `COMMERCE_TEST` est de 1 024 Mo. Les 34 contraintes sont `ENABLED VALIDATED`.

Le SHA-256 du fichier final `test_distributions.sql` est `6D5860735AC6C0FA2AEACECA2C4B0A6987E50D19E31AC15EE92E74EA83D8147D`. L’historique des critères, y compris le filtre de catégorie temporaire, est consigné dans `projet-oracle/work/oracle_part1/historique_seuils_distributions.md`.

## Jeu actuel de COMMERCE_APP

Les comptages après l’export sont toujours 20 000 clients, 30 catégories, 5 000 produits, 200 000 commandes et 600 000 lignes. Le profil actuel demeure **FAIL**. Le contrôle renforcé a signalé notamment 0 client entre 200 et 900 commandes, 0 % de clients à 4 commandes ou moins, 50,50 % des commandes dans le top 1 %, 13 010 profils stockés incohérents, des annulations hors de la plage mensuelle dans les 24 mois, aucun pic saisonnier en 2025, deux quantités distinctes par produit et des dates observées du 3 janvier 2024 au 30 décembre 2025.

Le contrôle antérieur ne vérifiait pas la correspondance du champ `CLIENTS.PROFIL` avec le comportement mesuré. Le nouveau contrôle l’explicite. Journal : `projet-oracle/work/oracle_part1/logs/test_distributions_avant_v2_final.log`.

## Suite proposée pour COMMERCE_APP

`02_chargement_v2.sql` a passé le mode COMPLET deux fois dans `COMMERCE_TEST`. Ces résultats ne remplacent pas le jeu de `COMMERCE_APP`. Le chargement de ce schéma reste en attente d’une nouvelle autorisation explicite.

Le plan sans exécution est `projet-oracle/work/oracle_part1/plan_rechargement_v2.md`. Il liste les cinq tables dont les lignes seraient supprimées par lots, l’ordre enfant-parent, les vérifications avant et après, et les validations à refaire. Les tables, index, contraintes et marqueur seraient conservés. `COMMERCE_APP` ne possède aucune séquence. Une nouvelle autorisation explicite est nécessaire avant tout effacement ou rechargement de ce schéma.

Les mots de passe ne sont enregistrés dans aucun script ou journal.
