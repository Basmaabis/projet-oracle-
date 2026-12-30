@@00_garde_app.sql
SET LINESIZE 200 PAGESIZE 100
PROMPT 1 - Part des quantites des 20 pour cent de produits les plus vendus
WITH ventes AS (SELECT p.id_produit,NVL(SUM(l.quantite),0) q FROM produits p
 LEFT JOIN lignes_commande l ON l.id_produit=p.id_produit GROUP BY p.id_produit),
 r AS (SELECT q,ROW_NUMBER() OVER(ORDER BY q DESC,id_produit) rn,COUNT(*) OVER() n FROM ventes)
SELECT ROUND(100*SUM(CASE WHEN rn<=CEIL(n*.2) THEN q ELSE 0 END)/NULLIF(SUM(q),0),2) pct_top20 FROM r;
PROMPT 2 - Pics saisonniers par mois
SELECT TO_CHAR(date_commande,'YYYY-MM') mois,COUNT(*) nb FROM commandes GROUP BY TO_CHAR(date_commande,'YYYY-MM') ORDER BY 1;
PROMPT 3 - Profils et commandes par client
SELECT profil,COUNT(*) clients,MIN(nb) min_cmd,ROUND(AVG(nb),2) moyenne,MAX(nb) max_cmd FROM
 (SELECT c.id_client,c.profil,COUNT(o.id_commande) nb FROM clients c LEFT JOIN commandes o ON o.id_client=c.id_client GROUP BY c.id_client,c.profil)
 GROUP BY profil ORDER BY profil;
PROMPT 4 - Annulations
SELECT COUNT(*) total,SUM(CASE WHEN statut='ANNULEE' THEN 1 ELSE 0 END) annulees,
 ROUND(100*SUM(CASE WHEN statut='ANNULEE' THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) pct FROM commandes;
PROMPT Dates et volumes
SELECT MIN(date_commande) date_min,MAX(date_commande) date_max,
 SUM(CASE WHEN date_commande<DATE '2024-01-01' OR date_commande>=DATE '2026-01-01' THEN 1 ELSE 0 END) hors_periode FROM commandes;
SELECT 'CLIENTS' objet,COUNT(*) nb FROM clients UNION ALL SELECT 'CATEGORIES',COUNT(*) FROM categories
 UNION ALL SELECT 'PRODUITS',COUNT(*) FROM produits UNION ALL SELECT 'COMMANDES',COUNT(*) FROM commandes
 UNION ALL SELECT 'LIGNES',COUNT(*) FROM lignes_commande;
