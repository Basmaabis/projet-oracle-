# Vérification de restauration et état du générateur

Date des mesures : 19 décembre 2026. Toutes les requêtes de contrôle ont été exécutées dans `FREEPDB1`. La restauration a ciblé uniquement `COMMERCE_RESTORE_CHECK`. Aucune écriture, suppression ou modification n’a été effectuée dans `COMMERCE_APP`.

## 1. Archive vérifiée

Fichier local hors conteneur : `C:\Users\Lenovo\Documents\Codex\2026-12-18\projet-oracle\backup\commerce_app_pre_distribution_fix_20261219.dmp`.

- Présence : oui
- Taille : 20 578 304 octets
- SHA-256 mesuré : `0fdd694ae21a26cb5f989f11f3882efad793f025d7f12d61a059091d7aab3ed7`
- SHA-256 attendu : identique
- Journal d’export : `work/oracle_part1/logs/commerce_app_pre_distribution_fix_20261219.log`, réussite Data Pump en 34 secondes

## 2. Restauration de contrôle

Import Data Pump réussi le 19 décembre 2026 en 51 secondes, avec `REMAP_SCHEMA=COMMERCE_APP:COMMERCE_RESTORE_CHECK` et remappage de `TS_COMMERCE` vers `TS_COMMERCE_RESTORE_CHECK`. L’espace de test a été créé avec une taille initiale de 128 Mo et une extension plafonnée à 512 Mo. L’import a utilisé l’exclusion des objets utilisateur et des grants, mais le journal indique encore l’import de métadonnées `SYSTEM_GRANT`. Le compte restauré possède `CREATE SESSION` et `CREATE TABLE`. Ce compte reste isolé et ne doit pas être utilisé comme compte applicatif.

| Table | Journal d’export | Après impdp | Résultat |
|---|---:|---:|---|
| CLIENTS | 20 000 | 20 000 | Identique |
| CATEGORIES | 30 | 30 | Identique |
| PRODUITS | 5 000 | 5 000 | Identique |
| COMMANDES | 200 000 | 200 000 | Identique |
| LIGNES_COMMANDE | 600 000 | 600 000 | Identique |
| COMMERCE_PROJECT_MARKER | 1 | 1 | Identique |

Les 34 contraintes restaurées sont toutes `ENABLED` et `VALIDATED`.

Journal Data Pump copié dans `work/oracle_part1/logs/commerce_restore_check_20261219.log`. Résultats SQL bruts dans `work/oracle_part1/logs/verification_dump_distribution_index_20261219.log`.

### Nettoyage proposé, non exécuté

Après vérification que le tablespace ne contient aucun segment d’un autre propriétaire, le nettoyage du seul environnement jetable serait :

```sql
DROP USER COMMERCE_RESTORE_CHECK CASCADE;
DROP TABLESPACE TS_COMMERCE_RESTORE_CHECK INCLUDING CONTENTS AND DATAFILES;
```

Aucune de ces commandes n’a été lancée. Le dump et ses journaux seraient conservés.

## 3. Saisonnalité et statuts dans COMMERCE_TEST

Les mesures portent sur 200 000 commandes réparties sur 24 mois. La moyenne mensuelle est de 8 333,33 commandes et la médiane de 6 676,5.

| Pic mensuel | Commandes | Ratio à la moyenne | Ratio à la médiane |
|---|---:|---:|---:|
| Juillet 2024 | 16 747 | 2,010 | 2,508 |
| Décembre 2024 | 16 541 | 1,985 | 2,477 |
| Juillet 2025 | 16 428 | 1,971 | 2,461 |
| Décembre 2025 | 16 715 | 2,006 | 2,504 |

Les quatre pics dépassent la moyenne et la médiane. Il y en a deux dans chacune des années.

### Règle d’affectation des statuts observée dans `02_chargement_v2.sql`

Le générateur tire d’abord une annulation avec une probabilité de 5 %. Si la commande n’est pas annulée, il calcule `v_cut = DATE '2025-12-31' - date_commande` et tire un nombre aléatoire `v_rand`.

| Âge calculé | Seuils du tirage | Statut |
|---|---|---|
| 365 jours ou plus | `v_rand < 0,75` | LIVREE |
|  | `0,75 ≤ v_rand < 0,90` | EXPEDIEE |
|  | `0,90 ≤ v_rand < 0,98` | PAYEE |
|  | `v_rand ≥ 0,98` | EN_ATTENTE |
| De 60 à 364 jours | `v_rand < 0,45` | LIVREE |
|  | `0,45 ≤ v_rand < 0,75` | EXPEDIEE |
|  | `0,75 ≤ v_rand < 0,95` | PAYEE |
|  | `v_rand ≥ 0,95` | EN_ATTENTE |
| Moins de 60 jours | `v_rand < 0,45` | EN_ATTENTE |
|  | `0,45 ≤ v_rand < 0,80` | PAYEE |
|  | `v_rand ≥ 0,80` | EXPEDIEE |

