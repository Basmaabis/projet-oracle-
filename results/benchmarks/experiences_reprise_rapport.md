Avis de revision: les verdicts temporels de regression E4 ci-dessous sont historiques et NON RETENUS car non reproduits. Voir ab_cout_rapport.md pour les nouveaux controles alternes.

Reprise E1 a E4 terminee. Le controle prealable autonome a confirme COMMERCE_APP dans FREEPDB1, les trois index simples attendus et aucun composite experimental. Le baseline PASS n'a pas ete remesure. Aucun GRANT, aucune collecte de statistiques de tables, aucun flush, aucune modification de donnees ni de schema protege n'a ete execute. Les six droits SELECT deja presents sont conserves.

Un fichier SQL par experience E1.sql, E2.sql, E3.sql, E4.sql contient les phases executees, avec WHENEVER SQLERROR EXIT FAILURE ROLLBACK en tete, instructions separees et / seul apres les blocs PL/SQL. Le pilote transmet la connexion applicative uniquement par stdin a partir de la variable utilisateur Windows COMMERCE_PASSWORD. Aucun secret ne figure dans ces fichiers. Les fichiers experimentaux sont a executer sous COMMERCE_APP, dans leur ordre, sur un etat initial sans index candidat.

Protocole identique au baseline: une chauffe et dix executions mesurees par cas, 120 mesures et 132 plans ALLSTATS LAST. Les commentaires des textes sont distincts par experience pour obtenir de nouveaux curseurs sans flush du shared pool. Les temps incluent fetch et affichage SQL*Plus. Les buffer gets sont les deltas V$SQL du texte cible. Les plans contiennent E-Rows, A-Rows, Starts et Buffers.

Criteres enregistres avant execution: gain si buffer gets medians <= -20% ET (temps median <= -20% ou intervalles min-max disjoints). Regression si temps median ou buffer gets median augmente d'au moins 10%; sinon non concluant. Le verdict est calcule contre le baseline existant. Les series ne sont pas alternees avec une nouvelle baseline, conformement a la demande de ne pas la refaire; les ecarts temporels restent dependants des conditions de mesure.

| Experience | Cas | Mediane ms | Min ms | Max ms | Buffer gets medians | A-Rows sortie | Plan hash | Verdict | Delta temps % | Delta gets % |
|---|---|---:|---:|---:|---:|---:|---|---|---:|---:|
| E1 | R1_gros | 8.611 | 6.761 | 11.146 | 1826 | 20 | 4094785501 | non concluant | -19.41 | -3.59 |
| E1 | R1_typique | 2.402 | 1.907 | 3.956 | 8 | 1 | 4094785501 | non concluant | 5.65 | -27.27 |
| E1 | R2_mois | 259.830 | 229.845 | 284.629 | 3759 | 30 | 4233859448 | non concluant | 8.11 | 0.00 |
| E1 | R2_12mois | 537.145 | 486.742 | 583.076 | 3759 | 360 | 4233859448 | non concluant | -8.59 | 0.00 |
| E1 | R3_3mois | 152.238 | 131.480 | 192.377 | 3729 | 10 | 1712642059 | non concluant | -20.36 | 0.00 |
| E2 | R1_gros | 5.633 | 4.364 | 6.269 | 620 | 20 | 1284929144 | gain | -47.28 | -67.27 |
| E2 | R1_typique | 2.087 | 1.735 | 3.159 | 11 | 1 | 1284929144 | non concluant | -8.18 | 0.00 |
| E3 | R1_gros | 3.255 | 2.416 | 3.880 | 88 | 20 | 3973420021 | gain | -69.54 | -95.35 |
| E3 | R1_typique | 2.020 | 1.757 | 3.706 | 9 | 1 | 3973420021 | non concluant | -11.13 | -18.18 |
| E4 | R2_mois | 268.379 | 214.163 | 350.179 | 2831 | 30 | 2526993989 | regression | 11.67 | -24.69 |
| E4 | R2_12mois | 583.270 | 508.697 | 784.419 | 3202 | 360 | 2526993989 | non concluant | -0.75 | -14.82 |
| E4 | R3_3mois | 179.065 | 145.609 | 256.617 | 2864 | 10 | 1430901521 | non concluant | -6.33 | -23.20 |

Le baseline R1 gros client parcourt 894 entrees d'index, retient 452 commandes dans la fenetre de douze mois et traite 2054 lignes avant SORT GROUP BY STOPKEY. Il ne faut donc pas confondre les 894 commandes globales avec les 452 commandes de la fenetre.

E1 utilise l'index (id_client,date_commande,id_commande), mais conserve l'agregation avant limitation: 452 commandes, 2054 lignes, puis 20 sorties. Les estimations de commandes restent 5 pour 452 reelles. Les plans R2 et R3 restent identiques au baseline: les differences de temps ne sont pas attribuables a la modification.

E2 sans composite utilise SORT ORDER BY STOPKEY pour limiter d'abord les commandes. VIEW PUSHED PREDICATE et SORT GROUP BY demarrent ensuite 20 fois. Seulement 88 lignes de commande sont lues pour les montants. La vue limitee estime 5 commandes contre 20 reelles. Cette reecriture respecte les criteres de gain pour le gros client.

E3 combine les deux elements seulement apres leurs essais separes. INDEX RANGE SCAN DESCENDING retient 20 commandes sans le tri de commandes observe dans E2. Les montants portent sur les memes 88 lignes et les buffer gets medians valent 88. Le gros client respecte les criteres; le typique reste non concluant.

E4 utilise (date_commande,statut,id_commande). Pour R2, les parcours des commandes passent par cet index couvrant tandis que les lignes conservent un parcours complet et des jointures par hachage. Le cas mensuel franchit le seuil de regression temporelle (+11.67%) malgre moins de buffer gets. Les intervalles se chevauchent: aucune cause externe ni conclusion causale supplementaire n'est deduite. Les cas annuel et R3 restent non concluants selon les criteres.

Equivalence: 96 compteurs a zero. Pour chaque cas, MINUS dans les deux sens, MINUS ALL dans les deux sens, comparaison ordonnee par ROW_NUMBER dans les deux sens et controle des doublons de chaque resultat. Pour les essais d'index, la reference logique utilise NO_INDEX sur le seul candidat pendant les controles, sans remesurer le baseline. Les SQL mesures ne portent pas ce hint. Parametres identiques dans chaque comparaison. Volumes de sortie observes R1=20 et 1, R2=30 et 360, R3=10.

Nettoyage: E1 et E3 ont chacun cree un composite de 7 Mo; E4 un composite de 8 Mo. DDL DBMS_METADATA et taille USER_SEGMENTS ont ete enregistres avant chaque DROP du seul index candidat. E2 n'avait aucun composite. Les captures apres chaque experience prouvent le retour aux index de depart. L'inventaire final liste 11 index, sans candidat experimental. Les six droits temporaires ne sont pas revoques.

Les anciennes executions et leurs resultats sont conserves. Le tableau ci-dessus appartient exclusivement a cette reprise.
