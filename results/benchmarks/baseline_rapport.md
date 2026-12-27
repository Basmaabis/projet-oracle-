Baseline mesuree sans optimisation. Connexion COMMERCE_APP dans FREEPDB1, avec le mot de passe lu depuis la variable utilisateur Windows et transmis en entree standard uniquement.

Index attendus presents, aucun composite experimental. La cle primaire composee de LIGNES_COMMANDE est conservee. Anciens benchmarks copies sous results/benchmarks/historique_non_retenu sans supprimer les originaux. Statistiques collectees sur COMMERCE_APP avant les mesures, dates et num_rows consignes dans baseline_parametres_stats.log.

Binds id_client NUMBER, date_debut et date_fin VARCHAR2(10); predicats avec TO_DATE sur les binds. Le texte R1 est identique pour les deux clients et R2 pour les deux periodes. Seules les valeurs changent. Gros client 1 avec 894 commandes globales, client typique 13 avec 4 globales dont 1 en 2025. R1 couvre 2025, R2 juillet 2025 et 2025 complet, R3 octobre a decembre 2025. Toutes les bornes sont semi-ouvertes.

Chaque cas a une execution de chauffe puis 10 mesures dans une meme session SQL*Plus. Les dates des bornes de mesure proviennent de SYSTIMESTAMP avant l'execution et apres le fetch et affichage des resultats. Le temps inclut le traitement client SQL*Plus et le transfert des resultats; il ne constitue pas un temps CPU serveur. Les buffer gets sont les deltas de V$SQL.BUFFER_GETS, cumules sur les enfants du texte cible avec un tag unique a cette execution. Les deltas de session logical reads sont egalement enregistres dans mesures.csv et incluent l'instrumentation. Les plans ALLSTATS LAST contiennent Starts, E-Rows, A-Rows et Buffers pour les 55 executions.

Les trois captures DBA_TAB_PRIVS montrent absence initiale des six droits, presence pendant les mesures, absence apres revocation. Aucun role, privilege ANY, index ou donnee metier n'a ete modifie. Les six GRANT SELECT temporaires sur les vues SYS indiquees ont ete revoques a la fin de cette baseline, avant les prochaines etapes de la partie 3.

| Cas | Mediane ms | Min ms | Max ms | Buffer gets medians | A-Rows sortie | Plan hash |
|---|---:|---:|---:|---:|---:|---|
| R1_gros | 10.685 | 6.579 | 15.251 | 1894 | 20 | 790675688 |
| R1_typique | 2.274 | 1.907 | 3.141 | 11 | 1 | 790675688 |
| R2_mois | 240.339 | 224.677 | 299.707 | 3759 | 30 | 4233859448 |
| R2_12mois | 587.649 | 484.710 | 747.900 | 3759 | 360 | 4233859448 |
| R3_3mois | 191.161 | 154.447 | 235.646 | 3729 | 10 | 1712642059 |

Volumes valides: R1=20 et 1 lignes; R2=30 et 360 groupes mois-categorie uniques par GROUP BY; R3=10 lignes, egalites par id_produit. Chaque resultat a ete integralement recupere.

Observations des plans de la dixieme mesure:
- R1 utilise IX_COMMANDES_CLIENT, PK_LIGNES_COMMANDE, NESTED LOOPS OUTER et SORT GROUP BY STOPKEY. Pour le gros client, INDEX RANGE SCAN estime 10 lignes et en lit 894, puis COMMANDES estime 5 et en retourne 452 sur la fenetre. Le client typique lit 4 entrees d'index et retourne 1 commande sur la fenetre. Les deux cas ont le meme plan hash.
- R2 utilise des TABLE ACCESS FULL sur COMMANDES, LIGNES_COMMANDE et PRODUITS, des HASH JOIN, HASH GROUP BY et SORT ORDER BY. Les deux periodes ont le meme plan hash. COMMANDES estime 8327 lignes dans les deux cas contre 15631 puis 95052 reelles. Le GROUP BY estime 679 groupes contre 30 et 360 observes. Les estimations communes sont observees; aucune cause n'est deduite.
- R3 utilise TABLE ACCESS FULL sur COMMANDES et LIGNES_COMMANDE, HASH JOIN, HASH GROUP BY et SORT ORDER BY STOPKEY. L'aggregation estime 5000 groupes contre 4997 reels, puis renvoie 10 lignes. COMMANDES estime 23942 lignes contre 28545 reelles.

Aucun gain ni comparaison avec une optimisation n'est calcule a cette etape. Les repetitions sont groupees par cas, et n'ont pas ete alternees entre variantes puisqu'aucune variante n'est testee.
