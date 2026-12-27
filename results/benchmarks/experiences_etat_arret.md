Arret des experiences E1-E4 avant toute creation d'index ou mesure.

Connexion confirmee COMMERCE_APP dans FREEPDB1, mot de passe lu dans la variable utilisateur Windows et transmis uniquement par entree standard. Les six GRANT SELECT cibles autorises ont ete retablis et sont conserves selon instruction de l'utilisateur. Preuves: connexion.log, droits_avant.log et droits_pendant.log.

Le controle initial des index a echoue avec ORA-03405: End of query reached; no additional text should follow. Le pilote a transmis deux SELECT sur une meme ligne SQL*Plus. Il s'agit d'une erreur de preparation du script. L'etat des index n'a donc pas ete confirme dans cette reprise. Aucun index experimental n'a ete cree ni supprime. Aucun tableau de mesures E1-E4 n'est disponible et aucune equivalence n'a ete executee. Le baseline PASS n'a pas ete remesure. Aucune statistique de table n'a ete recollectee. Aucun autre schema n'a ete modifie.

Le plan baseline R1 montre un calcul avant limitation. Pour le gros client, NESTED LOOPS OUTER traite 2054 lignes associees a 452 commandes avant SORT GROUP BY STOPKEY produisant 20 lignes. La reecriture E2 n'a pas encore ete testee.

Les fichiers du pilote et des preuves sont conserves. Aucune correction ni relance n'a suivi l'erreur, conformement a la consigne d'arret. Les six privileges restent en place. Les etapes E1, E2, E3 et E4 sont non mesurees.
