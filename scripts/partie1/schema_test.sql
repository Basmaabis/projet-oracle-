-- Objets de validation isolés dans COMMERCE_TEST.
SET SERVEROUTPUT ON
SET DEFINE OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE
BEGIN
  IF SYS_CONTEXT('USERENV','SESSION_USER')<>'COMMERCE_TEST'
     OR SYS_CONTEXT('USERENV','CON_NAME')<>'FREEPDB1' THEN
    RAISE_APPLICATION_ERROR(-20010,'Connexion requise: COMMERCE_TEST dans FREEPDB1');
  END IF;
END;
/
CREATE TABLE categories (
  id_categorie NUMBER(10) CONSTRAINT pk_categories PRIMARY KEY,
  nom VARCHAR2(100) NOT NULL CONSTRAINT uq_categories_nom UNIQUE,
  description VARCHAR2(500));
CREATE TABLE clients (
  id_client NUMBER(10) CONSTRAINT pk_clients PRIMARY KEY,
  nom VARCHAR2(100) NOT NULL, prenom VARCHAR2(100) NOT NULL,
  email VARCHAR2(254) NOT NULL CONSTRAINT uq_clients_email UNIQUE,
  date_inscription DATE DEFAULT SYSDATE NOT NULL,
  profil VARCHAR2(20) DEFAULT 'OCCASIONNEL' NOT NULL,
  CONSTRAINT ck_clients_profil CHECK (profil IN ('GROS','REGULIER','OCCASIONNEL')));
CREATE TABLE produits (
  id_produit NUMBER(10) CONSTRAINT pk_produits PRIMARY KEY,
  id_categorie NUMBER(10) NOT NULL,
  nom VARCHAR2(150) NOT NULL,
  prix_courant NUMBER(12,2) NOT NULL,
  CONSTRAINT ck_produits_prix CHECK (prix_courant>0),
  CONSTRAINT fk_produits_categories FOREIGN KEY (id_categorie) REFERENCES categories(id_categorie));
CREATE TABLE commandes (
  id_commande NUMBER(10) CONSTRAINT pk_commandes PRIMARY KEY,
  id_client NUMBER(10) NOT NULL,
  date_commande DATE NOT NULL,
  statut VARCHAR2(20) DEFAULT 'EN_ATTENTE' NOT NULL,
  CONSTRAINT ck_commandes_statut CHECK (statut IN ('EN_ATTENTE','PAYEE','EXPEDIEE','LIVREE','ANNULEE')),
  CONSTRAINT fk_commandes_clients FOREIGN KEY (id_client) REFERENCES clients(id_client));
CREATE TABLE lignes_commande (
  id_commande NUMBER(10) NOT NULL,
  id_produit NUMBER(10) NOT NULL,
  quantite NUMBER NOT NULL,
  prix_unitaire NUMBER(12,2) NOT NULL,
  CONSTRAINT pk_lignes_commande PRIMARY KEY (id_commande,id_produit),
  CONSTRAINT ck_lignes_quantite CHECK (quantite>0 AND quantite=TRUNC(quantite) AND quantite<=99999999),
  CONSTRAINT ck_lignes_prix CHECK (prix_unitaire>0),
  CONSTRAINT fk_lignes_commandes FOREIGN KEY (id_commande) REFERENCES commandes(id_commande),
  CONSTRAINT fk_lignes_produits FOREIGN KEY (id_produit) REFERENCES produits(id_produit));
CREATE INDEX ix_produits_categorie ON produits(id_categorie);
CREATE INDEX ix_commandes_client_date ON commandes(id_client,date_commande);
CREATE INDEX ix_lignes_produit ON lignes_commande(id_produit);
CREATE TABLE commerce_project_marker(id NUMBER CONSTRAINT pk_commerce_project_marker PRIMARY KEY,signature VARCHAR2(80) NOT NULL);
INSERT INTO commerce_project_marker VALUES(1,'COMMERCE_TEST_SYNTHETIC_V2');
COMMIT;
