# Audit de 10 000 INSERT individuels

Le 21 décembre 2026, essai exécuté sous COMMERCE_INCIDENT dans FREEPDB1. La politique COM_INC_INSERT préexistante audite INSERT sur COMMERCE_INCIDENT.LIGNES_COMMANDE pour COMMERCE_INCIDENT, succès et échecs, sans condition par ligne. Aucun droit ni politique n'a été ajouté.

| Mesure | Avant | Après | Écart |
|---|---:|---:|---:|
| Traces de la politique pour COMMERCE_INCIDENT | 2 | 10 002 | 10 000 |
| AUDSYS alloué, octets | 43 712 512 | 53 084 160 | 9 371 648 |
| Lignes métier | 795 513 | 795 513 après ROLLBACK | 0 |

10 000 instructions INSERT unitaires sont exécutées en boucle PL/SQL. Début 2026-12-21T18:25:57.708514+00:00, fin 18:26:01.688784+00:00, durée 3,980270 s mesurée par SYSTIMESTAMP. La transaction atteint 805 513 lignes avant ROLLBACK. Les 10 000 traces dans la fenêtre temporelle ont RETURN_CODE=0.

Le commentaire de marquage n'est pas conservé dans SQL_TEXT, qui contient l'INSERT avec binds générées par PL/SQL. Le contrôle par marqueur retourne donc zéro. L'attribution s'appuie sur la fenêtre, l'utilisateur, la politique, l'action, le texte observé et l'augmentation exacte de 10 000 traces. Une activité concurrente du même utilisateur sur le même objet reste une limite d'attribution.

L'essai historique INSERT SELECT de 10 000 lignes produisait une trace. Il n'est pas rejoué ici et sa durée comparable n'est pas disponible. La différence porte sur le nombre d'instructions, pas sur un coût par ligne universel.

Les octets AUDSYS sont une allocation globale de segments, pas la taille exacte des 10 000 événements. Le résultat peut inclure les index, granularités d'allocation et activités d'audit concurrentes. Aucun A/B sans politique, aucune médiane, aucun coût CPU isolé ne sont mesurés. Le ROLLBACK conserve les traces et des allocations physiques peuvent subsister.

FLUSH_UNIFIED_AUDIT_TRAIL est retirée sur Oracle 26ai. Aucun appel n'a été tenté et aucune purge n'a été réalisée. Les traces sont lues directement. L'ancien PLS-00302 est une incompatibilité d'API, pas la preuve d'un échec de l'audit. Source [Oracle, fonctions retirées](https://docs.oracle.com/en/database/oracle/oracle-database/26/upgrd/oracle-database-changes-deprecations-desupports.html).

Preuves [avant](avant.log), [exécution](execution.log), [après](apres.log), [attribution](attribution.log) et scripts SQL conservés dans ce dossier.