Le code ne branche pas sur le mois et n’utilise plus `MOD` pour attribuer le statut. Il dépend explicitement de l’âge, donc les parts mensuelles restent corrélées aux dates. Le tableau confirme cette évolution graduelle. Il ne constitue pas un test statistique d’indépendance à âge constant.

| Mois | LIVREE, lignes | Part LIVREE de toutes les commandes du mois |
|---|---:|---:|
| 2024-01 | 4 727 | 71,24 % |
| 2024-02 | 4 754 | 71,20 % |
| 2024-03 | 4 914 | 72,01 % |
| 2024-04 | 4 669 | 70,94 % |
| 2024-05 | 4 811 | 72,37 % |
| 2024-06 | 4 758 | 71,98 % |
| 2024-07 | 11 927 | 71,22 % |
| 2024-08 | 4 670 | 70,89 % |
| 2024-09 | 4 878 | 71,38 % |
| 2024-10 | 4 740 | 71,84 % |
| 2024-11 | 4 730 | 70,88 % |
| 2024-12 | 11 840 | 71,58 % |
| 2025-01 | 2 879 | 42,82 % |
| 2025-02 | 2 832 | 42,14 % |
| 2025-03 | 2 816 | 41,53 % |
| 2025-04 | 2 846 | 42,63 % |
| 2025-05 | 2 910 | 43,53 % |
| 2025-06 | 2 863 | 42,94 % |
| 2025-07 | 7 065 | 43,01 % |
| 2025-08 | 2 805 | 42,13 % |
| 2025-09 | 2 911 | 43,70 % |
| 2025-10 | 2 933 | 43,57 % |
| 2025-11 | 83 | 1,26 % |
| 2025-12 | 0 | 0,00 % |

## 4. Index observés

Les tailles viennent de `DBA_SEGMENTS` au moment de la mesure. Les index de contraintes sont marqués PK ou UQ. Les index des clés étrangères sont identifiés par la colonne de tête qui correspond à la clé enfant.

| Schéma | Index | Colonnes, dans l’ordre | Taille Mo | Rôle observé |
|---|---|---|---:|---|
| COMMERCE_APP | PK_CATEGORIES | ID_CATEGORIE | 0,063 | PK |
| COMMERCE_APP | UQ_CATEGORIES_NOM | NOM | 0,063 | UQ |
| COMMERCE_APP | PK_CLIENTS | ID_CLIENT | 0,438 | PK |
| COMMERCE_APP | UQ_CLIENTS_EMAIL | EMAIL | 2 | UQ |
| COMMERCE_APP | PK_COMMANDES | ID_COMMANDE | 4 | PK |
| COMMERCE_APP | IX_COMMANDES_CLIENT_DATE | ID_CLIENT, DATE_COMMANDE | 8 | Tête FK client et candidat R1 |
| COMMERCE_APP | PK_LIGNES_COMMANDE | ID_COMMANDE, ID_PRODUIT | 16 | PK et tête FK commande |
| COMMERCE_APP | IX_LIGNES_PRODUIT | ID_PRODUIT | 14 | FK produit |
| COMMERCE_APP | IX_EXP_LIGNES_COUV2 | ID_COMMANDE, QUANTITE, PRIX_UNITAIRE | 16 | Index expérimental, redondant pour la FK commande |
| COMMERCE_APP | PK_PRODUITS | ID_PRODUIT | 0,125 | PK |
| COMMERCE_APP | IX_PRODUITS_CATEGORIE | ID_CATEGORIE | 0,188 | FK catégorie |
| COMMERCE_APP | PK_COMMERCE_PROJECT_MARKER | ID | 0,063 | PK |
| COMMERCE_TEST | PK_CATEGORIES | ID_CATEGORIE | 0,063 | PK |
| COMMERCE_TEST | UQ_CATEGORIES_NOM | NOM | 0,063 | UQ |
| COMMERCE_TEST | PK_CLIENTS | ID_CLIENT | 0,438 | PK |
| COMMERCE_TEST | UQ_CLIENTS_EMAIL | EMAIL | 2 | UQ |
| COMMERCE_TEST | PK_COMMANDES | ID_COMMANDE | 4 | PK |
| COMMERCE_TEST | IX_COMMANDES_CLIENT_DATE | ID_CLIENT, DATE_COMMANDE | 7 | Tête FK client et candidat R1 |
| COMMERCE_TEST | PK_LIGNES_COMMANDE | ID_COMMANDE, ID_PRODUIT | 29 | PK et tête FK commande |
| COMMERCE_TEST | IX_LIGNES_PRODUIT | ID_PRODUIT | 21 | FK produit |
| COMMERCE_TEST | PK_PRODUITS | ID_PRODUIT | 0,188 | PK |
| COMMERCE_TEST | IX_PRODUITS_CATEGORIE | ID_CATEGORIE | 0,25 | FK catégorie |
| COMMERCE_TEST | PK_COMMERCE_PROJECT_MARKER | ID | 0,063 | PK |

