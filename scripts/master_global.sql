-- Maitre par phase : sessions distinctes, nouvelle instance isolee uniquement.
-- Usage : @scripts/master_global.sql PHASE MODE
-- PHASE : ADMIN, DONNEES, ACCES_ADMIN, ACCES_APP, TEST_ACCES, INDEX, FINALISATION.
-- MODE : TEST ou COMPLET. Recuperation, mesures et securite : voir EXECUTION.md.
SET ECHO OFF VERIFY OFF DEFINE ON SERVEROUTPUT ON
WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DEFINE GLOBAL_PHASE = '&1'
DEFINE GLOBAL_MODE = '&2'
@@charger_secrets.sql
DECLARE
BEGIN
  IF '&&CONFIRMATION'<>'INSTANCE_ISOLEE' THEN
    RAISE_APPLICATION_ERROR(-20080,'Instance isolee non confirmee');
  END IF;
  IF UPPER('&&GLOBAL_PHASE') NOT IN
     ('ADMIN','DONNEES','ACCES_ADMIN','ACCES_APP','TEST_ACCES','INDEX','PROCEDURE','MAINTENANCE','FINALISATION')
     OR UPPER('&&GLOBAL_MODE') NOT IN ('TEST','COMPLET') THEN
    RAISE_APPLICATION_ERROR(-20081,'Phase ou mode invalide');
  END IF;
END;
/
COLUMN script_phase NEW_VALUE SCRIPT_PHASE NOPRINT
SELECT CASE UPPER('&&GLOBAL_PHASE')
 WHEN 'ADMIN' THEN 'partie1/master_admin.sql'
 WHEN 'DONNEES' THEN 'partie1/master.sql'
 WHEN 'ACCES_ADMIN' THEN 'partie1/master_acces_admin.sql'
 WHEN 'ACCES_APP' THEN 'partie1/master_acces_app.sql'
 WHEN 'PROCEDURE' THEN 'partie4/04_procedure_securisee.sql'
 WHEN 'MAINTENANCE' THEN 'partie1/maintenance_admin.sql'
 WHEN 'TEST_ACCES' THEN 'tests/test_acces.sql'
 WHEN 'INDEX' THEN 'partie1/12_index_retenu.sql'
 WHEN 'FINALISATION' THEN 'partie1/master_finalisation_admin.sql'
 END AS script_phase FROM dual;
@@&&SCRIPT_PHASE &&GLOBAL_MODE
SET DEFINE ON
UNDEFINE GLOBAL_PHASE GLOBAL_MODE CONFIRMATION SCRIPT_PHASE
PROMPT PHASE_TERMINEE - poursuivre selon EXECUTION.md
