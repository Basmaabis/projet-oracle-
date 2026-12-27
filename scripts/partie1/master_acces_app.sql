-- Session propriétaire distincte, après préparation des rôles par SYSDBA.
@@00_garde_app.sql
DECLARE n NUMBER;
BEGIN
  SELECT COUNT(*) INTO n FROM session_privs WHERE privilege='CREATE VIEW';
  IF n=0 THEN RAISE_APPLICATION_ERROR(-20034,'CREATE VIEW temporaire requis avant cette phase'); END IF;
END;
/
CREATE OR REPLACE VIEW v_rpt_commandes AS
SELECT id_commande,id_client,date_commande,statut FROM commandes;
CREATE OR REPLACE VIEW v_rpt_lignes AS
SELECT c.id_commande,c.date_commande,c.statut,p.id_categorie,
       l.id_produit,l.quantite,l.prix_unitaire
FROM lignes_commande l JOIN commandes c ON c.id_commande=l.id_commande
JOIN produits p ON p.id_produit=l.id_produit;
GRANT SELECT ON clients TO role_operateur;
GRANT SELECT ON produits TO role_operateur;
GRANT SELECT, INSERT ON commandes TO role_operateur;
GRANT SELECT, INSERT ON lignes_commande TO role_operateur;
GRANT UPDATE(statut) ON commandes TO role_operateur;
GRANT SELECT ON v_rpt_commandes TO role_reporting;
GRANT SELECT ON v_rpt_lignes TO role_reporting;
PROMPT HABILITATIONS_APPLICATIVES_TERMINEES
