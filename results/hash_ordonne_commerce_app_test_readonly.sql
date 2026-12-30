ALTER SESSION SET CONTAINER = FREEPDB1;
SHOW CON_NAME

SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
DECLARE
  c_mod CONSTANT NUMBER := 18446744073709551616;
  v_rows_app PLS_INTEGER;
  v_rows_test PLS_INTEGER;
  v_sum_app NUMBER;
  v_sum_test NUMBER;
  v_order_app NUMBER;
  v_order_test NUMBER;

  PROCEDURE calc_hash(
    p_owner IN VARCHAR2,
    p_table IN VARCHAR2,
    p_expression IN VARCHAR2,
    p_order_by IN VARCHAR2,
    p_rows OUT PLS_INTEGER,
    p_checksum OUT NUMBER,
    p_order_checksum OUT NUMBER
  ) IS
    v_sql VARCHAR2(8000);
  BEGIN
    v_sql :=
      'WITH src AS (' ||
      ' SELECT STANDARD_HASH(' || p_expression || ', ''SHA256'') row_hash,' ||
      '        ROW_NUMBER() OVER (ORDER BY ' || p_order_by || ') rn' ||
      '   FROM ' || DBMS_ASSERT.SCHEMA_NAME(p_owner) || '.' || DBMS_ASSERT.SIMPLE_SQL_NAME(p_table) ||
      '), row_values AS (' ||
      ' SELECT rn, TO_NUMBER(SUBSTR(RAWTOHEX(row_hash), 1, 16), ''XXXXXXXXXXXXXXXX'') h64' ||
      '   FROM src' ||
      ') SELECT COUNT(*),' ||
      '       MOD(NVL(SUM(h64), 0), ' || TO_CHAR(c_mod, 'FM99999999999999999999') || '),' ||
      '       MOD(NVL(SUM(MOD(h64 * rn, ' || TO_CHAR(c_mod, 'FM99999999999999999999') || ')), 0),' ||
               TO_CHAR(c_mod, 'FM99999999999999999999') || ')' ||
      '  FROM row_values';
    EXECUTE IMMEDIATE v_sql INTO p_rows, p_checksum, p_order_checksum;
  END;

  PROCEDURE report_pair(
    p_table IN VARCHAR2,
    p_expression IN VARCHAR2,
    p_order_by IN VARCHAR2
  ) IS
  BEGIN
    calc_hash('COMMERCE_APP', p_table, p_expression, p_order_by,
              v_rows_app, v_sum_app, v_order_app);
    calc_hash('COMMERCE_TEST', p_table, p_expression, p_order_by,
              v_rows_test, v_sum_test, v_order_test);
    DBMS_OUTPUT.PUT_LINE(
      p_table || ' | APP_ROWS=' || v_rows_app ||
      ' | TEST_ROWS=' || v_rows_test ||
      ' | APP_CHECKSUM64=' || TO_CHAR(v_sum_app, 'FM99999999999999999999') ||
      ' | TEST_CHECKSUM64=' || TO_CHAR(v_sum_test, 'FM99999999999999999999') ||
      ' | APP_ORDER_CHECKSUM64=' || TO_CHAR(v_order_app, 'FM99999999999999999999') ||
      ' | TEST_ORDER_CHECKSUM64=' || TO_CHAR(v_order_test, 'FM99999999999999999999') ||
      ' | MATCH=' || CASE WHEN v_rows_app = v_rows_test AND
                              v_sum_app = v_sum_test AND
                              v_order_app = v_order_test THEN 'YES' ELSE 'NO' END);
  END;
BEGIN
  IF SYS_CONTEXT('USERENV', 'CON_NAME') <> 'FREEPDB1' THEN
    RAISE_APPLICATION_ERROR(-20010, 'Connexion FREEPDB1 requise');
  END IF;

  report_pair(
    'COMMANDES',
    'TO_CHAR(id_commande, ''FM9999999999990'', ''NLS_NUMERIC_CHARACTERS=''''.,'''''') || '':'' || ' ||
    'TO_CHAR(id_client, ''FM9999999999990'', ''NLS_NUMERIC_CHARACTERS=''''.,'''''') || '':'' || ' ||
    'TO_CHAR(date_commande, ''YYYYMMDDHH24MISS'') || '':'' || statut',
    'id_commande, id_client, date_commande, statut');

  report_pair(
    'LIGNES_COMMANDE',
    'TO_CHAR(id_commande, ''FM9999999999990'', ''NLS_NUMERIC_CHARACTERS=''''.,'''''') || '':'' || ' ||
    'TO_CHAR(id_produit, ''FM9999999999990'', ''NLS_NUMERIC_CHARACTERS=''''.,'''''') || '':'' || ' ||
    'TO_CHAR(quantite, ''FM9999999999990'', ''NLS_NUMERIC_CHARACTERS=''''.,'''''') || '':'' || ' ||
    'TO_CHAR(prix_unitaire, ''FM9999999990D00'', ''NLS_NUMERIC_CHARACTERS=''''.,'''''')',
    'id_commande, id_produit, quantite, prix_unitaire');
END;
/
EXIT

