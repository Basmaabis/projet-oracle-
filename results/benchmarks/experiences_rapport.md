Avis de revision: les verdicts temporels de regression E4 ci-dessous sont historiques et NON RETENUS car non reproduits. Voir ab_cout_rapport.md pour les nouveaux controles alternes.

E1 a E4 sont terminees, avec 1 chauffe et 10 mesures par cas. Le baseline PASS existant est utilise sans nouvelle mesure ni collecte de statistiques de tables. Connexion COMMERCE_APP dans FREEPDB1 avec le mot de passe lu dans la variable utilisateur Windows et transmis par entree standard uniquement. Les textes SQL portent des commentaires distincts par experience afin de creer de nouveaux curseurs, sans flush du shared pool.

Corrections d'execution: ORA-03405 etait provoquee par deux SELECT sur une ligne SQL*Plus. La separation a ete corrigee au precontrole et a la collecte du DDL. Les mesures E1 deja acquises ont ete reprises depuis leurs journaux, sans reexecution. Un incident local de dossier existant pendant cette reprise a aussi ete corrige. Les executions E2 a E4 ont ensuite termine. Ces incidents ne sont pas des erreurs de requete metier et leurs mesures ne sont pas inventees.

Les criteres sont enregistres dans criteres.json avant execution: gain si buffer gets medians baissent d'au moins 20% ET temps median baisse d'au moins 20% ou intervalles min/max disjoints. Regression interpretee comme hausse d'au moins 10% du temps median ou des buffer gets medians. Sinon non concluant. Les deltas sont compares au baseline conserve. Un plan hash identique empeche d'attribuer l'ecart de temps a la modification.

| Experience | Cas | Mediane ms | Min ms | Max ms | Buffer gets medians | A-Rows sortie | Plan hash | Verdict | Delta temps % | Delta gets % |
|---|---|---:|---:|---:|---:|---:|---|---|---:|---:|
| E1 | R1_gros | 8.822 | 7.259 | 16.985 | 1826 | 20 | 4094785501 | non concluant | -17.44 | -3.59 |
| E1 | R1_typique | 2.210 | 1.724 | 3.125 | 8 | 1 | 4094785501 | non concluant | -2.77 | -27.27 |
| E1 | R2_mois | 239.260 | 204.721 | 341.633 | 3759 | 30 | 4233859448 | non concluant | -0.45 | 0.00 |
| E1 | R2_12mois | 550.042 | 461.523 | 655.530 | 3759 | 360 | 4233859448 | non concluant | -6.40 | 0.00 |
| E1 | R3_3mois | 180.250 | 148.275 | 242.543 | 3729 | 10 | 1712642059 | non concluant | -5.71 | 0.00 |
| E2 | R1_gros | 4.941 | 3.694 | 7.441 | 620 | 20 | 1284929144 | gain | -53.76 | -67.27 |
| E2 | R1_typique | 2.419 | 1.958 | 3.824 | 11 | 1 | 1284929144 | non concluant | 6.42 | 0.00 |
| E3 | R1_gros | 3.211 | 2.659 | 10.634 | 88 | 20 | 3973420021 | gain | -69.95 | -95.35 |
| E3 | R1_typique | 2.185 | 1.571 | 3.103 | 9 | 1 | 3973420021 | non concluant | -3.89 | -18.18 |
| E4 | R2_mois | 253.328 | 216.287 | 343.043 | 2831 | 30 | 2526993989 | non concluant | 5.40 | -24.69 |
| E4 | R2_12mois | 710.514 | 542.226 | 781.613 | 3202 | 360 | 2526993989 | regression | 20.91 | -14.82 |
| E4 | R3_3mois | 208.695 | 145.795 | 272.398 | 2864 | 10 | 1430901521 | non concluant | 9.17 | -23.20 |

Observations des plans complets:

