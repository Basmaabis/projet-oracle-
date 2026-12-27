-- Partie 4 : securite. A lancer en SYSDBA, apres le schema, les donnees et les acces.
--   sqlplus / as sysdba @05_securite.sql
-- Verrouille COMMERCE_APP a la fin : a executer en dernier.
SET ECHO OFF VERIFY OFF DEFINE ON SERVEROUTPUT ON FEEDBACK ON
SET LINESIZE 200 PAGESIZE 100 LONG 4000
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
ACCEPT p_operateur_pwd CHAR PROMPT 'Mot de passe APP_OPERATEUR : ' HIDE
ACCEPT p_reporting_pwd CHAR PROMPT 'Mot de passe APP_REPORTING : ' HIDE
SPOOL /scripts/logs/05_securite.log
ALTER SESSION SET CONTAINER=FREEPDB1;

PROMPT === 4.1 Profil et complexite ===
CREATE OR REPLACE FUNCTION SYS.COMMERCE_VERIFY_PASSWORD(
  username VARCHAR2, password VARCHAR2, old_password VARCHAR2) RETURN BOOLEAN IS
BEGIN
  IF LENGTH(password)<12 OR NOT REGEXP_LIKE(password,'[A-Z]','c')
     OR NOT REGEXP_LIKE(password,'[a-z]','c') OR NOT REGEXP_LIKE(password,'[0-9]')
     OR NOT REGEXP_LIKE(password,'[^A-Za-z0-9]') THEN
    RAISE_APPLICATION_ERROR(-20061,'12 caracteres, majuscule, minuscule, chiffre, symbole');
  END IF;
  IF INSTR(LOWER(password),LOWER(username))>0 THEN
    RAISE_APPLICATION_ERROR(-20062,'Le mot de passe contient le nom du compte');
  END IF;
  IF old_password IS NOT NULL AND password=old_password THEN
    RAISE_APPLICATION_ERROR(-20063,'Le mot de passe doit changer');
  END IF;
  RETURN TRUE;
END;
/
DECLARE n NUMBER;
BEGIN
  SELECT COUNT(*) INTO n FROM dba_profiles WHERE profile='PROFIL_APPLI';
  IF n=0 THEN
    EXECUTE IMMEDIATE 'CREATE PROFILE PROFIL_APPLI LIMIT FAILED_LOGIN_ATTEMPTS 5';
  END IF;
END;
/
ALTER PROFILE PROFIL_APPLI LIMIT FAILED_LOGIN_ATTEMPTS 5 PASSWORD_LOCK_TIME 1/96
  PASSWORD_LIFE_TIME 90 PASSWORD_GRACE_TIME 7
  PASSWORD_VERIFY_FUNCTION COMMERCE_VERIFY_PASSWORD;
ALTER USER app_operateur PROFILE PROFIL_APPLI;
ALTER USER app_reporting PROFILE PROFIL_APPLI ACCOUNT UNLOCK;

PROMPT === 4.2 Politiques d audit ===
DECLARE
  PROCEDURE creer(p_nom VARCHAR2, p_actions VARCHAR2) IS n NUMBER;
  BEGIN
    SELECT COUNT(*) INTO n FROM audit_unified_policies WHERE policy_name=p_nom;
    IF n=0 THEN EXECUTE IMMEDIATE 'CREATE AUDIT POLICY '||p_nom||' ACTIONS '||p_actions; END IF;
  END;
BEGIN
  creer('SEC_DELETE','DELETE ON COMMERCE_APP.COMMANDES, DELETE ON COMMERCE_APP.LIGNES_COMMANDE');
  creer('SEC_PRIX','UPDATE ON COMMERCE_APP.PRODUITS');
  creer('SEC_LOGON_FAIL','LOGON');
END;
/
AUDIT POLICY SEC_DELETE;
AUDIT POLICY SEC_PRIX;
AUDIT POLICY SEC_LOGON_FAIL WHENEVER NOT SUCCESSFUL;

PROMPT === 4.4 Injection SQL : version corrigee et version vulnerable ===
CREATE OR REPLACE PROCEDURE commerce_app.rechercher_clients(
  p_nom IN VARCHAR2, p_resultat OUT SYS_REFCURSOR) AUTHID DEFINER AS
BEGIN
  OPEN p_resultat FOR 'SELECT id_client, nom FROM clients WHERE nom = :nom' USING p_nom;
END;
/
-- Version vulnerable, isolee dans COMMERCE_TEST, sans aucun GRANT.
DECLARE n NUMBER;
BEGIN
  SELECT COUNT(*) INTO n FROM dba_users WHERE username='COMMERCE_TEST';
  IF n=0 THEN
    EXECUTE IMMEDIATE 'CREATE USER commerce_test NO AUTHENTICATION '||
      'DEFAULT TABLESPACE TS_COMMERCE QUOTA 100M ON TS_COMMERCE';
  END IF;
  SELECT COUNT(*) INTO n FROM dba_tables WHERE owner='COMMERCE_TEST' AND table_name='CLIENTS';
  IF n=0 THEN
    EXECUTE IMMEDIATE 'CREATE TABLE commerce_test.clients AS '||
      'SELECT id_client, nom FROM commerce_app.clients';
  END IF;
