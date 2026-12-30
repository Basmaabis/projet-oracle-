WHENEVER SQLERROR EXIT FAILURE ROLLBACK;
SET ECHO OFF;
SET VERIFY OFF;
SET HEADING OFF;
SET FEEDBACK OFF;
SET PAGESIZE 0;
SELECT 'USER|'||USER||'|'||SYS_CONTEXT('USERENV','CON_NAME') FROM dual;
SELECT 'START|'||TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD"T"HH24:MI:SS.FF6 TZH:TZM') FROM dual;
DECLARE
  v_n NUMBER := 0;
BEGIN
  FOR r IN (SELECT x.id_commande,x.id_produit,p.prix_courant FROM (SELECT c.id_commande,MIN(p.id_produit) id_produit FROM (SELECT id_commande FROM commandes ORDER BY id_commande FETCH FIRST 10000 ROWS ONLY) c CROSS JOIN produits p WHERE p.id_produit BETWEEN 4991 AND 5000 AND NOT EXISTS (SELECT 1 FROM lignes_commande l WHERE l.id_commande=c.id_commande AND l.id_produit=p.id_produit) GROUP BY c.id_commande) x JOIN produits p ON p.id_produit=x.id_produit ORDER BY x.id_commande) LOOP
    INSERT INTO lignes_commande(id_commande,id_produit,quantite,prix_unitaire) VALUES(r.id_commande,r.id_produit,1,r.prix_courant);
    v_n := v_n+1;
  END LOOP;
  IF v_n <> 10000 THEN RAISE_APPLICATION_ERROR(-20010,'Volume insertion inattendu'); END IF;
END;
/
SELECT 'PENDING|'||COUNT(*) FROM lignes_commande;
SELECT 'END|'||TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD"T"HH24:MI:SS.FF6 TZH:TZM') FROM dual;
ROLLBACK;
SELECT 'AFTER_ROLLBACK|'||COUNT(*) FROM lignes_commande;
EXIT SUCCESS ROLLBACK;
