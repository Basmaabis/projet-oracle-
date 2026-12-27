# Reproductibilité après correction du master

Les dépendances métier sont corrigées vers le générateur v2. Les phases SYSDBA, propriétaire et comptes applicatifs sont distinctes. Les chemins @@ du master sont présents et les modes sont validés avant DDL. Le schéma initial utilise l'index client simple et le composite retenu est créé après chargement.

Voir [parcours détaillé](../../work/oracle_part1/RECONSTRUCTION.md) et [22 tests statiques](reconstruction/tests_statiques.json). Les empreintes du générateur et des seuils sont inchangées.

Le test réel reste BLOCKED. Une seule instance Oracle existe, contenant les données à préserver. Aucun SQL n'a été exécuté pendant cette correction. Aucune instance n'a été créée ou vidée.

Les refus sur schéma non vide protègent les données, mais ne satisfont pas une exigence de relance complète sans erreur. Les phases de sécurité, récupération et benchmark ne sont pas réunies dans un lancement global sans intervention. Les scripts historiques sont conservés et ne sont pas automatiquement migrés. La syntaxe et le comportement Oracle des nouveaux fichiers restent non vérifiés en exécution.
