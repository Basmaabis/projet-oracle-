-- Maitre par phase : sessions distinctes, instance isolee ou reprise controlee.
-- Usage : @scripts/master_global.sql PHASE MODE
-- PHASE : ADMIN, DONNEES, ACCES_ADMIN, ACCES_APP, PROCEDURE, TEST_ACCES, INDEX, MAINTENANCE, FINALISATION.
-- MODE : TEST ou COMPLET. Recuperation, mesures et securite : voir EXECUTION.md.
SET ECHO OFF VERIFY OFF DEFINE ON SERVEROUTPUT ON
WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DEFINE GLOBAL_PHASE = '&1'
DEFINE GLOBAL_MODE = '&2'
@/scripts/scripts/charger_secrets.sql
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
 WHEN 'ADMIN' THEN '/scripts/scripts/partie1/master_admin.sql'
 WHEN 'DONNEES' THEN '/scripts/scripts/partie1/master.sql'
 WHEN 'ACCES_ADMIN' THEN '/scripts/scripts/partie1/master_acces_admin.sql'
 WHEN 'ACCES_APP' THEN '/scripts/scripts/partie1/master_acces_app.sql'
 WHEN 'PROCEDURE' THEN '/scripts/scripts/partie4/04_procedure_securisee.sql'
 WHEN 'MAINTENANCE' THEN '/scripts/scripts/partie1/maintenance_admin.sql'
 WHEN 'TEST_ACCES' THEN '/scripts/scripts/tests/relance_test_acces.sql'
 WHEN 'INDEX' THEN '/scripts/scripts/partie1/12_index_retenu.sql'
 WHEN 'FINALISATION' THEN '/scripts/scripts/partie1/master_finalisation_admin.sql'
 END AS script_phase FROM dual;
@&&SCRIPT_PHASE &&GLOBAL_MODE
SET DEFINE ON
UNDEFINE GLOBAL_PHASE GLOBAL_MODE CONFIRMATION SCRIPT_PHASE
PROMPT PHASE_TERMINEE - poursuivre selon EXECUTION.md
