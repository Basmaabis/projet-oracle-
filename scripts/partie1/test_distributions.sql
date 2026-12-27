-- Seuils fixes pour le générateur v2. Contrôle en lecture seule.
SET SERVEROUTPUT ON
SET LINESIZE 190 PAGESIZE 100
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
DECLARE
  v_failed PLS_INTEGER := 0;
  v_clients NUMBER;
  v_orders NUMBER;
  v_range_clients NUMBER;
  v_pct_four NUMBER;
  v_top1 NUMBER;
  v_cancel_global NUMBER;
  v_cancel_bad NUMBER;
  v_months NUMBER;
  v_peaks_24 NUMBER;
  v_peaks_25 NUMBER;
  v_top20 NUMBER;
  v_distinct_qty NUMBER;
  v_min_date DATE;
  v_max_date DATE;
  v_categories NUMBER;
  v_profile_mismatch NUMBER;
  v_lines NUMBER;
  v_bad_orders NUMBER;
  v_bad_quantities NUMBER;
  v_old_delivered NUMBER;
  v_recent_delivered NUMBER;
  v_min_cat_products NUMBER;
  v_max_cat_products NUMBER;
  v_min_cat_share NUMBER;
  v_max_cat_share NUMBER;
  v_months_mixed NUMBER;
  v_big_clients NUMBER;
  v_big_status_min NUMBER;
  v_price_mismatch NUMBER;
  PROCEDURE verify(p_name VARCHAR2,p_pass BOOLEAN,p_measure VARCHAR2) IS
  BEGIN
    IF p_pass THEN DBMS_OUTPUT.PUT_LINE('PASS | '||p_name||' | '||p_measure);
    ELSE DBMS_OUTPUT.PUT_LINE('FAIL | '||p_name||' | '||p_measure); v_failed:=v_failed+1; END IF;
  END;
