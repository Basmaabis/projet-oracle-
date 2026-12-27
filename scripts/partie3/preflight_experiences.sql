WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET ECHO OFF VERIFY OFF PAGES 1000 LINES 220
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME') con_name FROM dual;
SELECT i.index_name,i.table_name,i.uniqueness,c.column_position,c.column_name FROM user_indexes i JOIN user_ind_columns c ON c.index_name=i.index_name ORDER BY i.index_name,c.column_position;
DECLARE
 n NUMBER;
BEGIN
 SELECT COUNT(*) INTO n FROM user_indexes i WHERE NOT EXISTS (SELECT 1 FROM user_constraints c WHERE c.index_name=i.index_name AND c.constraint_type IN ('P','U')) AND (SELECT COUNT(*) FROM user_ind_columns x WHERE x.index_name=i.index_name)>1;
 IF n<>0 THEN RAISE_APPLICATION_ERROR(-20051,'Index composite experimental present'); END IF;
 SELECT COUNT(*) INTO n FROM user_ind_columns WHERE (index_name='IX_COMMANDES_CLIENT' AND column_name='ID_CLIENT' AND column_position=1) OR (index_name='IX_LIGNES_PRODUIT' AND column_name='ID_PRODUIT' AND column_position=1) OR (index_name='IX_PRODUITS_CATEGORIE' AND column_name='ID_CATEGORIE' AND column_position=1);
 IF n<>3 THEN RAISE_APPLICATION_ERROR(-20052,'Index simple attendu absent'); END IF;
END;
/
PROMPT PREFLIGHT_PASS
EXIT SUCCESS
