@@00_garde_app.sql
SET LINESIZE 200 PAGESIZE 100 FEEDBACK OFF HEADING ON NUMWIDTH 38
-- Empreinte multiensemble par table, inclut toutes les colonnes métier.
-- SHA-256 par ligne, somme exacte des 15 premiers chiffres hexadécimaux.
SELECT 'CATEGORIES' objet, SUM(TO_NUMBER(SUBSTR(STANDARD_HASH(id_categorie||'|'||nom||'|'||description,'SHA256'),1,15),'XXXXXXXXXXXXXXX')) empreinte FROM categories
UNION ALL SELECT 'CLIENTS',SUM(TO_NUMBER(SUBSTR(STANDARD_HASH(id_client||'|'||nom||'|'||prenom||'|'||email||'|'||TO_CHAR(date_inscription,'YYYYMMDDHH24MISS')||'|'||profil,'SHA256'),1,15),'XXXXXXXXXXXXXXX')) FROM clients
UNION ALL SELECT 'PRODUITS',SUM(TO_NUMBER(SUBSTR(STANDARD_HASH(id_produit||'|'||id_categorie||'|'||nom||'|'||TO_CHAR(prix_courant,'FM9999999990D00','NLS_NUMERIC_CHARACTERS=''.,'''),'SHA256'),1,15),'XXXXXXXXXXXXXXX')) FROM produits
UNION ALL SELECT 'COMMANDES',SUM(TO_NUMBER(SUBSTR(STANDARD_HASH(id_commande||'|'||id_client||'|'||TO_CHAR(date_commande,'YYYYMMDDHH24MISS')||'|'||statut,'SHA256'),1,15),'XXXXXXXXXXXXXXX')) FROM commandes
UNION ALL SELECT 'LIGNES_COMMANDE',SUM(TO_NUMBER(SUBSTR(STANDARD_HASH(id_commande||'|'||id_produit||'|'||quantite||'|'||TO_CHAR(prix_unitaire,'FM9999999990D00','NLS_NUMERIC_CHARACTERS=''.,'''),'SHA256'),1,15),'XXXXXXXXXXXXXXX')) FROM lignes_commande;
