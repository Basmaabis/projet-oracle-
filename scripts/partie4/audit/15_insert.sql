WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET ECHO OFF VERIFY OFF PAGES 1000 LINES 220 LONG 20000 NUMWIDTH 24
SELECT COUNT(*) lignes_avant FROM lignes_commande;
INSERT /* COMPLEMENT_20261221_150730_INSERT */ INTO lignes_commande(id_commande,id_produit,quantite,prix_unitaire)
SELECT x.id_commande,x.id_produit,1,p.prix_courant FROM (SELECT c.id_commande,MIN(p.id_produit) id_produit FROM (SELECT id_commande FROM commandes ORDER BY id_commande FETCH FIRST 10000 ROWS ONLY) c CROSS JOIN produits p WHERE p.id_produit BETWEEN 4991 AND 5000 AND NOT EXISTS (SELECT 1 FROM lignes_commande l WHERE l.id_commande=c.id_commande AND l.id_produit=p.id_produit) GROUP BY c.id_commande) x JOIN produits p ON p.id_produit=x.id_produit;
SELECT COUNT(*) lignes_pendant FROM lignes_commande;
ROLLBACK;
SELECT COUNT(*) lignes_apres_rollback FROM lignes_commande;
EXIT SUCCESS ROLLBACK
