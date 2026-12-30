SET ECHO OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
PROMPT TESTS NEGATIFS, TOUTES LES MUTATIONS SONT ANNULEES
DECLARE
  v_code PLS_INTEGER;
  v_msg VARCHAR2(4000);
BEGIN
  SAVEPOINT sp_case_01;
  BEGIN
    EXECUTE IMMEDIATE q'~UPDATE CLIENTS SET EMAIL=(SELECT EMAIL FROM CLIENTS WHERE ID_CLIENT=1) WHERE ID_CLIENT=2~';
    v_code:=0; v_msg:='No ORA error raised';
  EXCEPTION WHEN OTHERS THEN
    v_code:=SQLCODE; v_msg:=SQLERRM;
  END;
  ROLLBACK TO sp_case_01;
  IF v_code=-1 THEN
    DBMS_OUTPUT.PUT_LINE('PASS | Email client duplique | code='||v_code||' | '||v_msg);
  ELSE
    DBMS_OUTPUT.PUT_LINE('FAIL | Email client duplique | expected=-1 | actual='||v_code||' | '||v_msg);
  END IF;
END;
/
DECLARE
  v_code PLS_INTEGER;
  v_msg VARCHAR2(4000);
BEGIN
  SAVEPOINT sp_case_02;
  BEGIN
    EXECUTE IMMEDIATE q'~INSERT INTO LIGNES_COMMANDE (ID_COMMANDE,ID_PRODUIT,QUANTITE,PRIX_UNITAIRE) SELECT ID_COMMANDE,ID_PRODUIT,QUANTITE,PRIX_UNITAIRE FROM LIGNES_COMMANDE WHERE ROWNUM=1~';
    v_code:=0; v_msg:='No ORA error raised';
  EXCEPTION WHEN OTHERS THEN
    v_code:=SQLCODE; v_msg:=SQLERRM;
  END;
  ROLLBACK TO sp_case_02;
  IF v_code=-1 THEN
    DBMS_OUTPUT.PUT_LINE('PASS | Produit duplique dans commande | code='||v_code||' | '||v_msg);
  ELSE
    DBMS_OUTPUT.PUT_LINE('FAIL | Produit duplique dans commande | expected=-1 | actual='||v_code||' | '||v_msg);
  END IF;
END;
/
DECLARE
  v_code PLS_INTEGER;
  v_msg VARCHAR2(4000);
BEGIN
  SAVEPOINT sp_case_03;
  BEGIN
    EXECUTE IMMEDIATE q'~UPDATE LIGNES_COMMANDE SET QUANTITE=0 WHERE ROWNUM=1~';
    v_code:=0; v_msg:='No ORA error raised';
  EXCEPTION WHEN OTHERS THEN
    v_code:=SQLCODE; v_msg:=SQLERRM;
  END;
  ROLLBACK TO sp_case_03;
  IF v_code=-2290 THEN
    DBMS_OUTPUT.PUT_LINE('PASS | Quantite zero | code='||v_code||' | '||v_msg);
  ELSE
    DBMS_OUTPUT.PUT_LINE('FAIL | Quantite zero | expected=-2290 | actual='||v_code||' | '||v_msg);
  END IF;
END;
/
DECLARE
  v_code PLS_INTEGER;
  v_msg VARCHAR2(4000);
BEGIN
  SAVEPOINT sp_case_04;
  BEGIN
    EXECUTE IMMEDIATE q'~UPDATE LIGNES_COMMANDE SET QUANTITE=-1 WHERE ROWNUM=1~';
    v_code:=0; v_msg:='No ORA error raised';
  EXCEPTION WHEN OTHERS THEN
    v_code:=SQLCODE; v_msg:=SQLERRM;
  END;
  ROLLBACK TO sp_case_04;
  IF v_code=-2290 THEN
    DBMS_OUTPUT.PUT_LINE('PASS | Quantite negative | code='||v_code||' | '||v_msg);
  ELSE
    DBMS_OUTPUT.PUT_LINE('FAIL | Quantite negative | expected=-2290 | actual='||v_code||' | '||v_msg);
  END IF;
END;
/
DECLARE
  v_code PLS_INTEGER;
  v_msg VARCHAR2(4000);
