Les verdicts temporels de regression E4 des deux premieres series ne sont pas retenus: ils ne sont pas reproduits. Les mesures brutes sont conservees comme historique. Cette etape utilise uniquement les nouvelles series alternees A/B, sans relancer les series E1-E4.

Comptages avant/apres et apres chaque essai d'insertion: 20000 clients, 30 categories, 5000 produits, 200000 commandes, 899211 lignes. Le hash ordonne de COMMANDES est inchange: 17396644729581625011. Les identifiants 920000001 a 920010000 sont absents apres chaque rollback. Les donnees sont preservees. Aucun COMMIT explicite, flush ou regather n'a ete execute. Les DDL d'index ont leurs commits implicites Oracle mais sont executes uniquement hors transaction, apres ROLLBACK. Les allocations physiques de segments peuvent persister apres rollback.

Rapports E-Rows/A-Rows du baseline R1 client 1 sur 12 mois:

| Operation | Starts | E-Rows par demarrage | A-Rows cumule | A/(E x Starts) | (E x Starts)/A |
|---|---:|---:|---:|---:|---:|
| INDEX IX_COMMANDES_CLIENT, total client | 1 | 10 | 894 | 89.400 | 0.011186 |
| TABLE COMMANDES apres filtre de dates | 1 | 5 | 452 | 90.400 | 0.011062 |
| TABLE LIGNES_COMMANDE | 452 | 4 | 2054 | 1.136062 | 0.880234 |
| NESTED LOOPS OUTER | 1 | 22 | 2054 | 93.363636 | 0.010711 |

Il faut comparer 2054 lignes a 4 x 452 = 1808 estimees pour la lecture des lignes, et non a 4 seules. Les 894 commandes du client ne sont pas les 452 commandes dans la fenetre. Ces valeurs sont relues dans le plan baseline conserve et retrouvees dans le nouveau plan A de R1.

Protocole A/B: un index candidat seulement a la fois, une chauffe A/B puis 20 paires A,B. Aucun nouveau baseline independant. A est la requete de reference, avec NO_INDEX sur le seul candidat pour permettre l'alternance sans DDL entre mesures. B est E3 pour R1 ou la requete avec E4 pour R2/R3. Les textes portent un commentaire unique. SET TERMOUT OFF est utilise dans les fichiers SQL invoques par @ et les resultats complets sont spoules. Aucun COUNT englobant ne remplace les requetes metier. Tous les resultats sont fetches. Le temps inclut fetch, formatage et ecriture du spool; les gets sont les deltas V$SQL du texte cible. Les plans ALLSTATS LAST sont captures pour chaque execution et ROLLBACK suit chaque essai.

Criteres: gain si gets medians baissent d'au moins 20% et B est entierement plus rapide que A dans les intervalles min/max. Regression si l'intervalle B est entierement plus lent. Sinon non concluant.

| Cas | Variante | N | Mediane ms | Min | Max | Gets medians | Plan hash | Verdict |
|---|---|---:|---:|---:|---:|---:|---|---|
| R1_gros | A | 20 | 7.779 | 6.327 | 19.040 | 1894 | 790675688 | reference |
| R1_gros | B | 20 | 2.935 | 2.300 | 4.136 | 88 | 4271140669 | gain |
| R2_12mois | A | 20 | 428.791 | 408.101 | 514.454 | 3759 | 3699365597 | reference |
| R2_12mois | B | 20 | 435.621 | 422.413 | 486.116 | 3648 | 317873307 | non concluant |
| R3_3mois | A | 20 | 101.275 | 98.953 | 123.997 | 3729 | 1712642059 | reference |
| R3_3mois | B | 20 | 99.177 | 98.020 | 123.934 | 2864 | 3548633602 | non concluant |

