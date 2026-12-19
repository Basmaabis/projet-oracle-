-- Chargement déterministe ensembliste, sans suppression automatique.
-- Distribution des ventes : produits 1-1000 reçoivent 17 unités par ligne,
-- autres produits 1 unité. À trois lignes distinctes par commande, les 20 %
-- de produits les plus populaires reçoivent la majorité des quantités.
-- Saisonnalité : 35 % des commandes sont placées en juillet, 35 % en décembre,
-- solde réparti sur les autres mois. Clients 1-10 = gros clients (au moins
-- 200 commandes en COMPLET via affectation cyclique dédiée). 5 % annulées.
-- Graine documentée : 23042024. Les données dérivables de séquences sont
-- déterministes. La graine fixe la variation contrôlée des prix.
@@00_garde_app.sql
SET SERVEROUTPUT ON
SET DEFINE ON
WHENEVER SQLERROR EXIT SQL.SQLCODE
DECLARE
  v_mode VARCHAR2(20) := UPPER('&&RUN_MODE');
  n_clients PLS_INTEGER; n_cat PLS_INTEGER; n_prod PLS_INTEGER;
  n_cmd PLS_INTEGER; n_lignes PLS_INTEGER;
  n PLS_INTEGER;
  started_at PLS_INTEGER := DBMS_UTILITY.GET_TIME;
BEGIN
  IF v_mode='COMPLET' THEN
    n_clients:=20000; n_cat:=30; n_prod:=5000; n_cmd:=200000; n_lignes:=600000;
  ELSIF v_mode='TEST' THEN
    n_clients:=100; n_cat:=20; n_prod:=100; n_cmd:=500; n_lignes:=1500;
  ELSE RAISE_APPLICATION_ERROR(-20001,'Mode attendu TEST ou COMPLET'); END IF;
  SELECT COUNT(*) INTO n FROM clients;
  IF n>0 THEN RAISE_APPLICATION_ERROR(-20002,'Schéma non vide. Aucun effacement automatique.'); END IF;
  SELECT COUNT(*) INTO n FROM categories; IF n>0 THEN RAISE_APPLICATION_ERROR(-20002,'Schéma non vide.'); END IF;
  SELECT COUNT(*) INTO n FROM produits; IF n>0 THEN RAISE_APPLICATION_ERROR(-20002,'Schéma non vide.'); END IF;
  SELECT COUNT(*) INTO n FROM commandes; IF n>0 THEN RAISE_APPLICATION_ERROR(-20002,'Schéma non vide.'); END IF;
  SELECT COUNT(*) INTO n FROM lignes_commande; IF n>0 THEN RAISE_APPLICATION_ERROR(-20002,'Schéma non vide.'); END IF;
  DBMS_RANDOM.SEED(23042024);
  INSERT INTO categories SELECT LEVEL,'Categorie '||LEVEL,'Catégorie générée'
    FROM dual CONNECT BY LEVEL<=n_cat;
  INSERT INTO clients
  SELECT LEVEL,'Nom'||LEVEL,'Prenom'||LEVEL,'client'||LEVEL||'@example.test',
         DATE '2020-01-01'+MOD(LEVEL*17,2000),
         CASE WHEN LEVEL<=10 THEN 'GROS' WHEN MOD(LEVEL,100)<35 THEN 'REGULIER' ELSE 'OCCASIONNEL' END
  FROM dual CONNECT BY LEVEL<=n_clients;
  INSERT INTO produits
  SELECT LEVEL,1+MOD(LEVEL-1,n_cat),'Produit '||LEVEL,
         ROUND(5+DBMS_RANDOM.VALUE(0,995),2)
  FROM dual CONNECT BY LEVEL<=n_prod;
  INSERT INTO commandes
  SELECT LEVEL,
         CASE WHEN LEVEL<=n_cmd*0.50 THEN 1+MOD(LEVEL-1,10)
              ELSE 11+MOD(LEVEL-1,n_clients-10) END,
         CASE WHEN MOD(LEVEL,20)<7 THEN
                DATE '2024-07-01'+MOD(LEVEL,31)
              WHEN MOD(LEVEL,20)<14 THEN
                DATE '2024-12-01'+MOD(LEVEL,31)
              ELSE DATE '2024-01-01'+MOD(LEVEL*37,730) END,
         CASE WHEN MOD(LEVEL,20)=0 THEN 'ANNULEE'
              WHEN MOD(LEVEL,20)<8 THEN 'EN_ATTENTE'
              WHEN MOD(LEVEL,20)<13 THEN 'PAYEE'
              WHEN MOD(LEVEL,20)<17 THEN 'EXPEDIEE' ELSE 'LIVREE' END
  FROM dual CONNECT BY LEVEL<=n_cmd;
  -- Une ligne par commande et décalage, les trois rangs restent distincts
  -- car n_prod >= 3 et les offsets sont 0,1,2.
  INSERT INTO lignes_commande(id_commande,id_produit,quantite,prix_unitaire)
  SELECT c.id_commande, p.id_produit,
         CASE WHEN p.id_produit<=CEIL(n_prod*0.2) THEN 17 ELSE 1 END,
         p.prix_courant
  FROM commandes c
  CROSS JOIN (SELECT LEVEL rang FROM dual CONNECT BY LEVEL<=3) r
  JOIN produits p ON p.id_produit=MOD(c.id_commande*17+r.rang-1,n_prod)+1;
  SELECT COUNT(*) INTO n FROM lignes_commande;
  IF n<n_lignes THEN RAISE_APPLICATION_ERROR(-20003,'Volume insuffisant de lignes: '||n); END IF;
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('DUREE_CHARGEMENT_SECONDES='||TO_CHAR((DBMS_UTILITY.GET_TIME-started_at)/100,'FM9999990D00'));
  DBMS_OUTPUT.PUT_LINE('Chargement '||v_mode||' réussi. Clients='||n_clients||', catégories='||n_cat||', produits='||n_prod||', commandes='||n_cmd||', lignes='||n);
END;
/
