-- Les tables RECUP_COMMANDES et RECUP_LIGNES proviennent d'impdp.
INSERT INTO commandes SELECT * FROM recup_commandes
 WHERE date_commande>=DATE '2025-02-01' AND date_commande<DATE '2025-03-01';
INSERT INTO lignes_commande SELECT l.* FROM recup_lignes l JOIN recup_commandes c
 ON c.id_commande=l.id_commande WHERE c.date_commande>=DATE '2025-02-01' AND c.date_commande<DATE '2025-03-01';
COMMIT;
