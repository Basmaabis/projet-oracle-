@@00_garde_app.sql
SET SERVEROUTPUT ON
SET VERIFY OFF
PROMPT Volumes
SELECT 'CLIENTS' table_name, COUNT(*) nb FROM clients UNION ALL
SELECT 'CATEGORIES',COUNT(*) FROM categories UNION ALL
SELECT 'PRODUITS',COUNT(*) FROM produits UNION ALL
SELECT 'COMMANDES',COUNT(*) FROM commandes UNION ALL
SELECT 'LIGNES_COMMANDE',COUNT(*) FROM lignes_commande;
PROMPT Dates et moyenne des lignes
SELECT MIN(date_commande) date_min,MAX(date_commande) date_max FROM commandes;
SELECT AVG(nb) moyenne_lignes FROM (SELECT COUNT(*) nb FROM lignes_commande GROUP BY id_commande);
PROMPT Statuts et saisonnalité mensuelle
SELECT statut,COUNT(*) nb,ROUND(100*COUNT(*)/(SELECT COUNT(*) FROM commandes),2) pct FROM commandes GROUP BY statut ORDER BY statut;
SELECT TO_CHAR(date_commande,'YYYY-MM') mois,COUNT(*) nb FROM commandes GROUP BY TO_CHAR(date_commande,'YYYY-MM') ORDER BY 1;
PROMPT Part du volume des 20 pour cent de produits les plus vendus
WITH ventes AS (SELECT id_produit,SUM(quantite) q FROM lignes_commande GROUP BY id_produit),
classe AS (SELECT q,ROW_NUMBER() OVER(ORDER BY q DESC,id_produit) rn,COUNT(*) OVER() n FROM ventes)
SELECT ROUND(100*SUM(CASE WHEN rn<=CEIL(n*.2) THEN q ELSE 0 END)/NULLIF(SUM(q),0),2) pct_top20 FROM classe;
PROMPT Distribution des commandes par client
SELECT profil,COUNT(*) clients,ROUND(AVG(nb),2) commandes_moy FROM
 (SELECT c.profil,c.id_client,COUNT(o.id_commande) nb FROM clients c LEFT JOIN commandes o ON o.id_client=c.id_client GROUP BY c.profil,c.id_client)
 GROUP BY profil;
PROMPT Contraintes
SELECT constraint_name,status,validated FROM user_constraints WHERE table_name IN ('CLIENTS','CATEGORIES','PRODUITS','COMMANDES','LIGNES_COMMANDE') ORDER BY table_name,constraint_name;
PROMPT Doublons/invalides/orphelins
SELECT (SELECT COUNT(*) FROM (SELECT email FROM clients GROUP BY email HAVING COUNT(*)>1)) doublons_email,
       (SELECT COUNT(*) FROM (SELECT id_commande,id_produit FROM lignes_commande GROUP BY id_commande,id_produit HAVING COUNT(*)>1)) doublons_lignes,
       (SELECT COUNT(*) FROM lignes_commande WHERE quantite<=0 OR prix_unitaire<=0) lignes_invalides FROM dual;
PROMPT Prix historique conservé par conception : prix_unitaire est une valeur stockée dans LIGNES_COMMANDE.
