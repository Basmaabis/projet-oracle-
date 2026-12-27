-- Session COMMERCE_APP, utilisation @master.sql TEST ou COMPLET.
SET ECHO OFF VERIFY OFF DEFINE ON SERVEROUTPUT ON
WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DEFINE RUN_MODE = '&1'
@@00_garde_app.sql
SET DEFINE ON
DECLARE
  v_mode VARCHAR2(20) := UPPER('&&RUN_MODE');
  n NUMBER;
BEGIN
  IF v_mode IS NULL OR v_mode NOT IN ('TEST','COMPLET') THEN
    RAISE_APPLICATION_ERROR(-20001,'Mode attendu TEST ou COMPLET');
  END IF;
  FOR t IN (SELECT table_name FROM user_tables WHERE table_name IN
    ('CLIENTS','CATEGORIES','PRODUITS','COMMANDES','LIGNES_COMMANDE')) LOOP
    EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM '||t.table_name INTO n;
    IF n<>0 THEN
      RAISE_APPLICATION_ERROR(-20002,'Schema non vide, aucune reconstruction automatique');
    END IF;
  END LOOP;
  DBMS_OUTPUT.PUT_LINE('MODE_VERIFIE='||v_mode);
END;
/
@@00_environnement.sql
@@01_schema.sql
SET DEFINE ON
@@02_chargement_v2.sql
@@13_validation_v2.sql
@@04_verification_donnees.sql
@@test_distributions.sql
@@05_tests_negatifs.sql
@@13_validation_v2.sql
-- Index composite final : phase INDEX du maitre global, apres baseline et experiences.
BEGIN
  DBMS_STATS.GATHER_SCHEMA_STATS(USER);
END;
/
@@10_stockage.sql
SET DEFINE ON
PROMPT MASTER_APPLICATIF_TERMINE
UNDEFINE RUN_MODE