BEGIN
  SAVEPOINT sp_case_05;
  BEGIN
    EXECUTE IMMEDIATE q'~UPDATE LIGNES_COMMANDE SET QUANTITE=1.5 WHERE ROWNUM=1~';
    v_code:=0; v_msg:='No ORA error raised';
  EXCEPTION WHEN OTHERS THEN
    v_code:=SQLCODE; v_msg:=SQLERRM;
  END;
  ROLLBACK TO sp_case_05;
  IF v_code=-2290 THEN
    DBMS_OUTPUT.PUT_LINE('PASS | Quantite non entiere | code='||v_code||' | '||v_msg);
  ELSE
    DBMS_OUTPUT.PUT_LINE('FAIL | Quantite non entiere | expected=-2290 | actual='||v_code||' | '||v_msg);
  END IF;
END;
/
DECLARE
  v_code PLS_INTEGER;
  v_msg VARCHAR2(4000);
BEGIN
  SAVEPOINT sp_case_06;
  BEGIN
    EXECUTE IMMEDIATE q'~UPDATE PRODUITS SET PRIX_COURANT=0 WHERE ID_PRODUIT=1~';
    v_code:=0; v_msg:='No ORA error raised';
  EXCEPTION WHEN OTHERS THEN
    v_code:=SQLCODE; v_msg:=SQLERRM;
  END;
  ROLLBACK TO sp_case_06;
  IF v_code=-2290 THEN
    DBMS_OUTPUT.PUT_LINE('PASS | Prix produit zero | code='||v_code||' | '||v_msg);
  ELSE
    DBMS_OUTPUT.PUT_LINE('FAIL | Prix produit zero | expected=-2290 | actual='||v_code||' | '||v_msg);
  END IF;
END;
/
DECLARE
  v_code PLS_INTEGER;
  v_msg VARCHAR2(4000);
BEGIN
  SAVEPOINT sp_case_07;
  BEGIN
    EXECUTE IMMEDIATE q'~UPDATE PRODUITS SET PRIX_COURANT=-1 WHERE ID_PRODUIT=1~';
    v_code:=0; v_msg:='No ORA error raised';
  EXCEPTION WHEN OTHERS THEN
    v_code:=SQLCODE; v_msg:=SQLERRM;
  END;
  ROLLBACK TO sp_case_07;
  IF v_code=-2290 THEN
    DBMS_OUTPUT.PUT_LINE('PASS | Prix produit negatif | code='||v_code||' | '||v_msg);
  ELSE
    DBMS_OUTPUT.PUT_LINE('FAIL | Prix produit negatif | expected=-2290 | actual='||v_code||' | '||v_msg);
  END IF;
END;
/
DECLARE
  v_code PLS_INTEGER;
  v_msg VARCHAR2(4000);
BEGIN
  SAVEPOINT sp_case_08;
  BEGIN
    EXECUTE IMMEDIATE q'~UPDATE LIGNES_COMMANDE SET PRIX_UNITAIRE=0 WHERE ROWNUM=1~';
    v_code:=0; v_msg:='No ORA error raised';
  EXCEPTION WHEN OTHERS THEN
    v_code:=SQLCODE; v_msg:=SQLERRM;
  END;
  ROLLBACK TO sp_case_08;
  IF v_code=-2290 THEN
    DBMS_OUTPUT.PUT_LINE('PASS | Prix unitaire ligne zero | code='||v_code||' | '||v_msg);
  ELSE
    DBMS_OUTPUT.PUT_LINE('FAIL | Prix unitaire ligne zero | expected=-2290 | actual='||v_code||' | '||v_msg);
  END IF;
END;
/
DECLARE
  v_code PLS_INTEGER;
  v_msg VARCHAR2(4000);
BEGIN
  SAVEPOINT sp_case_09;
  BEGIN
    EXECUTE IMMEDIATE q'~UPDATE LIGNES_COMMANDE SET PRIX_UNITAIRE=-1 WHERE ROWNUM=1~';
    v_code:=0; v_msg:='No ORA error raised';
  EXCEPTION WHEN OTHERS THEN
    v_code:=SQLCODE; v_msg:=SQLERRM;
  END;
  ROLLBACK TO sp_case_09;
  IF v_code=-2290 THEN
    DBMS_OUTPUT.PUT_LINE('PASS | Prix unitaire ligne negatif | code='||v_code||' | '||v_msg);
  ELSE
    DBMS_OUTPUT.PUT_LINE('FAIL | Prix unitaire ligne negatif | expected=-2290 | actual='||v_code||' | '||v_msg);
  END IF;