`PK_LIGNES_COMMANDE` commence par `ID_COMMANDE`, ce qui couvre la FK correspondante. Sa deuxième colonne `ID_PRODUIT` ne couvre pas seule la FK produit, qui a son index dédié. `IX_EXP_LIGNES_COUV2` répète la colonne de tête de la PK et n’est pas nécessaire au support de la FK.

`IX_COMMANDES_CLIENT_DATE` contient actuellement deux colonnes, `ID_CLIENT` et `DATE_COMMANDE`. Il n’inclut pas `ID_COMMANDE`. Il soutient la FK client et peut aider R1, mais les benchmarks historiques de R1 n’établissent pas un gain valide sur la requête conforme. Il est donc prématuré de le qualifier de gain démontré. L’index expérimental `IX_EXP_LIGNES_COUV2` est également sans gain actuel établi.

Les contraintes de COMMERCE_APP et COMMERCE_TEST sont toutes 34 sur 34 en état `ENABLED VALIDATED`. Aucun objet `SEQUENCE` n’a été trouvé dans ces deux schémas. La vérification des vues, rôles et comptes indique qu’il n’y a actuellement aucune vue dans COMMERCE_APP, aucun rôle `ROLE_OPERATEUR` ou `ROLE_REPORTING`, et aucun compte de test associé. Le chargement par DML préserverait les habilitations existantes, mais la partie 2.2 doit être installée et validée séparément. Le fichier local `03_acces.sql` contient encore des identifiants en clair et des `DROP USER` de nettoyage. Il ne doit pas être exécuté en l’état.

## 5. Propositions non exécutées

### Index commandes

Ne pas supprimer `IX_COMMANDES_CLIENT_DATE` sur la base des benchmarks historiques. Si un essai contrôlé confirme qu’un index simple suffit, comparer d’abord l’index actuel avec un index simple dans un schéma de test isolé :

```sql
CREATE INDEX IX_COMMANDES_CLIENT_SIMPLE
    ON COMMERCE_TEST.COMMANDES (ID_CLIENT);
```

Cette création nécessiterait une session propriétaire COMMERCE_TEST ou une autorisation adéquate. Après mesures et nouvelle autorisation explicite seulement, le remplacement de production pourrait suivre cette séquence : créer l’index simple dans COMMERCE_APP, valider FK et requêtes, puis éventuellement supprimer `IX_COMMANDES_CLIENT_DATE`. L’index simple suffit à la FK mais ne fournit pas l’ordre date de R1. Aucun de ces DDL n’a été exécuté.

### Prix historique

Le générateur copie aujourd’hui le prix courant du produit dans chaque ligne. Une option déterministe serait une variation annuelle sinusoïdale bornée à ±3 % selon la date de commande :

```sql
ROUND(
  v_products(v_prod_id).prix_courant *
  (1 + 0.03 * SIN(2 * ACOS(-1) *
      (v_orders(v_batch_first).date_commande - DATE '2024-01-01') / 365)),
  2
)
```

Effort estimé, non mesuré : environ 30 à 60 minutes pour modifier et relire le générateur, puis relancer les tests de reproductibilité et de prix dans COMMERCE_TEST. Cette option n’a pas été appliquée.

## 6. Plan de rechargement COMMERCE_APP, non exécuté

Le chargeur refuse les tables métier non vides. Le remplacement des lignes doit donc être explicite et se faire enfant avant parent, par lots avec commit. Les contraintes restent activées, aucun `TRUNCATE`, `DROP` ni désactivation FK n’est requis. Les tables, index, marqueur et vues éventuelles ne sont pas recréés par ces blocs.