- Baseline R1 gros client: 452 commandes sur la fenetre et 2054 lignes sont traitees avant SORT GROUP BY STOPKEY et sa sortie de 20. Les montants sont donc calcules avant la limitation.
- E1: le composite (id_client,date_commande,id_commande) remplace le parcours simple pour les commandes. L'egalite sur id_client precede la plage date, puis l'identifiant departage les dates. Mais le plan conserve 452 commandes et 2054 lignes traitees avant limitation; 1826 gets medians contre 1894. E1 seul ne respecte pas le critere de gain. Les estimations restent 5 commandes contre 452 reelles. Le typique baisse a 8 gets mais son temps ne satisfait pas le critere.
- E2: la vue en ligne retient 20 commandes avant VIEW PUSHED PREDICATE et l'agregation des lignes. Le plan fait 20 demarrages de lecture des lignes, 88 lignes reelles, contre 452 demarrages et 2054 lignes au baseline. Le tri STOPKEY des commandes reste present. L'estimation de la vue limitee est 5 contre 20 reelles.
- E3: le parcours INDEX RANGE SCAN DESCENDING du composite et COUNT STOPKEY ne lisent que 20 commandes. Les montants restent calcules pour 20 commandes et 88 lignes. Le tri des commandes de E2 n'apparait plus. Les estimations de commandes restent 5 contre 20 reelles. Les 88 gets et 3.211 ms medians respectent les criteres sur le gros client. Le typique reste non concluant.
- E1 sur R2/R3 conserve exactement les plan hash du baseline. Les differences de temps ne sont pas attribuables a l'index.
- E4 (date_commande,statut,id_commande) place la plage de dates en tete. Son acces couvrant fournit les colonnes des commandes utiles a R2 et R3. Pour R2 douze mois, le plan lit 95052 entrees de l'index et conserve TABLE ACCESS FULL sur LIGNES_COMMANDE, HASH JOIN, HASH GROUP BY et SORT ORDER BY. Les commandes sont estimees a 8327 contre 95052 reelles. Les gets diminuent a 3202, mais le temps median augmente de 20.91%, seuil de regression observe. Les intervalles temporels se chevauchent; aucune cause externe ou effet general n'est deduit.

Equivalence: 96 compteurs de difference a zero, controles pour chaque cas des quatre experiences. MINUS dans les deux sens, MINUS ALL dans les deux sens, comparaison ordonnee avec ROW_NUMBER dans les deux sens, doublons des deux resultats. Pour les index, la requete de reference de ces controles porte NO_INDEX sur le seul index candidat afin de conserver l'acces sans cet index; ce hint est reserve au controle d'equivalence et n'est pas utilise pour les mesures. La reference et la variante utilisent les memes binds. R1 compare date DESC puis id DESC; R2 mois puis categorie; R3 quantite DESC puis produit ASC. Chaque cas mesure retrouve les volumes attendus.

E1 cree uniquement le composite client/date/id. E2 utilise uniquement la reecriture, apres suppression de l'index E1. E3 teste explicitement les deux ensemble apres les resultats separes. E4 se deroule apres suppression du candidat E3. Chaque index cree a ete supprime apres capture de son DDL DBMS_METADATA et de sa taille USER_SEGMENTS. Tailles E1 et E3: 7340032 octets, soit 7 Mo chacun; E4: 8388608 octets, soit 8 Mo. L'inventaire final retrouve les 11 index de depart, sans candidat experimental. Aucun index n'est retenu dans la base.

Les six droits SELECT temporaires cibles restent presents, conformement a l'instruction de ne les revoquer que sur demande. Aucune autre modification de privilege, aucun changement de donnees, aucune recollecte de statistiques de tables et aucune modification d'un autre schema n'a ete effectue. Aucun push Git.

Limites des mesures: meme protocole que le baseline; temps ecoule comprenant le fetch et l'affichage SQL*Plus, buffer gets obtenus par delta V$SQL du texte cible. Une seule serie par cas, groupee par experience. Aucune nouvelle alternance avec le baseline n'a ete effectuee, suivant la consigne de ne pas le refaire. Les plans, E-Rows, A-Rows, Starts et mesures individuelles sont conserves dans l'archive. Les verdicts correspondent aux seuils convenus sur ces observations, sans preuve causale supplementaire.