END;
/
DECLARE
  v_code PLS_INTEGER;
  v_msg VARCHAR2(4000);
BEGIN
  SAVEPOINT sp_case_10;
  BEGIN
    EXECUTE IMMEDIATE q'~INSERT INTO COMMANDES (ID_COMMANDE,ID_CLIENT,DATE_COMMANDE,STATUT) VALUES (999999999,1,NULL,'PAYEE')~';
    v_code:=0; v_msg:='No ORA error raised';
  EXCEPTION WHEN OTHERS THEN
    v_code:=SQLCODE; v_msg:=SQLERRM;
  END;
  ROLLBACK TO sp_case_10;
  IF v_code=-1400 THEN
    DBMS_OUTPUT.PUT_LINE('PASS | Date commande NULL | code='||v_code||' | '||v_msg);
  ELSE
    DBMS_OUTPUT.PUT_LINE('FAIL | Date commande NULL | expected=-1400 | actual='||v_code||' | '||v_msg);
  END IF;
END;
/
DECLARE
  v_code PLS_INTEGER;
  v_msg VARCHAR2(4000);
BEGIN
  SAVEPOINT sp_case_11;
  BEGIN
    EXECUTE IMMEDIATE q'~UPDATE COMMANDES SET STATUT='INVALIDE' WHERE ID_COMMANDE=1~';
    v_code:=0; v_msg:='No ORA error raised';
  EXCEPTION WHEN OTHERS THEN
    v_code:=SQLCODE; v_msg:=SQLERRM;
  END;
  ROLLBACK TO sp_case_11;
  IF v_code=-2290 THEN
    DBMS_OUTPUT.PUT_LINE('PASS | Statut hors liste | code='||v_code||' | '||v_msg);
  ELSE
    DBMS_OUTPUT.PUT_LINE('FAIL | Statut hors liste | expected=-2290 | actual='||v_code||' | '||v_msg);
  END IF;
END;
/
DECLARE
  v_code PLS_INTEGER;
  v_msg VARCHAR2(4000);
BEGIN
  SAVEPOINT sp_case_12;
  BEGIN
    EXECUTE IMMEDIATE q'~INSERT INTO COMMANDES (ID_COMMANDE,ID_CLIENT,DATE_COMMANDE,STATUT) VALUES (999999999,999999999,DATE '2025-01-01','PAYEE')~';
    v_code:=0; v_msg:='No ORA error raised';
  EXCEPTION WHEN OTHERS THEN
    v_code:=SQLCODE; v_msg:=SQLERRM;
  END;
  ROLLBACK TO sp_case_12;
  IF v_code=-2291 THEN
    DBMS_OUTPUT.PUT_LINE('PASS | Commande client inexistant | code='||v_code||' | '||v_msg);
  ELSE
    DBMS_OUTPUT.PUT_LINE('FAIL | Commande client inexistant | expected=-2291 | actual='||v_code||' | '||v_msg);
  END IF;
END;
/
DECLARE
  v_code PLS_INTEGER;
  v_msg VARCHAR2(4000);
BEGIN
  SAVEPOINT sp_case_13;
  BEGIN
    EXECUTE IMMEDIATE q'~INSERT INTO LIGNES_COMMANDE (ID_COMMANDE,ID_PRODUIT,QUANTITE,PRIX_UNITAIRE) VALUES (1,999999999,1,1)~';
    v_code:=0; v_msg:='No ORA error raised';
  EXCEPTION WHEN OTHERS THEN
    v_code:=SQLCODE; v_msg:=SQLERRM;
  END;
  ROLLBACK TO sp_case_13;
  IF v_code=-2291 THEN
    DBMS_OUTPUT.PUT_LINE('PASS | Ligne produit inexistant | code='||v_code||' | '||v_msg);
  ELSE
    DBMS_OUTPUT.PUT_LINE('FAIL | Ligne produit inexistant | expected=-2291 | actual='||v_code||' | '||v_msg);
  END IF;