Connexion future, avec saisie du mot de passe à l’invite :

```powershell
sqlplus -L COMMERCE_APP@//localhost:1521/FREEPDB1 @rechargement_v2.sql
```

Bloc à exécuter séparément dans l’ordre indiqué, après nouvelle autorisation :

```sql
DECLARE
  n PLS_INTEGER;
BEGIN
  LOOP
    DELETE FROM lignes_commande
     WHERE ROWID IN (SELECT ROWID FROM lignes_commande WHERE ROWNUM <= 50000);
    n := SQL%ROWCOUNT;
    COMMIT;
    EXIT WHEN n = 0;
  END LOOP;
END;
/

DECLARE
  n PLS_INTEGER;
BEGIN
  LOOP
    DELETE FROM commandes
     WHERE ROWID IN (SELECT ROWID FROM commandes WHERE ROWNUM <= 50000);
    n := SQL%ROWCOUNT;
    COMMIT;
    EXIT WHEN n = 0;
  END LOOP;
END;
/

DECLARE
  n PLS_INTEGER;
BEGIN
  LOOP
    DELETE FROM produits
     WHERE ROWID IN (SELECT ROWID FROM produits WHERE ROWNUM <= 50000);
    n := SQL%ROWCOUNT;
    COMMIT;
    EXIT WHEN n = 0;
  END LOOP;
END;
/

DECLARE
  n PLS_INTEGER;
BEGIN
  LOOP
    DELETE FROM clients
     WHERE ROWID IN (SELECT ROWID FROM clients WHERE ROWNUM <= 50000);
    n := SQL%ROWCOUNT;
    COMMIT;
    EXIT WHEN n = 0;
  END LOOP;
END;
/

DECLARE
  n PLS_INTEGER;
BEGIN
  LOOP
    DELETE FROM categories
     WHERE ROWID IN (SELECT ROWID FROM categories WHERE ROWNUM <= 50000);
    n := SQL%ROWCOUNT;
    COMMIT;
    EXIT WHEN n = 0;
  END LOOP;
END;
/
```

Vérifier ensuite que ces cinq tables sont vides, puis seulement lancer le chargeur :

```sql
DEFINE RUN_MODE=COMPLET
@/scripts/02_chargement_v2.sql
```

Le générateur attribue les identifiants explicitement. Aucun redémarrage de séquence n’est requis, et aucune séquence n’est actuellement présente dans COMMERCE_APP. Les suppressions préservent `COMMERCE_PROJECT_MARKER`. La suppression de lignes n’enlève pas les privilèges ni les vues. Comme la partie 2.2 est absente actuellement, il faudra d’abord corriger puis exécuter son script dédié, avec mots de passe saisis à l’invite et sans commandes de suppression de comptes.

Contrôle des contraintes après chargement :

```sql
SELECT constraint_name, status, validated
  FROM user_constraints
 WHERE status <> 'ENABLED'
    OR validated <> 'VALIDATED';
```

Le résultat attendu est zéro ligne. Compléter par les comptages, clés étrangères orphelines, doublons, tests négatifs, distributions, prix historiques, hash ordonné et statistiques :

```sql
BEGIN
  DBMS_STATS.GATHER_SCHEMA_STATS(ownname => USER, cascade => TRUE);
END;
/
```

### Preuves à régénérer après une autorisation de rechargement

- logs du rechargement et durée réelle
- volumes, dates et intégrité référentielle
- seuils de distribution complets, annulations et saisonnalité
- reproductibilité et hash ordonné des commandes
- prix historiques et tests négatifs
- contraintes `ENABLED VALIDATED` et statistiques du schéma
- nouvel export Data Pump sous un nom inédit, puis restauration de contrôle isolée
- métriques de stockage table/index
- benchmarks conformes R1, R2 et R3 avec plans et répétitions réels
- tests d’accès et vues de reporting après correction de la partie 2.2
- README, matrice de conformité et rapport final

L’état de COMMERCE_APP n’a pas changé pendant cette vérification. Le rechargement et le nettoyage de COMMERCE_RESTORE_CHECK restent en attente d’une autorisation explicite.

## Empreintes des preuves locales

- `commerce_restore_check_20261219.log` SHA-256 `7d73b352eafccf310e30ccbf3ce32ce1e09858b8b2a1c5fbbcadf6468c227207`
- `verification_dump_distribution_index_20261219.log` SHA-256 `64a2fcf4f47eb630ed948b1da54f3ae8612eaeaf8d0eaa96bfff7b2bec9e82`
