-- Simulation autorisée pour février 2025. Vérifier le dump avant cette étape.
DELETE FROM lignes_commande WHERE id_commande IN
 (SELECT id_commande FROM commandes WHERE date_commande>=DATE '2025-02-01' AND date_commande<DATE '2025-03-01');
DELETE FROM commandes WHERE date_commande>=DATE '2025-02-01' AND date_commande<DATE '2025-03-01';
COMMIT;
