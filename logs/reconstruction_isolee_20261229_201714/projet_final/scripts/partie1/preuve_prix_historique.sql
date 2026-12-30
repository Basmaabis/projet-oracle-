-- Essai transactionnel COMMERCE_TEST. Le changement de prix est annulé.
SET SERVEROUTPUT ON
SET LINESIZE 180 PAGESIZE 50
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
DECLARE
  v_before NUMBER;
  v_after NUMBER;
  v_updated NUMBER;
BEGIN
  IF SYS_CONTEXT('USERENV','CON_NAME')<>'FREEPDB1'
     OR SYS_CONTEXT('USERENV','SESSION_USER')<>'COMMERCE_TEST' THEN
    RAISE_APPLICATION_ERROR(-20010,'Connexion requise: COMMERCE_TEST dans FREEPDB1');
  END IF;
  SELECT COUNT(*) INTO v_before FROM lignes_commande l JOIN produits p ON p.id_produit=l.id_produit
   WHERE l.prix_unitaire<>p.prix_courant;
  DBMS_OUTPUT.PUT_LINE('MISMATCH_PRIX_INITIAL='||v_before);
  UPDATE produits SET prix_courant=prix_courant+1 WHERE id_produit=1;
  v_updated:=SQL%ROWCOUNT;
  SELECT COUNT(*) INTO v_after FROM lignes_commande l JOIN produits p ON p.id_produit=l.id_produit
   WHERE l.id_produit=1 AND l.prix_unitaire<>p.prix_courant;
  DBMS_OUTPUT.PUT_LINE('PRODUITS_MODIFIES='||v_updated);
  DBMS_OUTPUT.PUT_LINE('MISMATCH_APRES_MAJ_PRIX_COURANT='||v_after);
  FOR r IN (SELECT l.id_commande,l.id_produit,l.prix_unitaire,p.prix_courant
              FROM lignes_commande l JOIN produits p ON p.id_produit=l.id_produit
             WHERE l.id_produit=1 AND l.prix_unitaire<>p.prix_courant
             ORDER BY l.id_commande FETCH FIRST 5 ROWS ONLY) LOOP
    DBMS_OUTPUT.PUT_LINE('EXEMPLE | commande='||r.id_commande||' produit='||r.id_produit||
      ' prix_historique='||TO_CHAR(r.prix_unitaire,'FM9999999990D00','NLS_NUMERIC_CHARACTERS=''.,''')||
      ' prix_courant='||TO_CHAR(r.prix_courant,'FM9999999990D00','NLS_NUMERIC_CHARACTERS=''.,'''));
  END LOOP;
  ROLLBACK;
  SELECT COUNT(*) INTO v_after FROM lignes_commande l JOIN produits p ON p.id_produit=l.id_produit
   WHERE l.prix_unitaire<>p.prix_courant;
  DBMS_OUTPUT.PUT_LINE('MISMATCH_APRES_ROLLBACK='||v_after);
END;
/
