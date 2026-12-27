-- SYSDBA, nouvelle instance uniquement, aucune connexion applicative.
SET ECHO OFF VERIFY OFF DEFINE ON
WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
ALTER SESSION SET CONTAINER=FREEPDB1;
DECLARE n NUMBER;
BEGIN
  IF SYS_CONTEXT('USERENV','ISDBA')<>'TRUE' THEN RAISE_APPLICATION_ERROR(-20030,'SYSDBA requis'); END IF;
  SELECT COUNT(*) INTO n FROM dba_roles WHERE role IN ('ROLE_OPERATEUR','ROLE_REPORTING');
  IF n<>0 THEN RAISE_APPLICATION_ERROR(-20035,'Role existant, arret sans changement'); END IF;
  SELECT COUNT(*) INTO n FROM dba_users WHERE username IN ('APP_OPERATEUR','APP_REPORTING');
  IF n<>0 THEN RAISE_APPLICATION_ERROR(-20036,'Compte existant, arret sans changement'); END IF;
  SELECT COUNT(*) INTO n FROM dba_users WHERE username='COMMERCE_APP' AND default_tablespace='TS_COMMERCE';
  IF n<>1 THEN RAISE_APPLICATION_ERROR(-20037,'Proprietaire dedie attendu'); END IF;
END;
/
ACCEPT p_operateur_pwd CHAR PROMPT 'Secret APP_OPERATEUR : ' HIDE
ACCEPT p_reporting_pwd CHAR PROMPT 'Secret APP_REPORTING : ' HIDE
CREATE ROLE role_operateur;
CREATE ROLE role_reporting;
CREATE USER app_operateur IDENTIFIED BY "&&p_operateur_pwd";
CREATE USER app_reporting IDENTIFIED BY "&&p_reporting_pwd";
UNDEFINE p_operateur_pwd p_reporting_pwd
GRANT CREATE SESSION TO app_operateur;
GRANT CREATE SESSION TO app_reporting;
GRANT role_operateur TO app_operateur;
GRANT role_reporting TO app_reporting;
GRANT CREATE VIEW TO commerce_app;
PROMPT Fermer cette phase puis ouvrir la session applicative pour master_acces_app.sql.
