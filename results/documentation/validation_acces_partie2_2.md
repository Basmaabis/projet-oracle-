La validation des contrôles d'accès de la partie 2.2 est PASS pour les tests exécutés.

Le script simplifié contient des instructions SQL*Plus directes, sans savepoint ni PL/SQL de pilotage. Les commentaires de test acceptent les refus de privilège ORA-01031, ORA-00942 ou ORA-41xxx, après vérification du message. Une erreur de colonne, de syntaxe ou de contrainte invalide le test. Les pauses ont permis une vérification manuelle avant chaque instruction suivante. Le code retour SQL*Plus est nul, car les erreurs attendues sont laissées en CONTINUE. La qualification PASS repose sur l'inspection des messages conservés, pas sur ce seul code retour.

La documentation officielle ORA-41900 utilise le modèle « missing privilege privilege on "owner_name"."object_name" ». Le paramètre privilege désigne le privilège objet manquant. UPDATE, INSERT et DELETE utilisent le même code ORA-41900. Aucun code distinct pour chacune de ces opérations n'est requis. Source https://docs.oracle.com/en/error-help/db/ora-41900/ et https://docs.oracle.com/en/database/oracle/oracle-database/26/ddscg/data-grants.html . La documentation consultée est étiquetée 26ai. Les messages observés dans ce conteneur font foi pour cette exécution.

Le premier refus de prix est désormais PASS. L'attente initiale ORA-01031 était une hypothèse erronée corrigée après observation. Le fichier test_acces_ora41900_stop.log est conservé.

Les 12 erreurs réellement observées sont reproduites exactement dans la table ci-dessous. Aucun ORA-00904, erreur de syntaxe ou violation de contrainte n'a été observé.

| Exigence et test | Message obtenu ou résultat | Statut | Journal |
|---|---|---|---|
| Operateur UPDATE prix produit | ORA-41900: missing UPDATE privilege on "COMMERCE_APP"."PRODUITS" | PASS | results/logs/test_acces_full.log |
| Operateur UPDATE autre colonne commande | ORA-41900: missing UPDATE privilege on "COMMERCE_APP"."COMMANDES" | PASS | results/logs/test_acces_full.log |
| Operateur DELETE commande | ORA-41900: missing DELETE privilege on "COMMERCE_APP"."COMMANDES" | PASS | results/logs/test_acces_full.log |
| Operateur CREATE TABLE | ORA-01031: insufficient privileges | PASS | results/logs/test_acces_full.log |
| Reporting SELECT CLIENTS | ORA-00942: table or view "COMMERCE_APP"."CLIENTS" does not exist | PASS | results/logs/test_acces_full.log |
| Reporting SELECT COMMANDES | ORA-00942: table or view "COMMERCE_APP"."COMMANDES" does not exist | PASS | results/logs/test_acces_full.log |
| Reporting SELECT LIGNES_COMMANDE | ORA-00942: table or view "COMMERCE_APP"."LIGNES_COMMANDE" does not exist | PASS | results/logs/test_acces_full.log |
| Reporting SELECT PRODUITS | ORA-00942: table or view "COMMERCE_APP"."PRODUITS" does not exist | PASS | results/logs/test_acces_full.log |
| Reporting SELECT CATEGORIES | ORA-00942: table or view "COMMERCE_APP"."CATEGORIES" does not exist | PASS | results/logs/test_acces_full.log |
| Reporting UPDATE vue | ORA-41900: missing UPDATE privilege on "COMMERCE_APP"."V_RPT_COMMANDES" | PASS | results/logs/test_acces_full.log |
| Reporting INSERT vue | ORA-41900: missing INSERT privilege on "COMMERCE_APP"."V_RPT_COMMANDES" | PASS | results/logs/test_acces_full.log |
| Reporting CREATE TABLE | ORA-01031: insufficient privileges | PASS | results/logs/test_acces_full.log |
| Lecture clients operateur | 20000 | PASS | results/logs/test_acces_full.log |
| UPDATE statut autorise | 1 row updated. / Rollback complete. | PASS | results/logs/test_acces_full.log |
| Lectures vues et analyses | 200000 commandes; 899211 lignes; R1=20; R2=720; R3=10 | PASS | results/logs/test_acces_full.log |
| Donnees conservees | 20000 / 30 / 5000 / 200000 / 899211; hash ordonne=17396644729581625011 identique | PASS | results/logs/test_acces_counts_hash_before_complete.log; results/logs/test_acces_counts_hash_after_complete.log |
| Aucun privilege systeme ANY | Aucune ligne ANY; comptes CREATE SESSION uniquement; roles sans privilege systeme | PASS | results/logs/03_acces_privilege_matrix.log |
| UPDATE limite a STATUT | ROLE_OPERATEUR UPDATE(COMMANDES.STATUT), sans droit UPDATE de table | PASS | results/logs/03_acces_privilege_matrix.log |
| Vues sans colonnes personnelles | 0 colonne personnelle parmi les 11 colonnes | PASS | results/logs/03_acces_views_privacy_and_app_privs.log |
| Requalification du premier refus prix | ORA-41900: missing UPDATE privilege on "COMMERCE_APP"."PRODUITS". Attente initiale ORA-01031 erronee, corrigee apres observation. | PASS | results/logs/test_acces_ora41900_stop.log |

COMMERCE_APP possède CREATE TABLE en direct, avec ADMIN_OPTION=NO. Ce point est à examiner en partie 4. Ce privilège n'a pas été modifié. Aucun nouveau privilège ni objet n'a été créé pendant ces tests. L'UPDATE autorisé a été annulé, et les tentatives interdites ont toutes été refusées. Les comptages et le checksum ordonné de COMMANDES sont identiques avant et après. Les checksums constituent des preuves de contrôle avec risque de collision théorique, sans comparaison exhaustive des lignes.

