Complement audit 4.2. Les politiques DELETE et LOGON existaient deja. La politique COM_INC_LOGON_FAIL couvrait seulement COMMERCE_INCIDENT; son activation a ete etendue a APP_REPORTING WHENEVER NOT SUCCESSFUL, sans creer de doublon. COM_INC_DELETE et COM_INC_INSERT couvrent seulement les actions du compte COMMERCE_INCIDENT sur les objets specifies, succes et echecs. COM_INC_PRIX reste active sur UPDATE PRODUITS, avec filtrage analytique du prix par SQL_TEXT.

Janvier 2024 a ete supprime dans la copie: 6635 commandes et 29766 lignes puis COMMIT. Deux traces DELETE reussies sont presentes, avec DBUSERNAME, EVENT_TIMESTAMP, USERHOST f18a8dab9a74, CLIENT_PROGRAM_NAME sqlplus@f18a8dab9a74 (TNS V1-V3), politiques et SQL_TEXT complets. Etat final: 176937 commandes et 795513 lignes. Les suppressions validees de janvier 2024 et juillet 2025 restent en place; aucune restauration realisee.

APP_REPORTING: cinq secrets faux generes en memoire, cinq ORA-01017 et cinq traces LOGON retour 1017 portant ORA_LOGIN_LOGOUT et COM_INC_LOGON_FAIL. Le compte termine LOCKED(TIMED), conformement au seuil de cinq echecs du profil. Aucun ALTER USER de deblocage n'a ete execute dans cette autorisation. Aucun mot de passe reel n'a ete ecrit.

Volume: une instruction INSERT SELECT de 10000 lignes distinctes, puis ROLLBACK. Comptages 795513 -> 805513 -> 795513. Politique COM_INC_INSERT active pendant toute la mesure: ACTIONS INSERT ON COMMERCE_INCIDENT.LIGNES_COMMANDE, BY COMMERCE_INCIDENT, succes et echecs, sans condition de ligne. Un evenement INSERT avec retour 0. SQL_TEXT est un CLOB de 561 caracteres ASCII, soit 561 octets mesures; aucun texte tronque par l'extraction de 4000 caracteres. Ce volume exclut les metadonnees et n'est pas une taille physique totale de l'enregistrement.

AUDSYS alloue 43712512 octets avant et apres. Un delta nul ne mesure pas les octets utilises dans les extents, et ne signifie pas un stockage nul. FLUSH_UNIFIED_AUDIT_TRAIL n'a pas ete reappele: il a deja echoue avec PLS-00302 sur cette instance 26ai. La documentation officielle explique que la procedure est retiree, les evenements etant directement ecrits dans les tables internes. Les nouveaux evenements ont ete retrouves directement. Source https://docs.oracle.com/en/database/oracle/oracle-database/26/arpls/DBMS_AUDIT_MGMT.html . Aucun CLEAN_AUDIT_TRAIL ni autre purge.

Cinq limites et couts appuyes sur la mesure:
1. Ici 10000 lignes en une instruction donnent un evenement; le nombre d'instructions, plutot que le nombre de lignes, pilote cette observation.
2. Les 561 octets de SQL_TEXT excluent metadonnees et index: ils ne permettent pas de predire seuls la taille de la piste.
3. Le ROLLBACK conserve la trace; les essais annules contribuent donc aussi au volume historique.
4. Les cinq connexions incorrectes produisent cinq traces et verrouillent le compte; un audit de connexions tres sollicite exige un suivi du volume et des verrouillages.
5. Aucun temps CPU ni surcout de latence n'a ete mesure par A/B avec et sans audit; le delta d'allocation nul ne demontre donc ni absence de stockage ni absence de cout.

| Exigence | Resultat | Statut | Preuve |
|---|---|---|---|
| Politiques existantes et actives | COM_INC_DELETE, COM_INC_PRIX, COM_INC_INSERT actives pour COMMERCE_INCIDENT; COM_INC_LOGON_FAIL active pour COMMERCE_INCIDENT et APP_REPORTING en echec seulement | PASS | 10_preflight_complement.log;11_activation_logon.log |
| Suppression janvier 2024 | 6635 commandes et 29766 lignes supprimees, COMMIT; deux traces DELETE avec utilisateur, heure, host, programme et SQL_TEXT | PASS | 12_incident.log;16_traces.log |
| APP_REPORTING cinq echecs | 5 ORA-01017, 5 traces LOGON retour 1017 avec COM_INC_LOGON_FAIL; compte LOCKED(TIMED) apres le test, pas de deblocage execute | PASS | 13_logon_1.log a 13_logon_5.log;16_traces.log |
| INSERT 10000 puis ROLLBACK | 795513 avant, 805513 pendant, 795513 apres; un evenement INSERT | PASS | 15_insert.log;16_traces.log |
| Taille mesuree | SQL_TEXT complet 561 octets ASCII; taille physique totale evenement non isolee; allocation globale AUDSYS 43712512 octets avant/apres | PASS | 14_volume_before.log;16_traces.log |
| FLUSH_UNIFIED_AUDIT_TRAIL | Composant absent sur Oracle 26ai, PLS-00302 historique; lecture directe des traces reussie | FAIL | 04_flush_indisponible.log;16_traces.log |
