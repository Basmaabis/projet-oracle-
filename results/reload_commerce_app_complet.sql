SET ECHO OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK ON
SET TIMING ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
PROMPT SUPPRESSION PAR LOTS, COMMERCE_APP UNIQUEMENT
DECLARE n PLS_INTEGER;
BEGIN
  LOOP
    DELETE FROM lignes_commande WHERE ROWID IN (SELECT ROWID FROM lignes_commande WHERE ROWNUM<=50000);
    n:=SQL%ROWCOUNT; COMMIT; EXIT WHEN n=0;
  END LOOP;
  LOOP
    DELETE FROM commandes WHERE ROWID IN (SELECT ROWID FROM commandes WHERE ROWNUM<=50000);
    n:=SQL%ROWCOUNT; COMMIT; EXIT WHEN n=0;
  END LOOP;
  LOOP
    DELETE FROM produits WHERE ROWID IN (SELECT ROWID FROM produits WHERE ROWNUM<=50000);
    n:=SQL%ROWCOUNT; COMMIT; EXIT WHEN n=0;
  END LOOP;
  LOOP
    DELETE FROM clients WHERE ROWID IN (SELECT ROWID FROM clients WHERE ROWNUM<=50000);
    n:=SQL%ROWCOUNT; COMMIT; EXIT WHEN n=0;
  END LOOP;
  LOOP
    DELETE FROM categories WHERE ROWID IN (SELECT ROWID FROM categories WHERE ROWNUM<=50000);
    n:=SQL%ROWCOUNT; COMMIT; EXIT WHEN n=0;
  END LOOP;
END;
/
PROMPT RECHARGEMENT COMPLET
DEFINE RUN_MODE=COMPLET
@@../scripts/partie1/02_chargement_v2.sql
PROMPT STATISTIQUES
BEGIN DBMS_STATS.GATHER_SCHEMA_STATS(ownname=>'COMMERCE_APP',cascade=>TRUE); END;
/
PROMPT SEUILS FIGES
@@../scripts/partie1/test_distributions.sql
PROMPT VERIFICATIONS D INTEGRITE
@@../scripts/partie1/04_verification_donnees.sql
PROMPT PRIX HISTORIQUES
SELECT COUNT(*) lignes,
       SUM(CASE WHEN l.prix_unitaire<>p.prix_courant THEN 1 ELSE 0 END) prix_differents,
       SUM(CASE WHEN l.prix_unitaire<=0 OR l.prix_unitaire>=p.prix_courant THEN 1 ELSE 0 END) prix_invalides
  FROM lignes_commande l JOIN produits p ON p.id_produit=l.id_produit;
SELECT c.id_commande,c.date_commande,l.id_produit,l.prix_unitaire,p.prix_courant
  FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
  JOIN produits p ON p.id_produit=l.id_produit
 WHERE l.prix_unitaire<>p.prix_courant
 ORDER BY c.date_commande,c.id_commande,l.id_produit FETCH FIRST 5 ROWS ONLY;
PROMPT TEST NEGATIF PAR CONTRAINTE
@@test_negatifs_toutes_contraintes.sql
PROMPT TOTAUX PAR COMMANDE CALCULES DEPUIS LES LIGNES
WITH per_order AS (
  SELECT c.id_commande,SUM(l.quantite*l.prix_unitaire) amount
    FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
   GROUP BY c.id_commande
), summary AS (
  SELECT COUNT(*) orders_with_amount,ROUND(SUM(amount),2) sum_of_order_amounts,
         ROUND(MIN(amount),2) min_order_amount,ROUND(MAX(amount),2) max_order_amount
    FROM per_order
), all_lines AS (
  SELECT ROUND(SUM(quantite*prix_unitaire),2) sum_of_line_extensions FROM lignes_commande
)
SELECT s.orders_with_amount,s.sum_of_order_amounts,a.sum_of_line_extensions,
       ROUND(s.sum_of_order_amounts-a.sum_of_line_extensions,2) difference,
       s.min_order_amount,s.max_order_amount
  FROM summary s CROSS JOIN all_lines a;
SELECT COUNT(*) commandes_sans_lignes FROM commandes c
 WHERE NOT EXISTS (SELECT 1 FROM lignes_commande l WHERE l.id_commande=c.id_commande);
PROMPT FIN
EXIT
