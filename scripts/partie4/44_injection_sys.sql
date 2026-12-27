WHENEVER SQLERROR EXIT FAILURE;
SET ECHO OFF;
SET VERIFY OFF;
SET SERVEROUTPUT ON
ALTER SESSION SET CONTAINER = FREEPDB1;
SHOW CON_NAME;
VARIABLE sec_normal VARCHAR2(100);
VARIABLE sec_injection VARCHAR2(100);
VARIABLE vuln_normal VARCHAR2(100);
VARIABLE vuln_injection VARCHAR2(100);
DECLARE
  r SYS_REFCURSOR;
  v_id NUMBER;
  v_nom VARCHAR2(4000);
  n NUMBER;
BEGIN
  IF SYS_CONTEXT('USERENV','CON_NAME') <> 'FREEPDB1' THEN RAISE_APPLICATION_ERROR(-20001,'PDB incorrecte'); END IF;
  n := 0;
  commerce_app.rechercher_clients('Nom12997',r);
  LOOP
    FETCH r INTO v_id,v_nom;
    EXIT WHEN r%NOTFOUND;
    n := n+1;
  END LOOP;
  CLOSE r;
  DBMS_OUTPUT.PUT_LINE('SECURISEE_NORMAL='||n);
  :sec_normal := TO_CHAR(n);
  n := 0;
  commerce_app.rechercher_clients('x'' OR ''1''=''1',r);
  LOOP
    FETCH r INTO v_id,v_nom;
    EXIT WHEN r%NOTFOUND;
    n := n+1;
  END LOOP;
  CLOSE r;
  DBMS_OUTPUT.PUT_LINE('SECURISEE_INJECTION='||n);
  :sec_injection := TO_CHAR(n);
  n := 0;
  commerce_test.rechercher_clients('Nom12997',r);
  LOOP
    FETCH r INTO v_id,v_nom;
    EXIT WHEN r%NOTFOUND;
    n := n+1;
  END LOOP;
  CLOSE r;
  DBMS_OUTPUT.PUT_LINE('VULNERABLE_NORMAL='||n);
  :vuln_normal := TO_CHAR(n);
  n := 0;
  commerce_test.rechercher_clients('x'' OR ''1''=''1',r);
  LOOP
    FETCH r INTO v_id,v_nom;
    EXIT WHEN r%NOTFOUND;
    n := n+1;
  END LOOP;
  CLOSE r;
  DBMS_OUTPUT.PUT_LINE('VULNERABLE_INJECTION='||n);
  :vuln_injection := TO_CHAR(n);
END;
/
PRINT sec_normal;
PRINT sec_injection;
PRINT vuln_normal;
PRINT vuln_injection;
EXIT SUCCESS;
