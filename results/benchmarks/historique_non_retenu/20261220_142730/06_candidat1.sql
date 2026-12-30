-- Expériences de lecture et DDL temporaire de l'index de test.
-- Définir EXP_ACTION, EXP_SCENARIO, EXP_PHASE et EXP_RUN avant lancement.
WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON SIZE UNLIMITED
SET VERIFY OFF
SET DEFINE ON
DECLARE
  action_name VARCHAR2(20):=UPPER('&EXP_ACTION');
  scenario VARCHAR2(10):=UPPER('&EXP_SCENARIO');
  phase VARCHAR2(10):=UPPER('&EXP_PHASE');
  run_id VARCHAR2(30):='&EXP_RUN';
  d1 DATE; d2 DATE; client_id NUMBER;
  cur INTEGER; cols INTEGER; n INTEGER; val VARCHAR2(4000);
  descr DBMS_SQL.DESC_TAB2; numval NUMBER;
  cnt NUMBER; started NUMBER; q1 VARCHAR2(32767); q2 VARCHAR2(32767);
  FUNCTION query_text(s VARCHAR2,p VARCHAR2) RETURN VARCHAR2 IS
  BEGIN
   IF p='REWRITE' THEN
    CASE SUBSTR(s,1,2)
    WHEN 'R1' THEN RETURN q'~SELECT c.statut,COUNT(*) nb,SUM(x.montant) montant
FROM commandes c JOIN (SELECT id_commande,SUM(quantite*prix_unitaire) montant FROM lignes_commande GROUP BY id_commande) x
ON x.id_commande=c.id_commande
WHERE c.date_commande>=:date_debut AND c.date_commande<:date_fin AND c.statut<>'ANNULEE' AND c.id_client=:id_client GROUP BY c.statut~';
    WHEN 'R2' THEN RETURN q'~SELECT c.statut,COUNT(*) nb,SUM(x.montant) montant
FROM commandes c JOIN (SELECT id_commande,SUM(quantite*prix_unitaire) montant FROM lignes_commande GROUP BY id_commande) x
ON x.id_commande=c.id_commande
WHERE c.date_commande>=:date_debut AND c.date_commande<:date_fin AND c.statut<>'ANNULEE' GROUP BY c.statut~';
    WHEN 'R3' THEN RETURN q'~SELECT x.id_produit,SUM(x.quantite) quantite FROM
(SELECT l.id_produit,l.quantite FROM lignes_commande l JOIN commandes c ON c.id_commande=l.id_commande
 WHERE c.date_commande>=:date_debut AND c.date_commande<:date_fin AND c.statut<>'ANNULEE') x
GROUP BY x.id_produit ORDER BY SUM(x.quantite) DESC,x.id_produit FETCH FIRST 20 ROWS ONLY~';
    END CASE;
   END IF;
   CASE s
    WHEN 'R1_G' THEN RETURN q'~SELECT c.statut,COUNT(DISTINCT c.id_commande) nb,SUM(l.quantite*l.prix_unitaire) montant
FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
WHERE c.date_commande>=:date_debut AND c.date_commande<:date_fin AND c.statut<>'ANNULEE' AND c.id_client=:id_client GROUP BY c.statut~';
    WHEN 'R1_T' THEN RETURN q'~SELECT c.statut,COUNT(DISTINCT c.id_commande) nb,SUM(l.quantite*l.prix_unitaire) montant
FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
WHERE c.date_commande>=:date_debut AND c.date_commande<:date_fin AND c.statut<>'ANNULEE' AND c.id_client=:id_client GROUP BY c.statut~';
    WHEN 'R2_M' THEN RETURN q'~SELECT c.statut,COUNT(DISTINCT c.id_commande) nb,SUM(l.quantite*l.prix_unitaire) montant
FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
WHERE c.date_commande>=:date_debut AND c.date_commande<:date_fin AND c.statut<>'ANNULEE' GROUP BY c.statut~';
    WHEN 'R2_A' THEN RETURN q'~SELECT c.statut,COUNT(DISTINCT c.id_commande) nb,SUM(l.quantite*l.prix_unitaire) montant
FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
WHERE c.date_commande>=:date_debut AND c.date_commande<:date_fin AND c.statut<>'ANNULEE' GROUP BY c.statut~';
    WHEN 'R3_T' THEN RETURN q'~SELECT l.id_produit,SUM(l.quantite) quantite
FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
WHERE c.date_commande>=:date_debut AND c.date_commande<:date_fin AND c.statut<>'ANNULEE' GROUP BY l.id_produit ORDER BY SUM(l.quantite) DESC,l.id_produit FETCH FIRST 20 ROWS ONLY~';
    WHEN 'R1' THEN RETURN q'~SELECT c.statut,COUNT(DISTINCT c.id_commande) nb,SUM(l.quantite*l.prix_unitaire) montant
FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
WHERE c.date_commande>=:date_debut AND c.date_commande<:date_fin AND c.statut<>'ANNULEE' AND c.id_client=:id_client GROUP BY c.statut~';
    WHEN 'R2' THEN RETURN q'~SELECT c.statut,COUNT(DISTINCT c.id_commande) nb,SUM(l.quantite*l.prix_unitaire) montant
FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
WHERE c.date_commande>=:date_debut AND c.date_commande<:date_fin AND c.statut<>'ANNULEE' GROUP BY c.statut~';
    WHEN 'R3' THEN
     IF p='TRADE' THEN RETURN q'~SELECT /*+ FULL(l) */ l.id_produit,SUM(l.quantite) quantite
FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
WHERE c.date_commande>=:date_debut AND c.date_commande<:date_fin AND c.statut<>'ANNULEE' GROUP BY l.id_produit ORDER BY SUM(l.quantite) DESC,l.id_produit FETCH FIRST 20 ROWS ONLY~'; END IF;
     RETURN q'~SELECT l.id_produit,SUM(l.quantite) quantite
FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
WHERE c.date_commande>=:date_debut AND c.date_commande<:date_fin AND c.statut<>'ANNULEE' GROUP BY l.id_produit ORDER BY SUM(l.quantite) DESC,l.id_produit FETCH FIRST 20 ROWS ONLY~';
    ELSE RAISE_APPLICATION_ERROR(-20061,'Scénario inconnu');
   END CASE;
  END;
  FUNCTION base_s RETURN VARCHAR2 IS
  BEGIN RETURN SUBSTR(scenario,1,2); END;
  PROCEDURE bind_all(c INTEGER) IS
  BEGIN
   DBMS_SQL.BIND_VARIABLE(c,':date_debut',d1);
   DBMS_SQL.BIND_VARIABLE(c,':date_fin',d2);
   IF base_s='R1' THEN DBMS_SQL.BIND_VARIABLE(c,':id_client',client_id); END IF;
  END;
  PROCEDURE check_equivalence(a VARCHAR2,b VARCHAR2) IS
    stmt VARCHAR2(32767); c INTEGER; result_n NUMBER; z INTEGER;
  BEGIN
   stmt:='SELECT COUNT(*) FROM (SELECT * FROM (SELECT * FROM ('||a||
     ') MINUS SELECT * FROM ('||b||')) UNION ALL SELECT * FROM (SELECT * FROM ('||
     b||') MINUS SELECT * FROM ('||a||')))';
   c:=DBMS_SQL.OPEN_CURSOR;
   DBMS_SQL.PARSE(c,stmt,DBMS_SQL.NATIVE); bind_all(c);
   DBMS_SQL.DEFINE_COLUMN(c,1,result_n); z:=DBMS_SQL.EXECUTE(c);
   z:=DBMS_SQL.FETCH_ROWS(c); DBMS_SQL.COLUMN_VALUE(c,1,result_n);
   DBMS_SQL.CLOSE_CURSOR(c);
   DBMS_OUTPUT.PUT_LINE('MINUS_DIFFERENCES='||result_n);
   IF result_n<>0 THEN RAISE_APPLICATION_ERROR(-20062,'Résultats différents'); END IF;
  END;
