SET LINESIZE 220 PAGESIZE 100
SELECT TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD"T"HH24:MI:SS.FF6TZH:TZM') instant FROM dual;
SELECT 'CLIENTS' objet,COUNT(*) nb FROM clients UNION ALL SELECT 'CATEGORIES',COUNT(*) FROM categories
 UNION ALL SELECT 'PRODUITS',COUNT(*) FROM produits UNION ALL SELECT 'COMMANDES',COUNT(*) FROM commandes
 UNION ALL SELECT 'LIGNES',COUNT(*) FROM lignes_commande;
SELECT TO_CHAR(c.date_commande,'YYYY-MM') mois,COUNT(DISTINCT c.id_commande) commandes,
 SUM(l.quantite) quantite,ROUND(SUM(l.quantite*l.prix_unitaire),2) montant
 FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
 GROUP BY TO_CHAR(c.date_commande,'YYYY-MM') ORDER BY 1;
