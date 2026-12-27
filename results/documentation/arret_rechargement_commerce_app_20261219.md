# Arrêt du rechargement COMMERCE_APP

## État exact

Les contrôles préalables ont passé. Le dump local et sa copie dans le conteneur ont le SHA-256 attendu `0fdd694ae21a26cb5f989f11f3882efad793f025d7f12d61a059091d7aab3ed7`. COMMERCE_RESTORE_CHECK existait avec les comptages 20 000 clients, 30 catégories, 5 000 produits, 200 000 commandes, 600 000 lignes et un marqueur. TS_COMMERCE avait 869,75 Mo libres. Le fichier UNDO faisait 1 920 Mo, était extensible automatiquement, et 52 Mo étaient libres au premier relevé. Le stockage physique affichait 913 Go disponibles. Les 34 contraintes initiales étaient ENABLED VALIDATED.

Le DDL de `IX_EXP_LIGNES_COUV2` a été sauvegardé avant son retrait dans `results/IX_EXP_LIGNES_COUV2_before_drop.sql`. L’index simple `IX_COMMANDES_CLIENT(ID_CLIENT)` a été créé, puis `IX_COMMANDES_CLIENT_DATE` et `IX_EXP_LIGNES_COUV2` ont été retirés avec succès.

Les lignes des cinq tables ciblées ont ensuite été supprimées par lots, enfant avant parent, avec COMMIT. Le chargement COMPLET dans COMMERCE_APP s’est achevé. Résultats observés : 20 000 clients, 30 catégories, 5 000 produits, 200 000 commandes et 899 211 lignes. Le bloc de chargement a duré 54,11 s. La collecte DBMS_STATS s’est achevée en 3,52 s. Tous les seuils figés ont passé. Les vérifications exécutées ont trouvé zéro e-mail dupliqué, zéro ligne dupliquée et zéro ligne invalide. Les 32 contraintes des cinq tables métier listées par 04_verification_donnees.sql étaient ENABLED VALIDATED. Le contrôle de prix a mesuré 899 211 prix historiques différents du prix courant et zéro prix invalide, avec des exemples enregistrés.

## Échec et arrêt

Le pilote des tests négatifs s’est arrêté avant d’exécuter le premier cas avec `ORA-01403: no data found`, rapporté à la ligne 40 du bloc PL/SQL. La cause est la recherche de colonne de contrôle par `USER_CONS_COLUMNS.POSITION=1`. Dans cette vue, la position n’est pas renseignée pour les contraintes CHECK. Aucune opération négative n’a donc été exécutée.

Conformément à la consigne d’arrêt, aucune correction, requête de hash, mesure USER_SEGMENTS ou vérification complémentaire n’a été lancée après cette erreur. Le chargement et les changements d’index déjà validés restent en place. Aucun DROP TABLE n’a été exécuté.

## Points non mesurés ou bloqués

- Les 34 tests négatifs individuels n’ont pas été exécutés.
- Les hashes ordonnés de COMMANDES et LIGNES_COMMANDE ne sont pas comparés à COMMERCE_TEST.
- USER_SEGMENTS n’a pas été relevé après le chargement.
- Le DDL `01_schema.sql` ne définit pas de colonne `montant_total` dans COMMANDES. La validation des colonnes réelles et l’agrégat par commande n’ont pas été exécutés après l’arrêt. Le schéma de projet prévoit donc un montant calculé à la demande par `SUM(quantite * prix_unitaire)`, mais la cohérence de l’agrégat n’est pas prouvée dans ce run.
- Le contrôle final des 34 contraintes incluant celles de COMMERCE_PROJECT_MARKER n’a pas été atteint. Les 32 contraintes des tables rechargées sont documentées ENABLED VALIDATED dans le journal.

Aucune écriture n’a visé COMMERCE_TEST ou COMMERCE_RESTORE_CHECK. Aucun utilisateur, rôle, vue ou tablespace n’a été supprimé. Aucun push Git n’a été effectué. Les mots de passe ne figurent dans aucun fichier ni journal.