BEGIN
 IF SYS_CONTEXT('USERENV','SESSION_USER')<>'COMMERCE_APP' OR
    SYS_CONTEXT('USERENV','CON_NAME')<>'FREEPDB1' THEN
   RAISE_APPLICATION_ERROR(-20060,'Contexte applicatif requis'); END IF;
 CASE scenario
  WHEN 'R1_G' THEN d1:=DATE '2024-01-01'; d2:=DATE '2025-01-01'; client_id:=1;
  WHEN 'R1_T' THEN d1:=DATE '2024-01-01'; d2:=DATE '2025-01-01'; client_id:=15000;
  WHEN 'R2_M' THEN d1:=DATE '2024-07-01'; d2:=DATE '2024-08-01';
  WHEN 'R2_A' THEN d1:=DATE '2024-01-01'; d2:=DATE '2025-01-01';
  WHEN 'R3_T' THEN d1:=DATE '2024-07-01'; d2:=DATE '2024-10-01';
 END CASE;
 IF action_name='STATS' THEN
   DBMS_STATS.GATHER_SCHEMA_STATS('COMMERCE_APP');
   DBMS_OUTPUT.PUT_LINE('STATS_OK');
 ELSIF action_name='INDEX' THEN
   EXECUTE IMMEDIATE 'CREATE INDEX ix_exp_lignes_couv ON lignes_commande(id_produit,id_commande,quantite,prix_unitaire)';
   DBMS_STATS.GATHER_INDEX_STATS('COMMERCE_APP','IX_EXP_LIGNES_COUV');
   DBMS_OUTPUT.PUT_LINE('INDEX_CREATED');
 ELSIF action_name='DROP' THEN
   EXECUTE IMMEDIATE 'DROP INDEX ix_exp_lignes_couv';
   DBMS_OUTPUT.PUT_LINE('INDEX_DROPPED');
 ELSIF action_name='SPACE' THEN
   FOR r IN (SELECT segment_name,bytes FROM user_segments WHERE segment_name='IX_EXP_LIGNES_COUV') LOOP
    DBMS_OUTPUT.PUT_LINE('INDEX_BYTES='||r.bytes);
   END LOOP;
 ELSIF action_name='COST' THEN
   -- Parents temporaires pour isoler le coût des lignes. Tout est annulé.
   SELECT MAX(id_commande) INTO n FROM commandes;
   INSERT INTO commandes(id_commande,id_client,date_commande,statut)
    SELECT n+LEVEL,1,DATE '2025-01-01','EN_ATTENTE' FROM dual CONNECT BY LEVEL<=10000;
   SAVEPOINT parents;
   FOR i IN 0..5 LOOP
     started:=DBMS_UTILITY.GET_TIME;
     INSERT INTO lignes_commande(id_commande,id_produit,quantite,prix_unitaire)
      SELECT n+LEVEL,5000,1,10 FROM dual CONNECT BY LEVEL<=10000;
     cnt:=SQL%ROWCOUNT;
     DBMS_OUTPUT.PUT_LINE('COST_RUN='||i||' ROWS='||cnt||' WALL_CS='||(DBMS_UTILITY.GET_TIME-started));
     ROLLBACK TO parents;
   END LOOP;
   ROLLBACK;
 ELSIF action_name='EQUIV' THEN
   check_equivalence(query_text(scenario,'BASE'),query_text(scenario,'REWRITE'));
   IF base_s='R3' THEN check_equivalence(query_text(scenario,'BASE'),query_text(scenario,'TRADE')); END IF;
 ELSIF action_name='RUN' THEN
   q1:=query_text(scenario,phase);
   IF phase='TRADE' THEN
     q1:=REGEXP_REPLACE(q1,'^SELECT','SELECT /*+ GATHER_PLAN_STATISTICS FULL(l) */ /* EXP_'||scenario||'_'||phase||'_'||run_id||' */',1,1,'i');
   ELSE
     q1:=REGEXP_REPLACE(q1,'^SELECT','SELECT /*+ GATHER_PLAN_STATISTICS */ /* EXP_'||scenario||'_'||phase||'_'||run_id||' */',1,1,'i');
   END IF;
   cur:=DBMS_SQL.OPEN_CURSOR; DBMS_SQL.PARSE(cur,q1,DBMS_SQL.NATIVE); bind_all(cur);
   DBMS_SQL.DESCRIBE_COLUMNS2(cur,cols,descr);
   FOR i IN 1..cols LOOP
    IF descr(i).col_type=2 THEN DBMS_SQL.DEFINE_COLUMN(cur,i,numval);
    ELSE DBMS_SQL.DEFINE_COLUMN(cur,i,val,4000); END IF;
   END LOOP;
   started:=DBMS_UTILITY.GET_TIME; n:=DBMS_SQL.EXECUTE(cur); cnt:=0;
   LOOP n:=DBMS_SQL.FETCH_ROWS(cur); EXIT WHEN n=0; cnt:=cnt+n; END LOOP;
   DBMS_SQL.CLOSE_CURSOR(cur);
   DBMS_OUTPUT.PUT_LINE('RUN_ROWS='||cnt||' WALL_CS='||(DBMS_UTILITY.GET_TIME-started));
 ELSE RAISE_APPLICATION_ERROR(-20063,'Action inconnue');
 END IF;
END;
/
