-- COMMERCE_APP : @master.sql COMPLET (ou TEST pour un essai distinct).
SET ECHO OFF VERIFY OFF DEFINE ON SERVEROUTPUT ON
WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DEFINE RUN_MODE = '&1'
@@00_garde_app.sql
SET DEFINE ON
VARIABLE chemin_chargement VARCHAR2(200)
DECLARE
 v_mode VARCHAR2(20):=UPPER('&&RUN_MODE'); n NUMBER; total_n NUMBER:=0;
 tables_n NUMBER; commandes_n NUMBER; lignes_n NUMBER; mauvais NUMBER:=0;
 PROCEDURE compter(t VARCHAR2,attendu NUMBER) IS
 BEGIN
  EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM '||t INTO n;
  total_n:=total_n+n;
  IF n<>attendu THEN mauvais:=mauvais+1; END IF;
 END;
BEGIN
 IF v_mode NOT IN ('TEST','COMPLET') OR v_mode IS NULL THEN
  RAISE_APPLICATION_ERROR(-20001,'Mode attendu TEST ou COMPLET');
 END IF;
 SELECT COUNT(*) INTO tables_n FROM user_tables WHERE table_name IN
 ('CLIENTS','CATEGORIES','PRODUITS','COMMANDES','LIGNES_COMMANDE');
 IF tables_n=0 THEN
  :chemin_chargement:='/scripts/scripts/partie1/master_charger.sql';
 ELSIF tables_n<>5 THEN
  RAISE_APPLICATION_ERROR(-20002,'Schema partiel : aucun rechargement automatique');
 ELSE
  commandes_n:=CASE WHEN v_mode='COMPLET' THEN 200000 ELSE 100000 END;
  compter('CLIENTS',20000); compter('CATEGORIES',30); compter('PRODUITS',5000);
  compter('COMMANDES',commandes_n);
  EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM lignes_commande' INTO lignes_n;
  total_n:=total_n+lignes_n;
  IF total_n=0 THEN
   :chemin_chargement:='/scripts/scripts/partie1/master_charger.sql';
  ELSE
   IF mauvais<>0 OR lignes_n<3*commandes_n THEN
    RAISE_APPLICATION_ERROR(-20003,'Jeu peuple incomplet : intervention explicite requise');
   END IF;
   SELECT COUNT(*) INTO n FROM user_constraints WHERE table_name IN
    ('CLIENTS','CATEGORIES','PRODUITS','COMMANDES','LIGNES_COMMANDE','COMMERCE_PROJECT_MARKER')
    AND status='ENABLED' AND validated='VALIDATED';
   IF n<>34 THEN RAISE_APPLICATION_ERROR(-20004,'34 contraintes ENABLED VALIDATED requises'); END IF;
   :chemin_chargement:='/scripts/scripts/partie1/master_verifier.sql';
  END IF;
 END IF;
END;
/
COLUMN fichier_charge NEW_VALUE FICHIER_CHARGE NOPRINT
SELECT :chemin_chargement AS fichier_charge FROM dual;
@&&FICHIER_CHARGE
-- Composite uniquement apres baseline et experiences : phase INDEX.
@@10_stockage.sql
UNDEFINE RUN_MODE FICHIER_CHARGE
PROMPT MASTER_APPLICATIF_TERMINE
