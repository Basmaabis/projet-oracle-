# Limites et portée des résultats

## Reconstruction et relance

La reconstruction intégrale depuis un clone propre dans une instance Oracle vide n'a pas été exécutée. Les dernières corrections de relance n'ont fait l'objet que d'une revue statique. Elles ne constituent pas une validation Oracle ni la preuve d'une reconstruction réussie.

Le maître global reste un point d'entrée par phase, avec sessions SYSDBA et applicatives distinctes. La préparation de l'instance isolée, des montages et du fichier privé de secrets, les changements de session, l'import Data Pump complet, la récupération et les mesures spécialisées restent supervisés. La sécurité fournie et sa démonstration restent en dehors du routage automatique du maître.

Une relance contrôle les objets existants et doit conserver ceux conformes ; elle doit refuser les états partiels ou les définitions différentes, sans suppression automatique. Après FINALISATION, le propriétaire est verrouillé : la phase MAINTENANCE en SYSDBA est nécessaire avant toute nouvelle connexion COMMERCE_APP, puis une nouvelle FINALISATION doit refermer la maintenance. Un compte expiré ou un compte de test verrouillé nécessite une intervention explicite ; les mots de passe ne sont pas réinitialisés automatiquement.

La phase TEST_ACCES est une exception au simple saut : elle rejoue des tests avec ROLLBACK, après contrôle des prérequis et de la session. Les erreurs de privilège attendues doivent être distinguées des erreurs de syntaxe ou d'objet inconnu ; la fin du script ne vaut pas à elle seule validation automatique de tous les tests.

## Mesures d'optimisation

Les temps observés dépendent du protocole de chaque campagne. Dans les séries SQL*Plus avec résultats affichés, ils comprennent les frais du client, du transfert et de l'affichage ; ils ne doivent pas être présentés comme du temps CPU Oracle isolé. Les séries à sortie réduite ont un périmètre différent et ne sont pas interchangeables sans préciser ces conditions.

Toutes les séries n'ont pas été alternées ou randomisées. Les expériences initiales et les essais ultérieurs A/B doivent rester identifiés séparément. La chauffe, l'activité concurrente et l'ordre des variantes peuvent influencer les durées ; un plan identique ne permet pas d'attribuer une variation de temps à l'index.

Le gain de R1 pour le gros client ne se généralise pas à tous les profils. Les gains temporels de R2 et R3 avec E4 ne sont pas concluants : les intervalles se chevauchent dans la série A/B. Les premiers verdicts de régression d'E4 n'ont pas été reproduits et ne sont pas retenus. Les lectures logiques peuvent évoluer sans gain temporel démontré. Les mesures brutes et l'essai sans gain sont conservés.

Sources : [baseline](../results/benchmarks/baseline_rapport.md), [expériences reprises](../results/benchmarks/experiences_reprise_rapport.md), [A/B et coût](../results/benchmarks/ab_cout_rapport.md).

## Récupération : RPO et RTO

Les six essais utilisent le même dump T0 du 19 décembre 2026 à 18:33:23.205983 UTC. Le premier T1 est le 20 décembre à 14:09:33.330417 UTC : la sauvegarde a environ 19 h 36 d'âge. La fenêtre T1 moins T0 augmente au fil des essais ; elle décrit la perte potentielle observée avec cette sauvegarde, pas un objectif RPO garanti en production.

Les pertes identifiées sont de 300 commandes et 900 lignes ajoutées après T0 pour chaque essai. Le contrôle interne LOST des journaux de validation ne doit pas être confondu avec ce RPO en volume ; son interprétation dépend de sa requête.

Le RTO complet comprend les phases de préparation des clés étrangères, import, activation ou validation, recompilation, rétablissement des droits et contrôles, ainsi que les frais d'orchestration et de connexion documentés. Pour REPLACE, la recompilation des vues et le rétablissement des droits sont inclus : comparer seulement la durée d'impdp au total TRUNCATE serait incorrect. Ces résultats locaux ne constituent pas un engagement de disponibilité.

Sources : [rapport des six essais](../results/documentation/rapport_recuperation_six_essais.md), [horodatages et pertes](../results/documentation/essais_recuperation_horodatages.csv).

## Audit

Le nombre d'événements a été observé, ainsi que l'allocation globale des segments AUDSYS dans certains essais. La taille physique exacte imputable aux seules traces de l'essai n'a pas été isolée ; une allocation de segment n'est pas la taille utile de chaque événement. Les index, la granularité d'allocation et les activités concurrentes peuvent contribuer à l'écart.

Le CPU et la latence imputables à l'audit seul n'ont pas été mesurés. La durée de la boucle d'insertion avec audit ne suffit pas à les déterminer sans mesure comparable sans politique. Les essais INSERT SELECT et INSERT unitaires ne constituent pas un A/B complet de surcharge : le nombre d'instructions diffère.

Une allocation AUDSYS inchangée entre deux relevés ne signifie pas un coût nul : de l'espace déjà alloué peut accueillir de nouvelles traces. Inversement, une extension ne donne pas un coût constant par trace. Le ROLLBACK métier ne retire pas les traces d'audit. L'indisponibilité de FLUSH_UNIFIED_AUDIT_TRAIL sur l'instance est documentée ; les lectures directes ne prouvent pas une mesure exhaustive de toute activité concurrente.

Sources : [essai d'insertions individuelles](../results/audit/insert_individuel/rapport.md), [compléments d'audit](../results/audit/audit_42_complement_rapport.md).

## Relance par phase : comportement prévu, non exécuté

| Phase | État conforme | État absent ou partiel |
|---|---|---|
| ADMIN | Propriétaire, tablespace et quota dédiés contrôlés puis conservés | Création si propriétaire et tablespace tous deux absents ; erreur s'ils sont partiels |
| DONNEES | Volumes, contraintes, intégrité et distributions contrôlés ; pas de rechargement | Chargement si schéma absent/vide ; erreur s'il est peuplé mais incomplet |
| ACCES_ADMIN | Deux rôles et deux comptes avec droits directs attendus conservés | Création si tous absents ; erreur si partiels ou droits différents |
| ACCES_APP | Vues valides de définition attendue et droits exacts conservés, même sans CREATE VIEW | Création initiale avec droit temporaire requis ; erreur si partiel ou différent |
| PROCEDURE | Source sécurisée et droit EXECUTE attendus contrôlés puis conservés | Création si absente ; erreur si code ou droits différents |
| TEST_ACCES | Tests rejoués après précontrôle et vérification de chaque connexion ; ROLLBACK après DML | Arrêt si comptes fermés, prérequis absents ou privilèges système inattendus ; les refus attendus restent à qualifier |
| INDEX | Table, colonnes, ordre, type et validité contrôlés puis conservation | Création si absent ; erreur si définition différente |
| MAINTENANCE | Compte déjà ouvert : aucune action | Déverrouillage si verrouillé uniquement ; erreur s'il est absent ou expiré |
| FINALISATION | Révocations déjà faites et compte verrouillé : aucune répétition inutile | Révocation des deux droits encore présents et verrouillage ; erreur si objets requis invalides |

Ces gardes ne constituent pas une transaction globale : le DDL Oracle effectue des validations implicites. Une panne entre deux créations peut laisser un état partiel ; la relance doit alors s'arrêter et demander une intervention, sans nettoyage automatique ni suppression de données. La vérification des définitions est volontairement stricte : une variante équivalente mais écrite différemment peut être refusée et doit être revue.
