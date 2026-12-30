SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
DECLARE
  v_expected PLS_INTEGER;
  v_actual PLS_INTEGER;
  v_message VARCHAR2(4000);
  v_column VARCHAR2(128);
  v_stmt VARCHAR2(4000);
  v_pass PLS_INTEGER:=0;
  v_total PLS_INTEGER:=0;
  PROCEDURE run_case(p_name VARCHAR2,p_stmt VARCHAR2,p_expected PLS_INTEGER) IS
  BEGIN
    SAVEPOINT negative_case;
    BEGIN
      EXECUTE IMMEDIATE p_stmt;
      v_actual:=0;
      v_message:='No Oracle error was raised';
    EXCEPTION WHEN OTHERS THEN
      v_actual:=SQLCODE;
      v_message:=SQLERRM;
    END;
    ROLLBACK TO negative_case;
    v_total:=v_total+1;
    IF v_actual=p_expected THEN
      v_pass:=v_pass+1;
      DBMS_OUTPUT.PUT_LINE('PASS constraint='||p_name||' expected='||p_expected||' actual='||v_actual||' message='||v_message);
    ELSE
      DBMS_OUTPUT.PUT_LINE('FAIL constraint='||p_name||' expected='||p_expected||' actual='||v_actual||' message='||v_message||' sql='||p_stmt);
      RAISE_APPLICATION_ERROR(-20101,'Negative test failed for '||p_name);
    END IF;
  END;
BEGIN
  IF SYS_CONTEXT('USERENV','CON_NAME')<>'FREEPDB1' OR USER<>'COMMERCE_APP' THEN
    RAISE_APPLICATION_ERROR(-20010,'Connexion requise: COMMERCE_APP dans FREEPDB1');
  END IF;
  FOR r IN (SELECT constraint_name,table_name,constraint_type,search_condition_vc
              FROM user_constraints
             WHERE table_name IN ('COMMERCE_PROJECT_MARKER','CATEGORIES','CLIENTS','PRODUITS','COMMANDES','LIGNES_COMMANDE')
             ORDER BY table_name,constraint_type,constraint_name) LOOP
    v_stmt:=NULL; v_expected:=NULL;
    IF r.constraint_type='C' THEN
      SELECT column_name INTO v_column FROM user_cons_columns
       WHERE constraint_name=r.constraint_name AND position=1;
      IF INSTR(UPPER(r.search_condition_vc),'IS NOT NULL')>0 THEN
        v_stmt:='UPDATE '||r.table_name||' SET '||v_column||'=NULL WHERE ROWNUM=1';
        v_expected:=-1407;
      ELSE
        CASE r.constraint_name
          WHEN 'CK_CLIENTS_PROFIL' THEN v_stmt:='UPDATE CLIENTS SET PROFIL=''INVALIDE'' WHERE ROWNUM=1';
          WHEN 'CK_PRODUITS_PRIX' THEN v_stmt:='UPDATE PRODUITS SET PRIX_COURANT=0 WHERE ROWNUM=1';
          WHEN 'CK_COMMANDES_STATUT' THEN v_stmt:='UPDATE COMMANDES SET STATUT=''INVALIDE'' WHERE ROWNUM=1';
          WHEN 'CK_LIGNES_QUANTITE' THEN v_stmt:='UPDATE LIGNES_COMMANDE SET QUANTITE=0 WHERE ROWNUM=1';
          WHEN 'CK_LIGNES_PRIX' THEN v_stmt:='UPDATE LIGNES_COMMANDE SET PRIX_UNITAIRE=0 WHERE ROWNUM=1';
          ELSE RAISE_APPLICATION_ERROR(-20102,'No negative-test mapping for check '||r.constraint_name);
        END CASE;
        v_expected:=-2290;
      END IF;
    ELSIF r.constraint_type='P' THEN
      v_stmt:='INSERT INTO '||r.table_name||' SELECT * FROM '||r.table_name||' WHERE ROWNUM=1';
      v_expected:=-1;
    ELSIF r.constraint_type='U' THEN
      IF r.constraint_name='UQ_CLIENTS_EMAIL' THEN
        v_stmt:='UPDATE CLIENTS SET EMAIL=(SELECT EMAIL FROM CLIENTS WHERE ID_CLIENT=1) WHERE ID_CLIENT=2';
      ELSIF r.constraint_name='UQ_CATEGORIES_NOM' THEN
        v_stmt:='UPDATE CATEGORIES SET NOM=(SELECT NOM FROM CATEGORIES WHERE ID_CATEGORIE=1) WHERE ID_CATEGORIE=2';
      ELSE
        RAISE_APPLICATION_ERROR(-20103,'No negative-test mapping for unique '||r.constraint_name);
      END IF;
      v_expected:=-1;
    ELSIF r.constraint_type='R' THEN
      SELECT column_name INTO v_column FROM user_cons_columns
       WHERE constraint_name=r.constraint_name AND position=1;
      v_stmt:='UPDATE '||r.table_name||' SET '||v_column||'=-999999999 WHERE ROWNUM=1';
      v_expected:=-2291;
    ELSE
      RAISE_APPLICATION_ERROR(-20104,'Unsupported constraint type '||r.constraint_type);
    END IF;
    run_case(r.constraint_name,v_stmt,v_expected);
  END LOOP;
  DBMS_OUTPUT.PUT_LINE('NEGATIVE_TESTS='||v_total||' PASS='||v_pass);
  IF v_total<>34 OR v_pass<>34 THEN
    RAISE_APPLICATION_ERROR(-20105,'Expected 34 successful negative tests');
  END IF;
END;
/
ROLLBACK;