R1 A conserve le plan baseline. E3 limite a 20 commandes par index descendant avant le calcul des montants sur 88 lignes. R2 B utilise dans cette serie INDEX FAST FULL SCAN de IX_AB_CMD_DATE_STATUT, 893 buffers sur l'index, d'ou 3648 gets totaux avec PRODUITS et LIGNES_COMMANDE. Ce plan differe du parcours par plage observe dans la serie E4 precedente. Il ne faut donc pas supposer ses gets identiques a ceux des anciennes series. Les intervalles A/B se chevauchent pour R2 et R3, donc aucun gain ni regression temporel n'est retenu.

Robustesse E3: une chauffe puis une observation de gets par client et variante, huit controles d'equivalence par client. Les mesures de robustesse ne sont pas des medianes. Les cinq clients couvrent gros, occasionnel a 4 commandes, occasionnel a 1 commande et reguliers a 6 et 51 commandes. Les dates partagees comptent les groupes de commandes ayant la meme date dans la fenetre.

| Client | Profil | Total | Fenetre 12 mois | Dates partagees | Gets A | Gets E3 | Equivalence |
|---|---|---:|---:|---:|---:|---:|---|
| 1 | GROS | 894 | 452 | 119 | 1894 | 88 | PASS |
| 13 | OCCASIONNEL | 4 | 1 | 0 | 11 | 9 | PASS |
| 27 | OCCASIONNEL | 1 | 1 | 0 | 8 | 9 | PASS |
| 13011 | REGULIER | 6 | 5 | 0 | 27 | 27 | PASS |
| 13024 | REGULIER | 51 | 29 | 2 | 144 | 93 | PASS |

Les 40 controles MINUS deux sens, MINUS ALL deux sens, ROW_NUMBER deux sens et doublons deux resultats valent zero. Les plans et les resultats des cinq clients sont conserves. E3 peut augmenter les gets sur un client a une commande (9 contre 8); son gain n'est donc pas universel.

Cout d'ecriture: meme lot de 10000 commandes (clients 1 a 10000, date 2025-12-31, statut PAYEE, IDs 920000001 a 920010000), une ligne par commande avec produit 1, quantite 1 et prix courant lu. Cinq paires SANS puis AVEC, dans cet ordre alterne. Chaque paire utilise les memes parametres, avec rollback et controle des comptages/hash apres chaque essai. L'index est physiquement absent dans SANS et present dans AVEC. Creation/suppression sont hors de la fenetre SYSTIMESTAMP. Le temps mesure porte sur les deux INSERT, le redo et les lectures logiques sont releves dans V$MYSTAT via V$STATNAME, avant rollback. Aucun temps de COMMIT n'est inclus.

| Mode | N | Temps median/min/max s | Redo median/min/max octets | Lectures logiques median/min/max |
|---|---:|---|---|---|
| SANS | 5 | 0.066956 / 0.048579 / 0.109231 | 1894400 / 1894400 / 3325712 | 41940 / 41940 / 43821 |
| AVEC | 5 | 0.072209 / 0.067605 / 0.094566 | 4394216 / 4394076 / 4395384 | 45190 / 45189 / 45390 |

Variations des medianes AVEC/SANS: temps 7.85%, redo 131.96%, lectures logiques 7.75%. Les intervalles de temps d'insertion se chevauchent: aucun surcout temporel certain n'est etabli par ce seul essai. Le cout de maintenance en redo et lectures est mesure. Les allocations, la chauffe et l'ordre fixe SANS/AVEC restent des limites.

Etat final: IX_AB_CMD_CLIENT_DATE(ID_CLIENT,DATE_COMMANDE,ID_COMMANDE) est present, DDL enregistre, taille USER_SEGMENTS 8388608 octets = 8 Mo. L'index date/statut E4 est supprime apres sauvegarde DDL/taille. IX_COMMANDES_CLIENT est conserve. Son prefixe ID_CLIENT est couvert logiquement par le composite, qui peut aussi servir d'index de FK. Il devient candidat a la redondance pour ces acces, mais l'index simple plus etroit peut rester avantageux pour d'autres requetes; son inutilite universelle n'a pas ete prouvee. Aucune suppression de cet index simple n'a ete executee. Les six droits V$ restent en place.
