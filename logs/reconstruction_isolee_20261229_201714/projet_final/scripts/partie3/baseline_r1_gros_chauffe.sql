SET PAGES 1000 LINES 220 FEEDBACK ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
VARIABLE id_client NUMBER
VARIABLE date_debut VARCHAR2(10)
VARIABLE date_fin VARCHAR2(10)
BEGIN :id_client:=1; :date_debut:='2025-01-01'; :date_fin:='2026-01-01'; END;
/
PROMPT R1_GROS_CHAUFFE
SELECT /*+ GATHER_PLAN_STATISTICS */ /* BASELINE_R1_GROS */ c.id_commande,c.date_commande,c.statut,
       (SELECT NVL(SUM(l.quantite*l.prix_unitaire),0) FROM lignes_commande l WHERE l.id_commande=c.id_commande) montant_total
FROM commandes c
WHERE c.id_client=:id_client
  AND c.date_commande>=TO_DATE(:date_debut,'YYYY-MM-DD') AND c.date_commande<TO_DATE(:date_fin,'YYYY-MM-DD')
ORDER BY c.date_commande DESC,c.id_commande DESC
FETCH FIRST 20 ROWS ONLY;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL,NULL,'ALLSTATS LAST'));
EXIT

