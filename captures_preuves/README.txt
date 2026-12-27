
Captures ajoutées :
07 — requête de volumes et PDB, sans résultat final visible.
08 — 34 contraintes validées et début du relevé des comptes.
09 — états complets des comptes au moment de la capture.
10 — paramètres de PROFIL_APPLI.
11 — résultat partiel sur TDE et wallet.

Captures 12 à 26 : nouvelle série fournie par utilisateur.
Attention : 19 ne confirme pas la session opérateur ; 20 et 26 montrent SP2-0306, donc aucun succès de connexion applicative ne peut en être déduit. 22 montre un SQL_ID de remplacement non trouvé. 24 décrit uniquement l’état actuel de COMMERCE_INCIDENT, pas une restauration complète : 176937 commandes et 795513 lignes visibles.

27 : session APP_OPERATEUR dans FREEPDB1, lecture de 5000 produits et refus UPDATE ORA-41900, ROLLBACK.
28 : appel de la procédure sécurisée autorisé, curseur ouvert ; aucun comptage des résultats dans ce contrôle.

29 : APP_REPORTING dans FREEPDB1 ; lecture de V_RPT_COMMANDES : 200000 ; accès direct à CLIENTS refusé par ORA-00942.

Sélection finale : les captures 04, 06, 07, 08, 09, 10, 11, 12, 14, 15, 16, 19, 20, 21, 22, 24 et 26 ont été déplacées dans ../captures_ecartees selon la sélection de l’utilisateur. Les descriptions précédentes sont historiques.

30-31 : résultats R1 et mesure individuelle, respectivement 88 et 1894 gets ; ne montrent pas ALLSTATS LAST ni les médianes.
32 : extrait de trois identifiants perdus, pas la liste complète ni la fenêtre RPO.
33 : statistiques des phases de récupération provenant du CSV affiché.
34 : cinq refus ORA-01017, ORA-28000, LOCKED(TIMED), puis OPEN.
35 : résultats partiels de démonstration ; résultat sécurisé avec injection absent de cette capture.
36 : résultats normaux 1/1 et injection 0/20000 ; partie basse contenant des erreurs de commandes terminal, à signaler si utilisée.
