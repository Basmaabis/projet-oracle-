SET PAGES 0 LINES 220 FEEDBACK OFF HEADING OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SELECT 'GROS|'||id_client||'|'||nb FROM (SELECT id_client,COUNT(*) nb FROM commandes GROUP BY id_client HAVING COUNT(*) BETWEEN 200 AND 900 ORDER BY nb DESC,id_client) FETCH FIRST 1 ROW ONLY;
WITH cc AS (SELECT cl.id_client,COUNT(c.id_commande) nb FROM clients cl LEFT JOIN commandes c ON c.id_client=cl.id_client GROUP BY cl.id_client), med AS (SELECT PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY nb) m FROM cc)
SELECT 'TYPIQUE|'||id_client||'|'||nb||'|'||nb_fenetre FROM (SELECT cc.id_client,cc.nb,(SELECT COUNT(*) FROM commandes c WHERE c.id_client=cc.id_client AND c.date_commande>=DATE '2025-01-01' AND c.date_commande<DATE '2026-01-01') nb_fenetre FROM cc CROSS JOIN med WHERE EXISTS (SELECT 1 FROM commandes c WHERE c.id_client=cc.id_client AND c.date_commande>=DATE '2025-01-01' AND c.date_commande<DATE '2026-01-01') ORDER BY ABS(cc.nb-med.m),cc.id_client) FETCH FIRST 1 ROW ONLY;
BEGIN DBMS_STATS.GATHER_SCHEMA_STATS(ownname=>'COMMERCE_APP'); END;
/
SELECT 'STATS|'||table_name||'|'||num_rows||'|'||TO_CHAR(last_analyzed,'YYYY-MM-DD HH24:MI:SS') FROM user_tab_statistics WHERE object_type='TABLE' ORDER BY table_name;
EXIT
