@@recup_snapshot.sql
SELECT COUNT(*) lignes_orphelines FROM lignes_commande l WHERE
 NOT EXISTS (SELECT 1 FROM commandes c WHERE c.id_commande=l.id_commande)
 OR NOT EXISTS (SELECT 1 FROM produits p WHERE p.id_produit=l.id_produit);
SELECT status,validated,COUNT(*) nb FROM user_constraints
 WHERE table_name IN ('CLIENTS','CATEGORIES','PRODUITS','COMMANDES','LIGNES_COMMANDE')
 GROUP BY status,validated;
