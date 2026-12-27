SET ECHO ON
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SELECT USER AS utilisateur, SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
DECLARE
  r SYS_REFCURSOR;
  v_id NUMBER;
  v_nom VARCHAR2(4000);
  n NUMBER := 0;
BEGIN
  IF USER <> 'APP_OPERATEUR' OR SYS_CONTEXT('USERENV','CON_NAME') <> 'FREEPDB1' THEN
    RAISE_APPLICATION_ERROR(-20001, 'Contexte de connexion incorrect');
  END IF;
  commerce_app.rechercher_clients('Nom12997', r);
  LOOP
    FETCH r INTO v_id, v_nom;
    EXIT WHEN r%NOTFOUND;
    n := n + 1;
  END LOOP;
  CLOSE r;
  DBMS_OUTPUT.PUT_LINE('SECURISEE PASS lignes=' || n);
END;
/
DECLARE
  r SYS_REFCURSOR;
  refus BOOLEAN := FALSE;
BEGIN
  BEGIN
    EXECUTE IMMEDIATE 'BEGIN commerce_test.rechercher_clients(:p, :r); END;'
      USING IN 'Nom12997', OUT r;
    CLOSE r;
  EXCEPTION
    WHEN OTHERS THEN
      DBMS_OUTPUT.PUT_LINE('MESSAGE REEL ' || SQLERRM);
      IF SQLCODE IN (-6550, -1031, -942) THEN
        refus := TRUE;
      ELSE
        RAISE;
      END IF;
  END;
  IF NOT refus THEN
    RAISE_APPLICATION_ERROR(-20002, 'VULNERABLE FAIL appel autorise');
  END IF;
  DBMS_OUTPUT.PUT_LINE('VULNERABLE REFUSEE - qualifier le message de privilege ou de visibilite');
END;
/
ROLLBACK;
EXIT SUCCESS
