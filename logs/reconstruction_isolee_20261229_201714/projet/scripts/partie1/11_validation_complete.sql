@@00_garde_app.sql
SET SERVEROUTPUT ON
DECLARE
  n NUMBER; pct NUMBER; peaks NUMBER; gros NUMBER; occ NUMBER;
  PROCEDURE require(ok BOOLEAN, label_name VARCHAR2) IS
  BEGIN
    IF ok THEN DBMS_OUTPUT.PUT_LINE('PASS '||label_name);
    ELSE RAISE_APPLICATION_ERROR(-20040,'FAIL '||label_name); END IF;
  END;
BEGIN
 SELECT COUNT(*) INTO n FROM clients; require(n=20000,'clients');
 SELECT COUNT(*) INTO n FROM categories; require(n BETWEEN 20 AND 50,'categories');
 SELECT COUNT(*) INTO n FROM produits; require(n=5000,'produits');
 SELECT COUNT(*) INTO n FROM commandes; require(n=200000,'commandes');
 SELECT COUNT(*) INTO n FROM lignes_commande; require(n>=600000,'lignes');
 SELECT COUNT(*) INTO n FROM commandes WHERE date_commande<DATE '2024-01-01'
   OR date_commande>=DATE '2026-01-01'; require(n=0,'dates');
 SELECT COUNT(*) INTO n FROM user_constraints WHERE table_name IN
   ('CLIENTS','CATEGORIES','PRODUITS','COMMANDES','LIGNES_COMMANDE')
   AND (status<>'ENABLED' OR validated<>'VALIDATED'); require(n=0,'contraintes');
 SELECT COUNT(*) INTO n FROM lignes_commande l WHERE NOT EXISTS
   (SELECT 1 FROM commandes c WHERE c.id_commande=l.id_commande)
   OR NOT EXISTS (SELECT 1 FROM produits p WHERE p.id_produit=l.id_produit)
   OR l.quantite<=0 OR l.quantite<>TRUNC(l.quantite) OR l.prix_unitaire<=0;
 require(n=0,'lignes valides et non orphelines');
 SELECT COUNT(*) INTO n FROM (SELECT id_commande,id_produit FROM lignes_commande
   GROUP BY id_commande,id_produit HAVING COUNT(*)>1); require(n=0,'doublons lignes');
 SELECT COUNT(*) INTO n FROM (SELECT email FROM clients GROUP BY email HAVING COUNT(*)>1);
 require(n=0,'doublons email');
 WITH v AS (SELECT p.id_produit,NVL(SUM(l.quantite),0) q FROM produits p
 LEFT JOIN lignes_commande l ON l.id_produit=p.id_produit GROUP BY p.id_produit),
 r AS (SELECT q,ROW_NUMBER() OVER(ORDER BY q DESC,id_produit) rn,COUNT(*) OVER() cnt FROM v)
 SELECT 100*SUM(CASE WHEN rn<=CEIL(cnt*.2) THEN q ELSE 0 END)/SUM(q) INTO pct FROM r;
 require(pct BETWEEN 78 AND 82,'top 20 pour cent');
 SELECT COUNT(*) INTO peaks FROM
 (SELECT COUNT(*) nb FROM commandes GROUP BY TO_CHAR(date_commande,'YYYY-MM'))
 WHERE nb>2*(SELECT COUNT(*)/24 FROM commandes); require(peaks>=2,'pics saisonniers');
 SELECT COUNT(*) INTO gros FROM
 (SELECT c.id_client FROM clients c JOIN commandes o ON o.id_client=c.id_client
 WHERE c.profil='GROS' GROUP BY c.id_client HAVING COUNT(*)>=200);
 require(gros>=2,'gros clients');
 SELECT COUNT(*) INTO occ FROM clients WHERE profil='OCCASIONNEL';
 require(occ>10000,'majorite occasionnelle');
 SELECT 100*COUNT(*)/200000 INTO pct FROM commandes WHERE statut='ANNULEE';
 require(pct BETWEEN 4.5 AND 5.5,'annulations');
END;
/
