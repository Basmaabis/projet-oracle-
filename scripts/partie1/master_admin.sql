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
VARIABLE suite_admin VARCHAR2(80)
DECLARE u NUMBER; t NUMBER; n NUMBER;
BEGIN
 SELECT COUNT(*) INTO u FROM dba_users WHERE username='COMMERCE_APP';
 SELECT COUNT(*) INTO t FROM dba_tablespaces WHERE tablespace_name='TS_COMMERCE';
 IF u=0 AND t=0 THEN
  SELECT COUNT(*) INTO n FROM v$parameter WHERE name='db_create_file_dest' AND value IS NOT NULL;
  IF n<>1 THEN RAISE_APPLICATION_ERROR(-20033,'OMF requis avant creation'); END IF;
  :suite_admin:='/scripts/scripts/partie1/master_admin_creer.sql';
 ELSIF u=1 AND t=1 THEN
  SELECT COUNT(*) INTO n FROM dba_users WHERE username='COMMERCE_APP'
   AND oracle_maintained='N' AND default_tablespace='TS_COMMERCE' AND temporary_tablespace='TEMP';
  IF n<>1 THEN RAISE_APPLICATION_ERROR(-20031,'Configuration proprietaire non conforme'); END IF;
  SELECT COUNT(*) INTO n FROM dba_tablespaces WHERE tablespace_name='TS_COMMERCE'
   AND contents='PERMANENT' AND status='ONLINE';
  IF n<>1 THEN RAISE_APPLICATION_ERROR(-20032,'Tablespace non conforme'); END IF;
  SELECT COUNT(*) INTO n FROM dba_ts_quotas WHERE username='COMMERCE_APP'
   AND tablespace_name='TS_COMMERCE' AND max_bytes>=1073741824;
  IF n<>1 THEN RAISE_APPLICATION_ERROR(-20033,'Quota dedie insuffisant'); END IF;
  SELECT COUNT(*) INTO n FROM dba_sys_privs WHERE grantee='COMMERCE_APP' AND privilege='CREATE SESSION';
  IF n<>1 THEN RAISE_APPLICATION_ERROR(-20034,'CREATE SESSION absent'); END IF;
  :suite_admin:='/scripts/scripts/partie1/relance_ignore.sql';
 ELSE RAISE_APPLICATION_ERROR(-20035,'Initialisation partielle : aucun changement automatique');
 END IF;
END;
/
COLUMN choix_relance NEW_VALUE CHOIX_RELANCE NOPRINT
SELECT :suite_admin AS choix_relance FROM dual;
@&&CHOIX_RELANCE
UNDEFINE CHOIX_RELANCE
