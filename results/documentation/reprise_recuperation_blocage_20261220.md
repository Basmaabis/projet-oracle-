Reprise du 20 décembre 2026 interrompue avant toute requête Oracle.

Le moteur Docker est inaccessible par son canal local. Message exact enregistré dans results/logs/incident_reprise_diagnostic_20261220.log :

failed to connect to the docker API at npipe:////./pipe/dockerDesktopLinuxEngine; check if the path is correct and if the daemon is running: open //./pipe/dockerDesktopLinuxEngine: The system cannot find the file specified.

Aucune recompilation, aucun nouvel essai de restauration, aucune modification de données ou de privilèges n'a été effectué. Aucun service n'a été redémarré. Les trois essais alternés par variante et le nouveau lot représentatif ne sont pas exécutés. Leurs durées, médianes et RPO sont non mesurés.

La lecture des fichiers antérieurs établit les faits suivants.

- L'import initial a créé les deux vues, mais aucun relevé DBA_OBJECTS intermédiaire ne prouve leur validité à cette étape.
- Le dernier relevé du 19 décembre montre les deux vues INVALID après les deux restaurations. Il ne permet pas de dater précisément leur invalidation entre import initial, REPLACE et TRUNCATE. L'affirmation précédente attribuant avec certitude l'invalidation à REPLACE est donc corrigée dans la matrice.
- Le fichier incident_initial_import.par contient EXCLUDE=GRANT. Les droits objet de la source n'ont donc pas été importés dans COMMERCE_INCIDENT. Le dernier contrôle a trouvé zéro droit sur cette copie accordé aux rôles applicatifs. Il n'est pas établi que REPLACE ait fait perdre ces droits, puisqu'ils avaient été exclus dès le premier import.
- Le compte APP_REPORTING ne disposait donc d'aucun droit explicite sur les vues de COMMERCE_INCIDENT dans le dernier relevé. Une recompilation seule ne lui attribuerait pas ces droits. Aucun privilège nouveau n'est autorisé pour cette reprise.

La matrice conserve FAIL pour les vues invalides, sur la preuve du dernier relevé disponible. Aucun PASS ni FAIL n'est inventé pour les nouveaux tests non exécutés. Le nouveau diagnostic est bloqué par la connexion Docker.

Pour reprendre le diagnostic, le moteur Docker et le conteneur oracle-free doivent être accessibles. Leur état actuel n'a pas pu être interrogé.
