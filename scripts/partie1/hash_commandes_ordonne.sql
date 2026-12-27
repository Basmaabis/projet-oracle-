-- Empreinte ordonnée des colonnes métier de COMMANDES.
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
DECLARE
  c_mod CONSTANT NUMBER := 18446744073709551616;
  c_base CONSTANT NUMBER := 1099511628211;
  v_hash NUMBER := 0;
  v_row_hash NUMBER;
  v_rows PLS_INTEGER := 0;
BEGIN
  IF SYS_CONTEXT('USERENV','CON_NAME')<>'FREEPDB1'
     OR SYS_CONTEXT('USERENV','SESSION_USER')<>'COMMERCE_TEST' THEN
    RAISE_APPLICATION_ERROR(-20010,'Connexion requise: COMMERCE_TEST dans FREEPDB1');
  END IF;
  FOR r IN (SELECT id_commande,id_client,date_commande,statut,
                   STANDARD_HASH(
                     TO_CHAR(id_commande,'FM9999999999990','NLS_NUMERIC_CHARACTERS=''.,''')||'|'||
                     TO_CHAR(id_client,'FM9999999999990','NLS_NUMERIC_CHARACTERS=''.,''')||'|'||
                     TO_CHAR(date_commande,'YYYYMMDDHH24MISS')||'|'||statut,'SHA256') row_hash
              FROM commandes
             ORDER BY id_commande,id_client,date_commande,statut) LOOP
    v_row_hash:=TO_NUMBER(SUBSTR(RAWTOHEX(r.row_hash),1,13),'XXXXXXXXXXXXX');
    v_hash:=MOD(v_hash*c_base+v_row_hash,c_mod);
    v_rows:=v_rows+1;
  END LOOP;
  DBMS_OUTPUT.PUT_LINE('ORDER_ROWS='||v_rows);
  DBMS_OUTPUT.PUT_LINE('ORDERED_HASH_64='||TO_CHAR(v_hash,'FM99999999999999999999','NLS_NUMERIC_CHARACTERS=''.,'''));
END;
/
