@@00_garde_app.sql
-- Mise à niveau des installations antérieures qui arrondissaient NUMBER(8).
DECLARE n NUMBER;
BEGIN
 SELECT COUNT(*) INTO n FROM user_constraints WHERE constraint_name='CK_LIGNES_QUANTITE'
   AND UPPER(search_condition_vc) LIKE '%TRUNC%';
 IF n=0 THEN
   EXECUTE IMMEDIATE 'ALTER TABLE lignes_commande MODIFY (quantite NUMBER)';
   EXECUTE IMMEDIATE 'ALTER TABLE lignes_commande DROP CONSTRAINT ck_lignes_quantite';
   EXECUTE IMMEDIATE 'ALTER TABLE lignes_commande ADD CONSTRAINT ck_lignes_quantite CHECK (quantite>0 AND quantite=TRUNC(quantite) AND quantite<=99999999)';
 END IF;
END;
/
