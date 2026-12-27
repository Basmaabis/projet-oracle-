@@00_garde_app.sql
SET DEFINE ON SERVEROUTPUT ON
DECLARE
  v_mode VARCHAR2(20) := UPPER('&&RUN_MODE');
  n NUMBER;
  v_commandes NUMBER;
  v_lignes NUMBER;
  PROCEDURE verifier(t VARCHAR2,attendu NUMBER) IS
  BEGIN
    EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM '||t INTO n;
    IF n<>attendu THEN RAISE_APPLICATION_ERROR(-20013,'Volume incorrect '||t); END IF;
    DBMS_OUTPUT.PUT_LINE('PASS VOLUME '||t||'='||n);
  END;
BEGIN
  IF v_mode='TEST' THEN v_commandes:=100000;
  ELSIF v_mode='COMPLET' THEN v_commandes:=200000;
  ELSE RAISE_APPLICATION_ERROR(-20001,'Mode invalide'); END IF;
  verifier('CLIENTS',20000);
  verifier('CATEGORIES',30);
  verifier('PRODUITS',5000);
  verifier('COMMANDES',v_commandes);
  SELECT COUNT(*) INTO v_lignes FROM lignes_commande;
  IF v_lignes<3*v_commandes THEN RAISE_APPLICATION_ERROR(-20014,'Nombre de lignes insuffisant'); END IF;
  SELECT COUNT(*) INTO n FROM user_constraints WHERE table_name IN
    ('CLIENTS','CATEGORIES','PRODUITS','COMMANDES','LIGNES_COMMANDE','COMMERCE_PROJECT_MARKER');
  IF n<>34 THEN RAISE_APPLICATION_ERROR(-20015,'34 contraintes attendues'); END IF;
  SELECT COUNT(*) INTO n FROM user_constraints WHERE table_name IN
    ('CLIENTS','CATEGORIES','PRODUITS','COMMANDES','LIGNES_COMMANDE','COMMERCE_PROJECT_MARKER')
    AND (status<>'ENABLED' OR validated<>'VALIDATED');
  IF n<>0 THEN RAISE_APPLICATION_ERROR(-20016,'Contraintes non validees'); END IF;
  DBMS_OUTPUT.PUT_LINE('PASS VALIDATION '||v_mode||' LIGNES='||v_lignes);
END;
/
