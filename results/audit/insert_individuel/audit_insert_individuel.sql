SET ECHO OFF VERIFY OFF SERVEROUTPUT ON
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
  v_debut TIMESTAMP WITH TIME ZONE;
  v_fin TIMESTAMP WITH TIME ZONE;
  v_avant NUMBER;
  v_apres NUMBER;
  v_n NUMBER := 0;
BEGIN
  IF USER <> 'COMMERCE_INCIDENT' OR SYS_CONTEXT('USERENV','CON_NAME') <> 'FREEPDB1' THEN
    RAISE_APPLICATION_ERROR(-20001,'Contexte interdit');
  END IF;
  SELECT COUNT(*) INTO v_avant FROM lignes_commande;
  DBMS_OUTPUT.PUT_LINE('LIGNES_AVANT='||v_avant);
  v_debut := SYSTIMESTAMP;
  FOR r IN (
    SELECT x.id_commande,x.id_produit,p.prix_courant
    FROM (
      SELECT c.id_commande,MIN(p.id_produit) id_produit
      FROM (SELECT id_commande FROM commandes ORDER BY id_commande FETCH FIRST 10000 ROWS ONLY) c
      CROSS JOIN produits p
      WHERE p.id_produit BETWEEN 4991 AND 5000
        AND NOT EXISTS (SELECT 1 FROM lignes_commande l WHERE l.id_commande=c.id_commande AND l.id_produit=p.id_produit)
      GROUP BY c.id_commande
    ) x JOIN produits p ON p.id_produit=x.id_produit ORDER BY x.id_commande
  ) LOOP
    INSERT /* AUDIT_B_INDIVIDUEL_20261221_FINAL */ INTO lignes_commande
      (id_commande,id_produit,quantite,prix_unitaire)
    VALUES(r.id_commande,r.id_produit,1,r.prix_courant);
    v_n := v_n+1;
  END LOOP;
  v_fin := SYSTIMESTAMP;
  SELECT COUNT(*) INTO v_apres FROM lignes_commande;
  DBMS_OUTPUT.PUT_LINE('DEBUT='||TO_CHAR(v_debut,'YYYY-MM-DD"T"HH24:MI:SS.FF6 TZH:TZM'));
  DBMS_OUTPUT.PUT_LINE('FIN='||TO_CHAR(v_fin,'YYYY-MM-DD"T"HH24:MI:SS.FF6 TZH:TZM'));
  DBMS_OUTPUT.PUT_LINE('DUREE='||TO_CHAR(v_fin-v_debut));
  DBMS_OUTPUT.PUT_LINE('INSERT_INDIVIDUELS='||v_n);
  DBMS_OUTPUT.PUT_LINE('LIGNES_PENDANT='||v_apres);
  ROLLBACK;
  SELECT COUNT(*) INTO v_apres FROM lignes_commande;
  DBMS_OUTPUT.PUT_LINE('LIGNES_APRES_ROLLBACK='||v_apres);
  IF v_n<>10000 OR v_apres<>v_avant THEN
    RAISE_APPLICATION_ERROR(-20002,'Verification de volume echouee');
  END IF;
EXCEPTION WHEN OTHERS THEN
  ROLLBACK;
  RAISE;
END;
/
