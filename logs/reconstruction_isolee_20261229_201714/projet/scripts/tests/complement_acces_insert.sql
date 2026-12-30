SET ECHO OFF VERIFY OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
ACCEPT op_pwd CHAR PROMPT 'Mot de passe APP_OPERATEUR : ' HIDE
SPOOL /scripts/logs/complement_acces_insert.log
CONNECT APP_OPERATEUR/"&&op_pwd"@//localhost:1521/FREEPDB1
UNDEFINE op_pwd
SET ECHO ON
SELECT USER, SYS_CONTEXT('USERENV','CON_NAME') con_name FROM dual;
SELECT COUNT(*) id_deja_present FROM commerce_app.commandes WHERE id_commande=999999901;
INSERT INTO commerce_app.commandes(id_commande,id_client,date_commande,statut)
SELECT 999999901,MIN(id_client),DATE '2025-12-31','EN_ATTENTE' FROM commerce_app.clients;
INSERT INTO commerce_app.lignes_commande(id_commande,id_produit,quantite,prix_unitaire)
SELECT 999999901,id_produit,1,prix_courant FROM commerce_app.produits WHERE id_produit=(SELECT MIN(id_produit) FROM commerce_app.produits);
SELECT COUNT(*) commande_inseree FROM commerce_app.commandes WHERE id_commande=999999901;
SELECT COUNT(*) ligne_inseree FROM commerce_app.lignes_commande WHERE id_commande=999999901;
ROLLBACK;
SELECT COUNT(*) commande_apres_rollback FROM commerce_app.commandes WHERE id_commande=999999901;
SELECT COUNT(*) ligne_apres_rollback FROM commerce_app.lignes_commande WHERE id_commande=999999901;
SPOOL OFF
EXIT SUCCESS
