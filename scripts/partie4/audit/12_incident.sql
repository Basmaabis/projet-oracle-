WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET ECHO OFF VERIFY OFF PAGES 1000 LINES 220 LONG 20000 NUMWIDTH 24
SELECT COUNT(*) commandes_avant FROM commandes;
SELECT COUNT(*) lignes_avant FROM lignes_commande;
DELETE /* COMPLEMENT_20261221_150730_LIGNES */ FROM lignes_commande WHERE id_commande IN (SELECT id_commande FROM commandes WHERE date_commande>=DATE '2024-01-01' AND date_commande<DATE '2024-02-01');
DELETE /* COMPLEMENT_20261221_150730_COMMANDES */ FROM commandes WHERE date_commande>=DATE '2024-01-01' AND date_commande<DATE '2024-02-01';
COMMIT;
SELECT COUNT(*) commandes_apres FROM commandes;
SELECT COUNT(*) lignes_apres FROM lignes_commande;
EXIT SUCCESS ROLLBACK
