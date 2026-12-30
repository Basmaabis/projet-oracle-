@@00_garde_app.sql
-- Schéma idempotent pour le schéma applicatif courant.
-- Pas de DROP : protège les données et évite toute suppression implicite.
SET DEFINE OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE
DECLARE
  PROCEDURE ddl_if_missing(p_name VARCHAR2, p_sql VARCHAR2) IS
    n PLS_INTEGER;
  BEGIN
    SELECT COUNT(*) INTO n FROM user_tables WHERE table_name = UPPER(p_name);
    IF n = 0 THEN EXECUTE IMMEDIATE p_sql; END IF;
  END;
BEGIN
  ddl_if_missing('COMMERCE_PROJECT_MARKER', 'CREATE TABLE commerce_project_marker (
    id NUMBER CONSTRAINT pk_commerce_project_marker PRIMARY KEY,
    signature VARCHAR2(80) NOT NULL)');
  ddl_if_missing('CATEGORIES', 'CREATE TABLE categories (
    id_categorie NUMBER(10) CONSTRAINT pk_categories PRIMARY KEY,
    nom VARCHAR2(100) NOT NULL CONSTRAINT uq_categories_nom UNIQUE,
    description VARCHAR2(500))');
  ddl_if_missing('CLIENTS', 'CREATE TABLE clients (
    id_client NUMBER(10) CONSTRAINT pk_clients PRIMARY KEY,
    nom VARCHAR2(100) NOT NULL, prenom VARCHAR2(100) NOT NULL,
    email VARCHAR2(254) NOT NULL CONSTRAINT uq_clients_email UNIQUE,
    date_inscription DATE DEFAULT SYSDATE NOT NULL,
    profil VARCHAR2(20) DEFAULT ''OCCASIONNEL'' NOT NULL,
    CONSTRAINT ck_clients_profil CHECK (profil IN (''GROS'',''REGULIER'',''OCCASIONNEL'')))');
  ddl_if_missing('PRODUITS', 'CREATE TABLE produits (
    id_produit NUMBER(10) CONSTRAINT pk_produits PRIMARY KEY,
    id_categorie NUMBER(10) NOT NULL,
    nom VARCHAR2(150) NOT NULL,
    prix_courant NUMBER(12,2) NOT NULL,
    CONSTRAINT ck_produits_prix CHECK (prix_courant > 0),
    CONSTRAINT fk_produits_categories FOREIGN KEY (id_categorie) REFERENCES categories(id_categorie))');
  ddl_if_missing('COMMANDES', 'CREATE TABLE commandes (
    id_commande NUMBER(10) CONSTRAINT pk_commandes PRIMARY KEY,
    id_client NUMBER(10) NOT NULL,
    date_commande DATE NOT NULL,
    statut VARCHAR2(20) DEFAULT ''EN_ATTENTE'' NOT NULL,
    CONSTRAINT ck_commandes_statut CHECK (statut IN (''EN_ATTENTE'',''PAYEE'',''EXPEDIEE'',''LIVREE'',''ANNULEE'')),
    CONSTRAINT fk_commandes_clients FOREIGN KEY (id_client) REFERENCES clients(id_client))');
  ddl_if_missing('LIGNES_COMMANDE', 'CREATE TABLE lignes_commande (
    id_commande NUMBER(10) NOT NULL,
    id_produit NUMBER(10) NOT NULL,
    quantite NUMBER NOT NULL,
    prix_unitaire NUMBER(12,2) NOT NULL,
    CONSTRAINT pk_lignes_commande PRIMARY KEY (id_commande,id_produit),
    CONSTRAINT ck_lignes_quantite CHECK (quantite > 0 AND quantite=TRUNC(quantite) AND quantite<=99999999),
    CONSTRAINT ck_lignes_prix CHECK (prix_unitaire > 0),
    CONSTRAINT fk_lignes_commandes FOREIGN KEY (id_commande) REFERENCES commandes(id_commande),
    CONSTRAINT fk_lignes_produits FOREIGN KEY (id_produit) REFERENCES produits(id_produit))');
END;
/
-- Marqueur propre au projet, créé uniquement dans le schéma applicatif.
MERGE INTO commerce_project_marker m
USING (SELECT 1 id, 'COMMERCE_SYNTHETIC_V1' signature FROM dual) s
ON (m.id=s.id)
WHEN NOT MATCHED THEN INSERT (id,signature) VALUES (s.id,s.signature);
COMMIT;
-- Index explicites des FKs pour jointures et suppressions parentales.
DECLARE
  PROCEDURE idx(p_name VARCHAR2,p_sql VARCHAR2) IS n NUMBER;
  BEGIN SELECT COUNT(*) INTO n FROM user_indexes WHERE index_name=UPPER(p_name);
    IF n=0 THEN EXECUTE IMMEDIATE p_sql; END IF;
  END;
BEGIN
 idx('ix_produits_categorie','CREATE INDEX ix_produits_categorie ON produits(id_categorie)');
 idx('ix_commandes_client','CREATE INDEX ix_commandes_client ON commandes(id_client)');
 idx('ix_lignes_produit','CREATE INDEX ix_lignes_produit ON lignes_commande(id_produit)');
END;
/
PROMPT Schéma vérifié/créé sans suppression de tables existantes.
