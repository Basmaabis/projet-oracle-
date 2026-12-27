Complement prix valide: voir audit_prix_validation.md et les journaux 08/09. La mention historique de demonstration UPDATE non executee ci-dessous est remplacee par ce complement.

Audit configure uniquement dans FREEPDB1 pour COMMERCE_INCIDENT. COM_INC_DELETE audite DELETE sur COMMANDES et LIGNES_COMMANDE, par COMMERCE_INCIDENT, succes et echecs. COM_INC_PRIX audite tous les UPDATE de PRODUITS par ce compte; un filtre REGEXP_LIKE sur SQL_TEXT recherche PRIX_COURANT pour l'analyse des changements de prix. Ce filtre ne limite pas la collecte. Aucun changement de prix n'a ete execute pour tester cette politique; la requete filtrante n'a trouve aucune trace. COM_INC_LOGON_FAIL audite LOGON uniquement non reussi pour ce compte. COM_INC_INSERT audite INSERT sur LIGNES_COMMANDE par ce compte, succes et echecs, sans condition; cette politique est restee active pendant la mesure. Les quatre politiques restent actives apres l'experience.

L'instance se presente comme Oracle AI Database 26ai Free 23.26.4.0.0. La procedure FLUSH_UNIFIED_AUDIT_TRAIL est absente: ORA-06550 / PLS-00302 observe. La documentation Oracle confirme son retrait et l'ecriture directe des evenements dans la table relationnelle interne. L'appel demande est donc BLOCKED techniquement, mais les evenements ont ete retrouves directement sans purge. Source https://docs.oracle.com/en/database/oracle/oracle-database/26/arpls/DBMS_AUDIT_MGMT.html .

Incident: juillet 2025, 73932 lignes et 16428 commandes supprimees puis COMMIT. Etat de la copie apres incident: 183572 commandes et 825279 lignes. Le mois reste supprime, aucune restauration n'a ete executee dans cette etape. Deux evenements DELETE avec RETURN_CODE=0 sont observes, avec DBUSERNAME COMMERCE_INCIDENT, USERHOST f18a8dab9a74, CLIENT_PROGRAM_NAME sqlplus@f18a8dab9a74 (TNS V1-V3), horodatages et SQL_TEXT. Horodatages affiches dans le journal: 21-DEC-26 03.02.59.921425 PM et 03.03.00.302469 PM (format de session Oracle conserve brut).

Volume: une seule instruction INSERT SELECT a cree 10000 lignes valides distinctes sur des commandes existantes, puis ROLLBACK. Les comptages sont 825279 avant, 835279 pendant, 825279 apres. Un seul enregistrement audit INSERT cible est observe, portant COM_INC_INSERT et RETURN_CODE=0. L'audit persiste apres ROLLBACK. SQL_TEXT complet: 554 caracteres ASCII et 554 octets, verifie par longueur CLOB et LENGTHB du texte extrait (limite 4000, sans troncature ici). Cela mesure la charge du texte SQL, pas la taille totale physique de l'enregistrement avec metadonnees, LOB et index.

AUDSYS alloue 43712512 octets avant et apres la mesure, soit un delta nul. L'espace utilise dans les extents n'est pas mesure par DBA_SEGMENTS et l'allocation globale partagee ne permet pas d'isoler cet evenement. Il serait incorrect de conclure a zero octet de stockage. Aucune latence ni surcharge CPU de l'audit n'a ete mesuree par une comparaison avec et sans politique.

Un echec de connexion volontaire a produit ORA-01017 et une trace LOGON retour 1017 portant ORA_LOGIN_LOGOUT et COM_INC_LOGON_FAIL, meme evenement associe a deux politiques. Le mot de passe volontairement faux a ete genere en memoire. Aucun secret reel n'est ecrit dans les fichiers. Les schemas COMMERCE_APP, COMMERCE_TEST et COMMERCE_RESTORE_CHECK n'ont pas ete modifies. Aucune purge ni nettoyage d'audit, aucun push Git.

Cinq observations sur les limites et couts:
1. Cette politique est au niveau instruction: 10000 lignes inserees produisent un evenement, donc le volume de traces ne s'extrapole pas par ligne.
2. Les 554 octets de texte SQL excluent les metadonnees; multiplier les instructions ou leur longueur augmente la charge a conserver, sans estimation physique extrapolee ici.
3. L'audit persiste malgre ROLLBACK; les essais annules alimentent donc aussi l'historique et doivent entrer dans une politique de retention.
4. L'allocation globale AUDSYS inchangee ne mesure pas le stockage consomme: un audit excessif peut remplir les extents existants avant une nouvelle allocation.
5. Aucun cout CPU/latence n'est quantifie ici; la collecte UPDATE large peut produire des faux positifs pour les prix et SQL_TEXT peut exposer des valeurs sensibles. Acces restreint et collecte ciblee sont a evaluer, sans modifier les autres projets.

| Exigence | Resultat | Statut | Journal |
|---|---|---|---|
| Politiques | 4 politiques creees et activees: DELETE, UPDATE PRODUITS, LOGON echec, INSERT lignes | PASS | 02_policies.log |
| Suppression juillet 2025 | 16428 commandes et 73932 lignes supprimees, COMMIT; 2 evenements DELETE avec retour 0 | PASS | 03_incident.log;04_flush_delete.log |
| Identite des traces | COMMERCE_INCIDENT; horodatages; USERHOST=f18a8dab9a74; sqlplus@f18a8dab9a74 (TNS V1-V3); SQL_TEXT complet | PASS | 04_flush_delete.log;07_audit_volume.log |
| LOGON echec | ORA-01017 puis trace retour 1017; COM_INC_LOGON_FAIL et ORA_LOGIN_LOGOUT | PASS | 06_logon_echec.log;07_audit_volume.log |
| INSERT annule | 825279 -> 835279 -> 825279 lignes; 10000 rows created puis ROLLBACK | PASS | 05_insert_volume.log |
| Volume audit INSERT | 1 evenement pour 10000 lignes; SQL_TEXT=554 octets et 554 caracteres | PASS | 07_audit_volume.log |
| Taille physique totale de evenement | Non isolable par ces mesures; AUDSYS alloue 43712512 octets avant et apres, delta 0 | BLOCKED | 04_flush_delete.log;07_audit_volume.log |
| FLUSH explicite | PLS-00302, composant retire dans Oracle 26ai; traces lues directement | BLOCKED | 04_flush_indisponible.log |
| Prix | Politique UPDATE PRODUITS active; filtre analytique SQL_TEXT sur PRIX_COURANT; aucun UPDATE produit execute pour demonstration | PASS | 02_policies.log;07_audit_volume.sql |
