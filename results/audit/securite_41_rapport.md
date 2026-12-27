Profil cree dans FREEPDB1. FAILED_LOGIN_ATTEMPTS=5; PASSWORD_LOCK_TIME=1/96 jour, soit 15 minutes: ralentit les tentatives sans verrouillage indefini. PASSWORD_LIFE_TIME=90 jours et PASSWORD_GRACE_TIME=7 jours: choix explicites pour cette demonstration universitaire. Fonction SYS.COMMERCE_VERIFY_PASSWORD: minimum 12 caracteres, majuscule, minuscule, chiffre et symbole, absence du nom utilisateur, changement du mot de passe si ancien fourni. Aucun mot de passe existant n’a ete change; la verification de complexite porte sur les futurs changements. Aucun PASSWORD EXPIRE n’a ete impose.

Seuls APP_OPERATEUR et APP_REPORTING recoivent PROFIL_APPLI. Les profils SYS et COMMERCE_APP ont ete releves sans modification. Les six droits V$ cibles ont ete revoques; les deux index sont conserves.

Cinq secrets volontairement faux ont ete generes en memoire pour APP_REPORTING: cinq ORA-01017, puis ORA-28000 au sixieme essai. Le compte a ete observe LOCKED(TIMED), puis deverrouille et observe OPEN. Aucun secret de connexion reel n’a ete necessaire a cette demonstration, et aucun secret n’a ete ecrit.

Le recensement complet des comptes ouverts et des droits PUBLIC est dans 02_profil.log. Aucun de ces comptes ni droits n’a ete modifie.

| Exigence | Resultat | Statut | Ligne de preuve |
|---|---|---|---|
| Six droits V$ revoques | Aucun droit cible apres les six REVOKE | PASS | 01_revoke_preflight.log:27 |
| Deux index conserves | Composite IX_AB_CMD_CLIENT_DATE et IX_COMMANDES_CLIENT presents | PASS | 01_revoke_preflight.log:34 |
| Fonction de complexite | Function created. | PASS | 02_profil.log:5 |
| PROFIL_APPLI cree | Profile created. | PASS | 02_profil.log:8 |
| Profil applique aux deux comptes | Deux ALTER USER reussis; comptes listes avec PROFIL_APPLI | PASS | 02_profil.log:11 |
| Cinq echecs de connexion | 5 ORA-01017 observes | PASS | 03_verrouillage.log:4 |
| Verrouillage | ORA-28000: The account is locked; login denied. | PASS | 03_verrouillage.log:34 |
| Deverrouillage | User altered.; APP_REPORTING OPEN | PASS | 03_verrouillage.log:54 |
| Comptes ouverts recenses | DBA_USERS en lecture seule | PASS | 02_profil.log:132 |
| Droits PUBLIC recenses | DBA_TAB_PRIVS en lecture seule | PASS | 02_profil.log:135 |