BEGIN
  IF SYS_CONTEXT('USERENV','CON_NAME')<>'FREEPDB1'
     OR NOT (SYS_CONTEXT('USERENV','SESSION_USER') IN ('COMMERCE_APP','COMMERCE_TEST')
             OR (SYS_CONTEXT('USERENV','SESSION_USER')='SYS'
                 AND SYS_CONTEXT('USERENV','CURRENT_SCHEMA') IN ('COMMERCE_APP','COMMERCE_TEST'))) THEN
    RAISE_APPLICATION_ERROR(-20010,'Connexion requise dans FREEPDB1 avec le schéma projet courant');
  END IF;
  SELECT COUNT(*) INTO v_clients FROM clients;
  SELECT COUNT(*) INTO v_orders FROM commandes;
  SELECT COUNT(*) INTO v_categories FROM categories;
  WITH cc AS (SELECT c.id_client,COUNT(o.id_commande) nb FROM clients c LEFT JOIN commandes o ON o.id_client=c.id_client GROUP BY c.id_client),
       ranked AS (SELECT nb,ROW_NUMBER() OVER(ORDER BY nb DESC,id_client) rn,COUNT(*) OVER() n FROM cc)
  SELECT SUM(CASE WHEN nb BETWEEN 200 AND 900 THEN 1 ELSE 0 END),
         100*SUM(CASE WHEN nb<=4 THEN 1 ELSE 0 END)/COUNT(*),
         100*SUM(CASE WHEN rn<=CEIL(n*.01) THEN nb ELSE 0 END)/v_orders
    INTO v_range_clients,v_pct_four,v_top1 FROM ranked;
  verify('Au moins 5 clients à 200-900 commandes',v_range_clients>=5,'observé='||v_range_clients);
  verify('Au moins 40% de clients à 4 commandes ou moins',v_pct_four>=40,'observé='||TO_CHAR(v_pct_four,'FM990D00'));
  verify('Part des commandes du top 1% sous 15%',v_top1<15,'observé='||TO_CHAR(v_top1,'FM990D00')||'%');
  SELECT COUNT(*) INTO v_profile_mismatch FROM
    (SELECT c.profil,COUNT(o.id_commande) nb FROM clients c LEFT JOIN commandes o ON o.id_client=c.id_client GROUP BY c.id_client,c.profil)
   WHERE NOT ((profil='GROS' AND nb BETWEEN 200 AND 900)
          OR (profil='OCCASIONNEL' AND nb<=4)
          OR (profil='REGULIER' AND nb BETWEEN 5 AND 199));
  verify('Profil enregistré conforme au comportement',v_profile_mismatch=0,'clients incohérents='||v_profile_mismatch);

  WITH m AS (SELECT TRUNC(date_commande,'MM') mois,COUNT(*) n,
                    SUM(CASE WHEN statut='ANNULEE' THEN 1 ELSE 0 END) a
               FROM commandes GROUP BY TRUNC(date_commande,'MM'))
  SELECT COUNT(*),SUM(CASE WHEN 100*a/n<4 OR 100*a/n>6 THEN 1 ELSE 0 END),
         SUM(CASE WHEN mois>=DATE '2024-01-01' AND mois<DATE '2025-01-01' AND n>=1.5*(SELECT AVG(n) FROM m) THEN 1 ELSE 0 END),
         SUM(CASE WHEN mois>=DATE '2025-01-01' AND mois<DATE '2026-01-01' AND n>=1.5*(SELECT AVG(n) FROM m) THEN 1 ELSE 0 END)
    INTO v_months,v_cancel_bad,v_peaks_24,v_peaks_25 FROM m;
  SELECT 100*SUM(CASE WHEN statut='ANNULEE' THEN 1 ELSE 0 END)/COUNT(*) INTO v_cancel_global FROM commandes;
  verify('Annulations globales entre 4% et 6%',v_cancel_global BETWEEN 4 AND 6,'observé='||TO_CHAR(v_cancel_global,'FM990D00')||'%');
  verify('Annulations de 4%-6% dans chacun des 24 mois',v_months=24 AND v_cancel_bad=0,'mois='||v_months||', hors seuil='||v_cancel_bad);
  verify('Pic saisonnier en 2024 et 2025',NVL(v_peaks_24,0)>=1 AND NVL(v_peaks_25,0)>=1,'pics 2024='||NVL(v_peaks_24,0)||', 2025='||NVL(v_peaks_25,0)||' (>=1.5x moyenne mensuelle)');
  SELECT COUNT(*) INTO v_months_mixed FROM
    (SELECT TRUNC(date_commande,'MM') mois FROM commandes GROUP BY TRUNC(date_commande,'MM') HAVING COUNT(DISTINCT statut)>=3);
  verify('Au moins trois statuts distincts chaque mois',v_months_mixed=24,'mois avec >=3 statuts='||v_months_mixed||'/24');

  WITH q AS (SELECT p.id_produit,NVL(SUM(l.quantite),0) total_q FROM produits p LEFT JOIN lignes_commande l ON l.id_produit=p.id_produit GROUP BY p.id_produit),
       r AS (SELECT total_q,ROW_NUMBER() OVER(ORDER BY total_q DESC,id_produit) rn,COUNT(*) OVER() n,SUM(total_q) OVER() all_q FROM q)
  SELECT 100*SUM(CASE WHEN rn<=CEIL(n*.2) THEN total_q ELSE 0 END)/NULLIF(MAX(all_q),0),COUNT(DISTINCT total_q)
    INTO v_top20,v_distinct_qty FROM r;
  verify('Part de quantité des 20% produits entre 60%-85%',v_top20 BETWEEN 60 AND 85,'observé='||TO_CHAR(v_top20,'FM990D00')||'%');
  verify('Au moins 100 quantités totales distinctes par produit',v_distinct_qty>=100,'observé='||v_distinct_qty);
  SELECT MIN(date_commande),MAX(date_commande) INTO v_min_date,v_max_date FROM commandes;
  verify('Dates couvrant les bornes 2024-01-01 et 2025-12-31',v_min_date=DATE '2024-01-01' AND v_max_date=DATE '2025-12-31','min='||TO_CHAR(v_min_date,'YYYY-MM-DD')||', max='||TO_CHAR(v_max_date,'YYYY-MM-DD'));
  verify('Catégories entre 20 et 50',v_categories BETWEEN 20 AND 50,'observé='||v_categories);
  WITH cat AS (SELECT c.id_categorie,COUNT(DISTINCT p.id_produit) produits,SUM(l.quantite) qty
                 FROM categories c JOIN produits p ON p.id_categorie=c.id_categorie
                 JOIN lignes_commande l ON l.id_produit=p.id_produit GROUP BY c.id_categorie),
       total AS (SELECT SUM(qty) q FROM cat)
  SELECT MIN(produits),MAX(produits),MIN(100*qty/total.q),MAX(100*qty/total.q)
    INTO v_min_cat_products,v_max_cat_products,v_min_cat_share,v_max_cat_share FROM cat CROSS JOIN total;
  verify('Nombre de produits équilibré entre catégories',v_max_cat_products-v_min_cat_products<=1,'min='||v_min_cat_products||', max='||v_max_cat_products);
  DBMS_OUTPUT.PUT_LINE('Distribution des quantités par catégorie, mesure sans seuil imposé: min='||TO_CHAR(v_min_cat_share,'FM990D00')||'%, max='||TO_CHAR(v_max_cat_share,'FM990D00')||'%');
  SELECT COUNT(*) INTO v_lines FROM lignes_commande;
  SELECT COUNT(*) INTO v_bad_orders FROM (SELECT id_commande,COUNT(*) n FROM lignes_commande GROUP BY id_commande HAVING COUNT(*)<3 OR COUNT(*)>6);
  verify('Au moins trois lignes par commande et au plus six',v_lines>=3*v_orders AND v_bad_orders=0,'lignes='||v_lines||', commandes hors intervalle='||v_bad_orders);
  SELECT COUNT(*) INTO v_bad_quantities FROM lignes_commande WHERE quantite NOT BETWEEN 1 AND 5 OR quantite<>TRUNC(quantite);
  verify('Quantités entières de 1 à 5',v_bad_quantities=0,'lignes invalides='||v_bad_quantities);
  SELECT 100*SUM(CASE WHEN statut='LIVREE' THEN 1 ELSE 0 END)/COUNT(*) INTO v_old_delivered
    FROM commandes WHERE date_commande<DATE '2025-01-01' AND statut<>'ANNULEE';
  verify('Commandes anciennes majoritairement livrées',v_old_delivered>=65,'livrées='||TO_CHAR(v_old_delivered,'FM990D00')||'%');
  SELECT COUNT(*) INTO v_recent_delivered FROM commandes
   WHERE date_commande>=DATE '2025-11-02' AND statut='LIVREE';
  verify('Aucune commande récente marquée livrée',v_recent_delivered=0,'livrées récentes='||v_recent_delivered);
  WITH client_counts AS (SELECT id_client,COUNT(*) nb FROM commandes GROUP BY id_client),
       big_clients AS (SELECT id_client FROM client_counts WHERE nb BETWEEN 200 AND 900),
       state_counts AS (SELECT b.id_client,COUNT(DISTINCT c.statut) n FROM big_clients b JOIN commandes c ON c.id_client=b.id_client GROUP BY b.id_client)
  SELECT COUNT(*),NVL(MIN(n),0) INTO v_big_clients,v_big_status_min FROM state_counts;
  verify('Chaque gros client a au moins trois statuts dans son historique',v_big_clients>=5 AND v_big_status_min>=3,'gros clients='||v_big_clients||', minimum de statuts distincts='||v_big_status_min);
  SELECT COUNT(*) INTO v_price_mismatch FROM lignes_commande l JOIN produits p ON p.id_produit=l.id_produit WHERE l.prix_unitaire<>p.prix_courant;
  DBMS_OUTPUT.PUT_LINE('Prix historiques différents du prix courant, état initial='||v_price_mismatch);
  verify('Volume de commandes attendu en TEST ou COMPLET',v_orders IN (100000,200000),'commandes='||v_orders);
  IF v_orders=200000 THEN
    verify('Au moins 600000 lignes en COMPLET',v_lines>=600000,'lignes='||v_lines);
  ELSE
    DBMS_OUTPUT.PUT_LINE('N/A | Seuil de 600000 lignes du mode COMPLET | mode TEST, lignes='||v_lines);
  END IF;
  DBMS_OUTPUT.PUT_LINE('VOLUMES | clients='||v_clients||' commandes='||v_orders||' catégories='||v_categories);
  IF v_failed>0 THEN RAISE_APPLICATION_ERROR(-20080,'Echecs de distribution: '||v_failed); END IF;
  DBMS_OUTPUT.PUT_LINE('Tous les seuils figés sont satisfaits.');
