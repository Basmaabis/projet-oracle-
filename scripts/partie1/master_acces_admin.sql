@/scripts/scripts/charger_secrets.sql
SET ECHO OFF VERIFY OFF DEFINE ON SERVEROUTPUT ON
WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
ALTER SESSION SET CONTAINER=FREEPDB1;
DECLARE
BEGIN
 IF SYS_CONTEXT('USERENV','ISDBA')<>'TRUE' THEN RAISE_APPLICATION_ERROR(-20030,'SYSDBA requis'); END IF;
END;
/
VARIABLE suite_acces VARCHAR2(80)
DECLARE roles_n NUMBER; users_n NUMBER; n NUMBER;
BEGIN
 SELECT COUNT(*) INTO n FROM dba_users WHERE username='COMMERCE_APP' AND default_tablespace='TS_COMMERCE';
 IF n<>1 THEN RAISE_APPLICATION_ERROR(-20037,'Proprietaire dedie requis'); END IF;
 SELECT COUNT(*) INTO roles_n FROM dba_roles WHERE role IN ('ROLE_OPERATEUR','ROLE_REPORTING');
 SELECT COUNT(*) INTO users_n FROM dba_users WHERE username IN ('APP_OPERATEUR','APP_REPORTING');
 IF roles_n=0 AND users_n=0 THEN :suite_acces:='/scripts/scripts/partie1/master_acces_admin_creer.sql';
 ELSIF roles_n=2 AND users_n=2 THEN
  SELECT COUNT(*) INTO n FROM dba_role_privs WHERE grantee IN ('ROLE_OPERATEUR','ROLE_REPORTING');
  IF n<>0 THEN RAISE_APPLICATION_ERROR(-20036,'Roles imbriques inattendus'); END IF;
  SELECT COUNT(*) INTO n FROM dba_sys_privs WHERE grantee IN ('ROLE_OPERATEUR','ROLE_REPORTING');
  IF n<>0 THEN RAISE_APPLICATION_ERROR(-20036,'Privileges systeme inattendus sur les roles'); END IF;
  SELECT COUNT(*) INTO n FROM dba_sys_privs WHERE grantee IN ('APP_OPERATEUR','APP_REPORTING');
  IF n<>2 THEN RAISE_APPLICATION_ERROR(-20036,'Privileges directs des comptes non conformes'); END IF;
  SELECT COUNT(*) INTO n FROM dba_sys_privs WHERE grantee IN ('APP_OPERATEUR','APP_REPORTING') AND privilege='CREATE SESSION';
  IF n<>2 THEN RAISE_APPLICATION_ERROR(-20036,'CREATE SESSION attendu pour les deux comptes'); END IF;
  SELECT COUNT(*) INTO n FROM dba_role_privs WHERE grantee IN ('APP_OPERATEUR','APP_REPORTING');
  IF n<>2 THEN RAISE_APPLICATION_ERROR(-20036,'Roles supplementaires ou manquants'); END IF;
  SELECT COUNT(*) INTO n FROM dba_role_privs WHERE default_role='YES' AND admin_option='NO' AND
   ((grantee='APP_OPERATEUR' AND granted_role='ROLE_OPERATEUR') OR
    (grantee='APP_REPORTING' AND granted_role='ROLE_REPORTING'));
  IF n<>2 THEN RAISE_APPLICATION_ERROR(-20036,'Affectation des roles non conforme'); END IF;
  :suite_acces:='/scripts/scripts/partie1/relance_ignore.sql';
 ELSE RAISE_APPLICATION_ERROR(-20035,'Roles/comptes partiels : arret sans recreation');
 END IF;
END;
/
COLUMN choix_relance NEW_VALUE CHOIX_RELANCE NOPRINT
SELECT :suite_acces AS choix_relance FROM dual;
@&&CHOIX_RELANCE
UNDEFINE CHOIX_RELANCE
