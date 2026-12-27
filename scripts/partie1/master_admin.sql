-- Initialisation exclusivement dans une nouvelle instance Oracle isolée.
-- Session SYSDBA, aucun script applicatif exécuté ici.
SET ECHO OFF VERIFY OFF DEFINE ON
WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
ALTER SESSION SET CONTAINER=FREEPDB1;
SHOW CON_NAME
SET SERVEROUTPUT ON
DECLARE
  n NUMBER;
  v_omf VARCHAR2(4000);
BEGIN
  IF SYS_CONTEXT('USERENV','ISDBA')<>'TRUE' THEN
    RAISE_APPLICATION_ERROR(-20030,'SYSDBA requis');
  END IF;
  SELECT COUNT(*) INTO n FROM dba_users WHERE username LIKE 'COMMERCE%';
  IF n<>0 THEN RAISE_APPLICATION_ERROR(-20031,'Proprietaire COMMERCE existant, aucun changement'); END IF;
  SELECT COUNT(*) INTO n FROM dba_tablespaces WHERE tablespace_name='TS_COMMERCE';
  IF n<>0 THEN RAISE_APPLICATION_ERROR(-20032,'Tablespace existant, aucun changement'); END IF;
  SELECT value INTO v_omf FROM v$parameter WHERE name='db_create_file_dest';
  IF v_omf IS NULL THEN RAISE_APPLICATION_ERROR(-20033,'Configurer OMF dans la nouvelle instance avant initialisation'); END IF;
END;
/
-- Saisir un secret sans guillemet double ni esperluette.
ACCEPT p_initial_pwd CHAR PROMPT 'Secret initial COMMERCE_APP : ' HIDE
CREATE TABLESPACE ts_commerce DATAFILE SIZE 128M AUTOEXTEND ON NEXT 64M MAXSIZE 1024M;
CREATE USER commerce_app IDENTIFIED BY "&&p_initial_pwd"
  DEFAULT TABLESPACE ts_commerce TEMPORARY TABLESPACE temp QUOTA 1024M ON ts_commerce;
UNDEFINE p_initial_pwd
GRANT CREATE SESSION, CREATE TABLE TO commerce_app;
PROMPT INITIALISATION_ADMIN_TERMINEE
PROMPT Ouvrir une session COMMERCE_APP distincte avant master.sql.
