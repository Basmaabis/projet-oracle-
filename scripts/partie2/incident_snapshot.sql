SET PAGES 1000 LINES 220 FEEDBACK ON
SET NUMWIDTH 30
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
ALTER SESSION SET CONTAINER=FREEPDB1;
SELECT SYS_EXTRACT_UTC(SYSTIMESTAMP) observed_utc FROM dual;
SELECT 'CLIENTS' table_name,COUNT(*) n FROM commerce_incident.clients
UNION ALL SELECT 'CATEGORIES',COUNT(*) FROM commerce_incident.categories
UNION ALL SELECT 'PRODUITS',COUNT(*) FROM commerce_incident.produits
UNION ALL SELECT 'COMMANDES',COUNT(*) FROM commerce_incident.commandes
UNION ALL SELECT 'LIGNES_COMMANDE',COUNT(*) FROM commerce_incident.lignes_commande
UNION ALL SELECT 'COMMERCE_PROJECT_MARKER',COUNT(*) FROM commerce_incident.commerce_project_marker;
SELECT COUNT(*) constraints_total,SUM(CASE WHEN status='ENABLED' AND validated='VALIDATED' THEN 1 ELSE 0 END) enabled_validated FROM dba_constraints WHERE owner='COMMERCE_INCIDENT';
SELECT 'COMMANDE_CLIENT' test,COUNT(*) orphans FROM commerce_incident.commandes c LEFT JOIN commerce_incident.clients p ON p.id_client=c.id_client WHERE p.id_client IS NULL
UNION ALL SELECT 'LIGNE_COMMANDE',COUNT(*) FROM commerce_incident.lignes_commande l LEFT JOIN commerce_incident.commandes c ON c.id_commande=l.id_commande WHERE c.id_commande IS NULL
UNION ALL SELECT 'LIGNE_PRODUIT',COUNT(*) FROM commerce_incident.lignes_commande l LEFT JOIN commerce_incident.produits p ON p.id_produit=l.id_produit WHERE p.id_produit IS NULL
UNION ALL SELECT 'PRODUIT_CATEGORIE',COUNT(*) FROM commerce_incident.produits p LEFT JOIN commerce_incident.categories c ON c.id_categorie=p.id_categorie WHERE c.id_categorie IS NULL;
SELECT TO_CHAR(c.date_commande,'YYYY-MM') mois,COUNT(DISTINCT c.id_commande) commandes,COUNT(*) lignes,SUM(l.quantite) quantites,SUM(l.quantite*l.prix_unitaire) montant FROM commerce_incident.commandes c JOIN commerce_incident.lignes_commande l ON l.id_commande=c.id_commande GROUP BY TO_CHAR(c.date_commande,'YYYY-MM') ORDER BY 1;
SELECT COUNT(*) missing_or_invalid FROM (SELECT c.id_commande,COUNT(l.id_produit) n,SUM(l.quantite*l.prix_unitaire) total FROM commerce_incident.commandes c LEFT JOIN commerce_incident.lignes_commande l ON l.id_commande=c.id_commande GROUP BY c.id_commande) WHERE n=0 OR total IS NULL OR total<0;
SELECT id_commande,id_client,date_commande,statut FROM commerce_incident.commandes WHERE id_commande>=900000001 ORDER BY id_commande;
EXIT
