-- Trois commandes synthétiques après T0, dans le mois simulé.
DECLARE base_id NUMBER;
BEGIN
 SELECT MAX(id_commande) INTO base_id FROM commandes;
 INSERT INTO commandes(id_commande,id_client,date_commande,statut)
 SELECT base_id+LEVEL,1,DATE '2025-02-15','EN_ATTENTE' FROM dual CONNECT BY LEVEL<=3;
 INSERT INTO lignes_commande(id_commande,id_produit,quantite,prix_unitaire)
 SELECT c.id_commande,p.id_produit,1,p.prix_courant FROM commandes c CROSS JOIN produits p
 WHERE c.id_commande BETWEEN base_id+1 AND base_id+3 AND p.id_produit IN (1,2,3);
 COMMIT;
 DBMS_OUTPUT.PUT_LINE('Ajout : commandes '||(base_id+1)||' à '||(base_id+3));
END;
/
