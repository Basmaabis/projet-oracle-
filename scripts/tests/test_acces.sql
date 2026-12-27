SET ECHO OFF
SET VERIFY OFF
SET DEFINE ON
SET FEEDBACK ON
WHENEVER SQLERROR CONTINUE NONE
ACCEPT p_operateur_pwd CHAR PROMPT 'Mot de passe APP_OPERATEUR : ' HIDE
ACCEPT p_reporting_pwd CHAR PROMPT 'Mot de passe APP_REPORTING : ' HIDE
SPOOL /scripts/logs/test_acces.log
ALTER SESSION SET CONTAINER = FREEPDB1;
SHOW CON_NAME
PROMPT === SESSION APP_OPERATEUR ===
CONNECT APP_OPERATEUR/"&&p_operateur_pwd"@//localhost:1521/FREEPDB1
UNDEFINE p_operateur_pwd
SELECT USER AS SESSION_USER, SYS_CONTEXT('USERENV','CON_NAME') AS CON_NAME FROM dual;
SET ECHO ON
PROMPT TEST OPERATEUR - lecture clients
-- Attendu: une ligne de comptage, consultation autorisee.
SELECT COUNT(*) AS NB_CLIENTS FROM COMMERCE_APP.CLIENTS;
PAUSE Verification du resultat clients. Entree pour continuer.
PROMPT TEST OPERATEUR - changement du statut
-- Attendu: UPDATE reussi, puis ROLLBACK sans erreur.
UPDATE COMMERCE_APP.COMMANDES SET STATUT='PAYEE' WHERE ID_COMMANDE=1;
ROLLBACK;
PAUSE Verification UPDATE puis ROLLBACK. Entree pour continuer.
PROMPT TEST OPERATEUR - prix produit interdit
-- Attendu: refus de privilege (ORA-01031, ORA-00942 ou ORA-41xxx). Rejeter ORA-00904, syntaxe ou contrainte.
UPDATE COMMERCE_APP.PRODUITS SET PRIX_COURANT=PRIX_COURANT+1 WHERE ID_PRODUIT=1;
PAUSE Verification refus de privilege. Entree pour continuer.
PROMPT TEST OPERATEUR - autre colonne commande interdite
-- Attendu: refus de privilege (ORA-01031, ORA-00942 ou ORA-41xxx). Rejeter ORA-00904, syntaxe ou contrainte.
UPDATE COMMERCE_APP.COMMANDES SET ID_CLIENT=ID_CLIENT WHERE ID_COMMANDE=1;
PAUSE Verification refus de privilege. Entree pour continuer.
PROMPT TEST OPERATEUR - suppression interdite
-- Attendu: refus de privilege (ORA-01031, ORA-00942 ou ORA-41xxx). Rejeter ORA-00904, syntaxe ou contrainte.
DELETE FROM COMMERCE_APP.COMMANDES WHERE ID_COMMANDE=1;
PAUSE Verification refus de privilege. Entree pour continuer.
PROMPT TEST OPERATEUR - RECHERCHER_CLIENTS corrigee (4.4)
-- Attendu: execution autorisee ; le payload d'injection est traite comme un simple nom (0 ligne attendue).
VARIABLE rc REFCURSOR
EXEC COMMERCE_APP.RECHERCHER_CLIENTS('Nom12997', :rc);
PRINT rc
PAUSE Verification appel normal RECHERCHER_CLIENTS. Entree pour continuer.
EXEC COMMERCE_APP.RECHERCHER_CLIENTS(''' OR ''1''=''1', :rc);
PRINT rc
PAUSE Verification payload injection bloque (0 ligne attendue). Entree pour continuer.
PROMPT TEST OPERATEUR - procedure vulnerable interdite (4.4)
-- Attendu: refus de privilege (ORA-06550 / PLS-00201, ORA-01031, ORA-00942 ou ORA-41xxx).
VARIABLE rc_vuln REFCURSOR
EXEC COMMERCE_TEST.RECHERCHER_CLIENTS('Nom12997', :rc_vuln);
PAUSE Verification refus EXECUTE sur COMMERCE_TEST.RECHERCHER_CLIENTS. Entree pour continuer.
PROMPT TEST OPERATEUR - creation objet interdite, dernier test de cette session
-- Attendu: refus de privilege (ORA-01031, ORA-00942 ou ORA-41xxx). Dernier test de session.
CREATE TABLE TEST_ACCES_INTERDIT_OP (ID NUMBER);
PAUSE Si ORA-01031 est observe, entree pour continuer vers APP_REPORTING. Si CREATE TABLE reussit, interrompre ici.
PROMPT === SESSION APP_REPORTING ===
SET ECHO OFF
CONNECT APP_REPORTING/"&&p_reporting_pwd"@//localhost:1521/FREEPDB1
UNDEFINE p_reporting_pwd
SET ECHO ON
SELECT USER AS SESSION_USER, SYS_CONTEXT('USERENV','CON_NAME') AS CON_NAME FROM dual;
PROMPT TEST REPORTING - lecture des deux vues
-- Attendu: deux comptages autorises.
SELECT COUNT(*) AS NB_COMMANDES FROM COMMERCE_APP.V_RPT_COMMANDES;
PAUSE Verification V_RPT_COMMANDES. Entree pour continuer.
SELECT COUNT(*) AS NB_LIGNES FROM COMMERCE_APP.V_RPT_LIGNES;
PAUSE Verification V_RPT_LIGNES. Entree pour continuer.
PROMPT TEST REPORTING - R1 depuis ID_CLIENT, sans donnees personnelles
-- Attendu: au plus 20 lignes, calcul depuis les vues.
SELECT COUNT(*) AS R1_ROWS FROM (
  SELECT c.ID_COMMANDE,c.DATE_COMMANDE,c.STATUT,
         (SELECT NVL(SUM(l.QUANTITE*l.PRIX_UNITAIRE),0)
            FROM COMMERCE_APP.V_RPT_LIGNES l
           WHERE l.ID_COMMANDE=c.ID_COMMANDE) MONTANT
  FROM COMMERCE_APP.V_RPT_COMMANDES c
  WHERE c.ID_CLIENT=(SELECT ID_CLIENT FROM (
    SELECT ID_CLIENT,COUNT(*) NB FROM COMMERCE_APP.V_RPT_COMMANDES
    GROUP BY ID_CLIENT ORDER BY NB DESC,ID_CLIENT ASC FETCH FIRST 1 ROW ONLY))
    AND c.DATE_COMMANDE>=DATE '2024-01-01'
    AND c.DATE_COMMANDE<DATE '2026-01-01'
  ORDER BY c.DATE_COMMANDE DESC,c.ID_COMMANDE DESC
  FETCH FIRST 20 ROWS ONLY
);
PAUSE Verification R1. Entree pour continuer.
PROMPT TEST REPORTING - R2 mois et categorie, hors annulees
-- Attendu: requete SELECT autorisee via V_RPT_LIGNES.
SELECT TRUNC(DATE_COMMANDE,'MM') MOIS,ID_CATEGORIE,
       SUM(QUANTITE*PRIX_UNITAIRE) VENTES
FROM COMMERCE_APP.V_RPT_LIGNES
WHERE STATUT<>'ANNULEE'
GROUP BY TRUNC(DATE_COMMANDE,'MM'),ID_CATEGORIE
ORDER BY MOIS,ID_CATEGORIE;
PAUSE Verification R2. Entree pour continuer.
PROMPT TEST REPORTING - R3 dix produits, hors annulees
-- Attendu: 10 produits via V_RPT_LIGNES.
SELECT ID_PRODUIT,SUM(QUANTITE) QUANTITE_VENDUE
FROM COMMERCE_APP.V_RPT_LIGNES
WHERE DATE_COMMANDE>=DATE '2025-10-01'
  AND DATE_COMMANDE<DATE '2026-01-01'
  AND STATUT<>'ANNULEE'
GROUP BY ID_PRODUIT
ORDER BY QUANTITE_VENDUE DESC,ID_PRODUIT ASC
FETCH FIRST 10 ROWS ONLY;
PAUSE Verification R3. Entree pour continuer.
PROMPT TEST REPORTING - CLIENTS invisible
-- Attendu: refus de privilege (ORA-01031, ORA-00942 ou ORA-41xxx). Rejeter ORA-00904, syntaxe ou contrainte.
SELECT COUNT(*) FROM COMMERCE_APP.CLIENTS;
PAUSE Verification refus de lecture. Entree pour continuer.
PROMPT TEST REPORTING - tables de base invisibles
-- Attendu: refus de privilege (ORA-01031, ORA-00942 ou ORA-41xxx). Rejeter ORA-00904, syntaxe ou contrainte.
SELECT COUNT(*) FROM COMMERCE_APP.COMMANDES;
PAUSE Verification refus de lecture. Entree pour continuer.
SELECT COUNT(*) FROM COMMERCE_APP.LIGNES_COMMANDE;
PAUSE Verification refus de lecture. Entree pour continuer.
SELECT COUNT(*) FROM COMMERCE_APP.PRODUITS;
PAUSE Verification refus de lecture. Entree pour continuer.
SELECT COUNT(*) FROM COMMERCE_APP.CATEGORIES;
PAUSE Verification refus de lecture. Entree pour continuer.
PROMPT TEST REPORTING - ecriture sur la vue interdite
-- Attendu: refus de privilege (ORA-01031, ORA-00942 ou ORA-41xxx). Rejeter ORA-00904, syntaxe ou contrainte.
UPDATE COMMERCE_APP.V_RPT_COMMANDES SET STATUT=STATUT WHERE ID_COMMANDE=1;
PAUSE Verification refus d ecriture. Entree pour continuer.
-- Attendu: refus de privilege (ORA-01031, ORA-00942 ou ORA-41xxx). Rejeter ORA-00904, syntaxe ou contrainte.
INSERT INTO COMMERCE_APP.V_RPT_COMMANDES(ID_COMMANDE,ID_CLIENT,DATE_COMMANDE,STATUT)
VALUES(999999999,1,DATE '2025-12-31','EN_ATTENTE');
PAUSE Verification refus d ecriture. Entree pour continuer.
PROMPT TEST REPORTING - RECHERCHER_CLIENTS corrigee interdite (4.4)
-- Attendu: refus de privilege (ORA-06550 / PLS-00201, ORA-01031, ORA-00942 ou ORA-41xxx).
VARIABLE rc_rpt REFCURSOR
EXEC COMMERCE_APP.RECHERCHER_CLIENTS('Nom12997', :rc_rpt);
PAUSE Verification refus EXECUTE sur COMMERCE_APP.RECHERCHER_CLIENTS. Entree pour continuer.
PROMPT TEST REPORTING - procedure vulnerable interdite (4.4)
-- Attendu: refus de privilege (ORA-06550 / PLS-00201, ORA-01031, ORA-00942 ou ORA-41xxx).
EXEC COMMERCE_TEST.RECHERCHER_CLIENTS('Nom12997', :rc_rpt);
PAUSE Verification refus EXECUTE sur COMMERCE_TEST.RECHERCHER_CLIENTS. Entree pour continuer.
PROMPT TEST REPORTING - creation objet interdite, dernier test de cette session
-- Attendu: refus de privilege (ORA-01031, ORA-00942 ou ORA-41xxx). Dernier test de session.
CREATE TABLE TEST_ACCES_INTERDIT_RPT (ID NUMBER);
PAUSE Fin. Verifier ORA-01031. Entree pour terminer.
SPOOL OFF
EXIT SUCCESS