END;
/
CREATE OR REPLACE PROCEDURE commerce_test.rechercher_clients(
  p_nom IN VARCHAR2, p_resultat OUT SYS_REFCURSOR) AUTHID DEFINER AS
BEGIN
  OPEN p_resultat FOR 'SELECT id_client, nom FROM commerce_test.clients WHERE nom = ''' || p_nom || '''';
END;
/
GRANT EXECUTE ON commerce_app.rechercher_clients TO role_operateur;

DECLARE
  r SYS_REFCURSOR; v_id NUMBER; v_nom VARCHAR2(4000); v_test VARCHAR2(4000);
  v_total NUMBER; n NUMBER;
  PROCEDURE compter(p_libelle VARCHAR2) IS
  BEGIN
    n:=0;
    LOOP FETCH r INTO v_id,v_nom; EXIT WHEN r%NOTFOUND; n:=n+1; END LOOP;
    CLOSE r;
    DBMS_OUTPUT.PUT_LINE(p_libelle||' = '||n);
  END;
BEGIN
  SELECT COUNT(*), MIN(nom) INTO v_total, v_test FROM commerce_test.clients;
  DBMS_OUTPUT.PUT_LINE('CLIENTS_TOTAL = '||v_total);
  commerce_test.rechercher_clients(v_test,r); compter('VULNERABLE_NOM');
  commerce_test.rechercher_clients('x'' OR ''1''=''1',r); compter('VULNERABLE_INJECTION');
  IF n<>v_total THEN RAISE_APPLICATION_ERROR(-20071,'Injection non demontree'); END IF;
  commerce_app.rechercher_clients(v_test,r); compter('CORRIGEE_NOM');
  commerce_app.rechercher_clients('x'' OR ''1''=''1',r); compter('CORRIGEE_INJECTION');
  IF n<>0 THEN RAISE_APPLICATION_ERROR(-20072,'Version corrigee vulnerable'); END IF;
END;
/

PROMPT === Tests d audit sans modification de donnees ===
DELETE FROM commerce_app.lignes_commande WHERE 1=0;
UPDATE commerce_app.produits SET prix_courant=prix_courant+1 WHERE id_produit=1;
ROLLBACK;

WHENEVER SQLERROR CONTINUE NONE
PROMPT === 4.3 et 4.4 : APP_REPORTING, CLIENTS refuse (ORA-00942 ou ORA-41900) ===
CONNECT app_reporting/"&&p_reporting_pwd"@//localhost:1521/FREEPDB1
SELECT COUNT(*) FROM commerce_app.clients;
PROMPT === APP_OPERATEUR : appel de la version corrigee autorise ===
CONNECT app_operateur/"&&p_operateur_pwd"@//localhost:1521/FREEPDB1
VARIABLE rc REFCURSOR
EXEC commerce_app.rechercher_clients('x'' OR ''1''=''1', :rc)
PRINT rc

PROMPT === 4.1 Verrouillage : 5 x ORA-01017 puis ORA-28000 ===
CONNECT app_reporting/"faux_1"@//localhost:1521/FREEPDB1
CONNECT app_reporting/"faux_2"@//localhost:1521/FREEPDB1
CONNECT app_reporting/"faux_3"@//localhost:1521/FREEPDB1
CONNECT app_reporting/"faux_4"@//localhost:1521/FREEPDB1
CONNECT app_reporting/"faux_5"@//localhost:1521/FREEPDB1
CONNECT app_reporting/"faux_6"@//localhost:1521/FREEPDB1

CONNECT / AS SYSDBA
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
ALTER SESSION SET CONTAINER=FREEPDB1;
SELECT username, account_status FROM dba_users WHERE username='APP_REPORTING';
ALTER USER app_reporting ACCOUNT UNLOCK;

PROMPT === 4.2 Traces des 10 dernieres minutes ===
SELECT dbusername, event_timestamp, userhost, action_name, object_name,
       return_code, sql_text
FROM unified_audit_trail
WHERE event_timestamp_utc >= SYS_EXTRACT_UTC(SYSTIMESTAMP) - INTERVAL '10' MINUTE
  AND REGEXP_LIKE(unified_audit_policies,'SEC_(DELETE|PRIX|LOGON_FAIL)')
ORDER BY event_timestamp;

PROMPT === 4.1 Proprietaire verrouille, PUBLIC et comptes ouverts ===
ALTER USER commerce_app ACCOUNT LOCK;
SELECT username, account_status, profile FROM dba_users
WHERE username IN ('COMMERCE_APP','APP_OPERATEUR','APP_REPORTING');
SELECT owner, table_name, privilege FROM dba_tab_privs
WHERE grantee='PUBLIC' AND owner LIKE 'COMMERCE%';
SELECT username, oracle_maintained FROM dba_users
WHERE account_status='OPEN' ORDER BY oracle_maintained, username;

UNDEFINE p_operateur_pwd
UNDEFINE p_reporting_pwd
SPOOL OFF
EXIT SUCCESS
