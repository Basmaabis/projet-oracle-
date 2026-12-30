@@00_garde_app.sql
SET SERVEROUTPUT ON
DECLARE
  failures PLS_INTEGER:=0;
  old_price NUMBER; new_price NUMBER;
  PROCEDURE tester(label_name VARCHAR2, stmt VARCHAR2, expected_code NUMBER) IS
  BEGIN
    SAVEPOINT test_case;
    BEGIN
      EXECUTE IMMEDIATE stmt;
      failures:=failures+1;
      DBMS_OUTPUT.PUT_LINE('FAIL accepté : '||label_name);
    EXCEPTION WHEN OTHERS THEN
      IF SQLCODE=expected_code THEN
        DBMS_OUTPUT.PUT_LINE('PASS '||label_name||' SQLCODE='||SQLCODE);
      ELSE
        failures:=failures+1;
        DBMS_OUTPUT.PUT_LINE('FAIL '||label_name||' '||SQLERRM);
      END IF;
    END;
    ROLLBACK TO test_case;
  END;
BEGIN
  tester('PK client','INSERT INTO clients SELECT * FROM clients WHERE id_client=1',-1);
  tester('FK client','UPDATE commandes SET id_client=999999999 WHERE id_commande=1',-2291);
  tester('email','UPDATE clients SET email=(SELECT email FROM clients WHERE id_client=1) WHERE id_client=2',-1);
  tester('ligne dupliquée','INSERT INTO lignes_commande SELECT * FROM lignes_commande WHERE ROWNUM=1',-1);
  tester('statut','UPDATE commandes SET statut=''INVALIDE'' WHERE id_commande=1',-2290);
  tester('quantité NULL','UPDATE lignes_commande SET quantite=NULL WHERE id_commande=1',-1407);
  tester('quantité zéro','UPDATE lignes_commande SET quantite=0 WHERE id_commande=1',-2290);
  tester('quantité négative','UPDATE lignes_commande SET quantite=-1 WHERE id_commande=1',-2290);
  tester('quantité fractionnaire','UPDATE lignes_commande SET quantite=1.5 WHERE id_commande=1',-2290);
  tester('prix courant','UPDATE produits SET prix_courant=0 WHERE id_produit=1',-2290);
  tester('prix historique','UPDATE lignes_commande SET prix_unitaire=-1 WHERE id_commande=1',-2290);
  tester('date NULL','UPDATE commandes SET date_commande=NULL WHERE id_commande=1',-1407);
  SAVEPOINT historique;
  SELECT prix_unitaire INTO old_price FROM lignes_commande WHERE id_commande=1 AND ROWNUM=1;
  UPDATE produits SET prix_courant=prix_courant+1 WHERE id_produit IN
    (SELECT id_produit FROM lignes_commande WHERE id_commande=1);
  SELECT prix_unitaire INTO new_price FROM lignes_commande WHERE id_commande=1 AND ROWNUM=1;
  IF old_price=new_price THEN DBMS_OUTPUT.PUT_LINE('PASS prix historique');
  ELSE failures:=failures+1; DBMS_OUTPUT.PUT_LINE('FAIL prix historique'); END IF;
  ROLLBACK TO historique;
  IF failures>0 THEN RAISE_APPLICATION_ERROR(-20020,'Tests en échec : '||failures); END IF;
END;
/
ROLLBACK;