END;
/

PROMPT DETAIL DES VENTES MENSUELLES
SELECT TO_CHAR(TRUNC(date_commande,'MM'),'YYYY-MM') mois,COUNT(*) commandes,
       SUM(CASE WHEN statut='ANNULEE' THEN 1 ELSE 0 END) annulees,
       ROUND(100*SUM(CASE WHEN statut='ANNULEE' THEN 1 ELSE 0 END)/COUNT(*),2) pct_annulees
  FROM commandes GROUP BY TRUNC(date_commande,'MM') ORDER BY 1;
PROMPT MATRICE MENSUELLE MOIS X STATUT
SELECT TO_CHAR(TRUNC(date_commande,'MM'),'YYYY-MM') mois,
       SUM(CASE WHEN statut='ANNULEE' THEN 1 ELSE 0 END) annulee,
       SUM(CASE WHEN statut='EN_ATTENTE' THEN 1 ELSE 0 END) en_attente,
       SUM(CASE WHEN statut='PAYEE' THEN 1 ELSE 0 END) payee,
       SUM(CASE WHEN statut='EXPEDIEE' THEN 1 ELSE 0 END) expediee,
       SUM(CASE WHEN statut='LIVREE' THEN 1 ELSE 0 END) livree
  FROM commandes GROUP BY TRUNC(date_commande,'MM') ORDER BY 1;
PROMPT DETAIL DE LA POPULARITE PRODUITS
WITH q AS (SELECT p.id_produit,NVL(SUM(l.quantite),0) total_q FROM produits p LEFT JOIN lignes_commande l ON l.id_produit=p.id_produit GROUP BY p.id_produit),
     r AS (SELECT total_q,ROW_NUMBER() OVER(ORDER BY total_q DESC,id_produit) rn,COUNT(*) OVER() n,SUM(total_q) OVER() all_q FROM q)
SELECT COUNT(DISTINCT total_q) quantites_distinctes,
       ROUND(100*SUM(CASE WHEN rn<=CEIL(n*.1) THEN total_q ELSE 0 END)/MAX(all_q),2) top10_pct,
       ROUND(100*SUM(CASE WHEN rn<=CEIL(n*.2) THEN total_q ELSE 0 END)/MAX(all_q),2) top20_pct
  FROM r;