END;
/
DECLARE
  v_code PLS_INTEGER;
  v_msg VARCHAR2(4000);
BEGIN
  SAVEPOINT sp_case_14;
  BEGIN
    EXECUTE IMMEDIATE q'~INSERT INTO LIGNES_COMMANDE (ID_COMMANDE,ID_PRODUIT,QUANTITE,PRIX_UNITAIRE) VALUES (999999998,1,1,1)~';
    v_code:=0; v_msg:='No ORA error raised';
  EXCEPTION WHEN OTHERS THEN
    v_code:=SQLCODE; v_msg:=SQLERRM;
  END;
  ROLLBACK TO sp_case_14;
  IF v_code=-2291 THEN
    DBMS_OUTPUT.PUT_LINE('PASS | Ligne commande inexistante | code='||v_code||' | '||v_msg);
  ELSE
    DBMS_OUTPUT.PUT_LINE('FAIL | Ligne commande inexistante | expected=-2291 | actual='||v_code||' | '||v_msg);
  END IF;
END;
/
DECLARE
  v_code PLS_INTEGER;
  v_msg VARCHAR2(4000);
BEGIN
  SAVEPOINT sp_case_15;
  BEGIN
    EXECUTE IMMEDIATE q'~DELETE FROM CLIENTS WHERE ID_CLIENT=(SELECT MIN(ID_CLIENT) FROM COMMANDES)~';
    v_code:=0; v_msg:='No ORA error raised';
  EXCEPTION WHEN OTHERS THEN
    v_code:=SQLCODE; v_msg:=SQLERRM;
  END;
  ROLLBACK TO sp_case_15;
  IF v_code=-2292 THEN
    DBMS_OUTPUT.PUT_LINE('PASS | Suppression client reference | code='||v_code||' | '||v_msg);
  ELSE
    DBMS_OUTPUT.PUT_LINE('FAIL | Suppression client reference | expected=-2292 | actual='||v_code||' | '||v_msg);
  END IF;
END;
/
DECLARE
  v_code PLS_INTEGER;
  v_msg VARCHAR2(4000);
BEGIN
  SAVEPOINT sp_case_16;
  BEGIN
    EXECUTE IMMEDIATE q'~DELETE FROM PRODUITS WHERE ID_PRODUIT=(SELECT MIN(ID_PRODUIT) FROM LIGNES_COMMANDE)~';
    v_code:=0; v_msg:='No ORA error raised';
  EXCEPTION WHEN OTHERS THEN
    v_code:=SQLCODE; v_msg:=SQLERRM;
  END;
  ROLLBACK TO sp_case_16;
  IF v_code=-2292 THEN
    DBMS_OUTPUT.PUT_LINE('PASS | Suppression produit reference | code='||v_code||' | '||v_msg);
  ELSE
    DBMS_OUTPUT.PUT_LINE('FAIL | Suppression produit reference | expected=-2292 | actual='||v_code||' | '||v_msg);
  END IF;
END;
/
DECLARE
  v_code PLS_INTEGER;
  v_msg VARCHAR2(4000);
BEGIN
  SAVEPOINT sp_case_17;
  BEGIN
    EXECUTE IMMEDIATE q'~DELETE FROM CATEGORIES WHERE ID_CATEGORIE=(SELECT MIN(ID_CATEGORIE) FROM PRODUITS)~';
    v_code:=0; v_msg:='No ORA error raised';
  EXCEPTION WHEN OTHERS THEN
    v_code:=SQLCODE; v_msg:=SQLERRM;
  END;
  ROLLBACK TO sp_case_17;
  IF v_code=-2292 THEN
    DBMS_OUTPUT.PUT_LINE('PASS | Suppression categorie reference | code='||v_code||' | '||v_msg);
  ELSE
    DBMS_OUTPUT.PUT_LINE('FAIL | Suppression categorie reference | expected=-2292 | actual='||v_code||' | '||v_msg);
  END IF;
END;
/
ROLLBACK;
PROMPT FIN TESTS NEGATIFS
