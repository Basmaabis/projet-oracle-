-- Principal : 300 commandes / 900 lignes, juillet 2025 ; voir journaux des six essais.
SET ECHO OFF VERIFY OFF
SET PAGES 100 LINES 180 NUMWIDTH 24
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
@/scripts/scripts/charger_secrets.sql
CONNECT COMMERCE_INCIDENT/"&&incident_pwd"@//localhost:1521/FREEPDB1
UNDEFINE incident_pwd
DECLARE
BEGIN
 IF USER<>'COMMERCE_INCIDENT' OR SYS_CONTEXT('USERENV','CON_NAME')<>'FREEPDB1' THEN
  RAISE_APPLICATION_ERROR(-20085,'COMMERCE_INCIDENT dans FREEPDB1 requis');
 END IF;
END;
/
SET ECHO ON
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME') con_name FROM dual;
INSERT INTO commandes(id_commande,id_client,date_commande,statut)
SELECT 910000000+LEVEL,1,DATE '2025-12-31','PAYEE' FROM dual CONNECT BY LEVEL<=300;
INSERT INTO lignes_commande(id_commande,id_produit,quantite,prix_unitaire)
SELECT c.id_commande,p.id_produit,2,p.prix_courant FROM commandes c CROSS JOIN produits p
WHERE c.id_commande BETWEEN 910000001 AND 910000300 AND p.id_produit IN (1,2,3);
COMMIT;
SELECT id_commande,id_client,date_commande,statut FROM commandes WHERE id_commande BETWEEN 910000001 AND 910000300 ORDER BY id_commande;
SELECT id_commande,id_produit,quantite,prix_unitaire FROM lignes_commande WHERE id_commande BETWEEN 910000001 AND 910000300 ORDER BY id_commande;
SELECT TO_CHAR(SYS_EXTRACT_UTC(SYSTIMESTAMP),'YYYY-MM-DD HH24:MI:SS.FF6') t1_utc FROM dual;
DELETE FROM lignes_commande WHERE id_commande IN (SELECT id_commande FROM commandes WHERE date_commande>=DATE '2025-07-01' AND date_commande<DATE '2025-08-01');
DELETE FROM commandes WHERE date_commande>=DATE '2025-07-01' AND date_commande<DATE '2025-08-01';
COMMIT;
SELECT COUNT(*) commandes_apres_incident FROM commandes;
SELECT COUNT(*) lignes_apres_incident FROM lignes_commande;
SELECT TO_CHAR(SYS_EXTRACT_UTC(SYSTIMESTAMP),'YYYY-MM-DD HH24:MI:SS.FF6') incident_commit_utc FROM dual;
EXIT SUCCESS
