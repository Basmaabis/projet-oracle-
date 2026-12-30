-- Générateur v2 reproductible. À lancer dans un schéma projet vide.
SET SERVEROUTPUT ON
SET DEFINE ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
DECLARE
  v_mode       VARCHAR2(20) := UPPER('&&RUN_MODE');
  n_clients    PLS_INTEGER;
  n_categories PLS_INTEGER := 30;
  n_products   PLS_INTEGER := 5000;
  n_orders     PLS_INTEGER;
  n_occasions  PLS_INTEGER;
  n_regulars   PLS_INTEGER;
  n_lines      PLS_INTEGER := 0;
  v_total      PLS_INTEGER := 0;
  v_remaining  PLS_INTEGER;
  v_weight_sum NUMBER := 0;
  v_cut        NUMBER;
  v_month_draw NUMBER;
  v_month      PLS_INTEGER;
  v_month_start DATE;
  v_month_total NUMBER := 0;
  v_category_id PLS_INTEGER;
  v_category_max PLS_INTEGER;
  v_source_category PLS_INTEGER;
  v_product_to_move PLS_INTEGER;
  v_tied PLS_INTEGER;
  v_best_sales NUMBER;
  v_tolerance NUMBER;
  v_day        PLS_INTEGER;
  v_days       PLS_INTEGER;
  v_line_count PLS_INTEGER;
  v_prod_id    PLS_INTEGER;
  v_attempts   PLS_INTEGER;
  v_found      BOOLEAN;
  v_t0         PLS_INTEGER := DBMS_UTILITY.GET_TIME;

  TYPE int_tab IS TABLE OF PLS_INTEGER INDEX BY PLS_INTEGER;
  TYPE num_tab IS TABLE OF NUMBER INDEX BY PLS_INTEGER;
  TYPE client_rows IS TABLE OF clients%ROWTYPE INDEX BY PLS_INTEGER;
  TYPE product_rows IS TABLE OF produits%ROWTYPE INDEX BY PLS_INTEGER;
  TYPE order_rows IS TABLE OF commandes%ROWTYPE INDEX BY PLS_INTEGER;
  TYPE line_rows IS TABLE OF lignes_commande%ROWTYPE INDEX BY PLS_INTEGER;
  v_client_orders int_tab;
  v_order_client  int_tab;
  v_weights       num_tab;
  v_cumulative    num_tab;
  v_month_weights num_tab;
  v_month_cum     num_tab;
  v_category_count int_tab;
  v_category_sales num_tab;
  v_tied_categories int_tab;
  v_products      product_rows;
  v_clients       client_rows;
  v_orders        order_rows;
  v_lines         line_rows;
  v_used          int_tab;
  v_batch_first   PLS_INTEGER;
  v_batch_last    PLS_INTEGER;
  v_batch_line_n  PLS_INTEGER;
  v_low           PLS_INTEGER;
  v_high          PLS_INTEGER;
  v_mid           PLS_INTEGER;
  v_rand          NUMBER;
  v_price_factor  NUMBER;
BEGIN
  IF SYS_CONTEXT('USERENV','CON_NAME') <> 'FREEPDB1'
     OR SYS_CONTEXT('USERENV','SESSION_USER') NOT IN ('COMMERCE_TEST','COMMERCE_APP') THEN
    RAISE_APPLICATION_ERROR(-20010,'Connexion requise dans FREEPDB1 en COMMERCE_TEST ou COMMERCE_APP');
  END IF;
  IF v_mode='TEST' THEN
    n_clients:=20000; n_orders:=100000;
  ELSIF v_mode='COMPLET' THEN
    n_clients:=20000; n_orders:=200000;
  ELSE
    RAISE_APPLICATION_ERROR(-20001,'Mode attendu TEST ou COMPLET');
  END IF;
  FOR t IN (SELECT table_name FROM user_tables
             WHERE table_name IN ('CLIENTS','CATEGORIES','PRODUITS','COMMANDES','LIGNES_COMMANDE')) LOOP
    DECLARE n NUMBER; BEGIN
      EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM '||t.table_name INTO n;
      IF n<>0 THEN RAISE_APPLICATION_ERROR(-20002,'Table non vide, aucun effacement automatique: '||t.table_name); END IF;
    END;
  END LOOP;

  DBMS_RANDOM.SEED(23042024);
  n_occasions:=13000;
  n_regulars:=n_clients-10-n_occasions;
  FOR i IN 1..n_clients LOOP v_client_orders(i):=0; END LOOP;
  -- Dix gros clients avec un volume borné entre 200 et 900.
  FOR i IN 1..10 LOOP
    v_client_orders(i):=TRUNC(DBMS_RANDOM.VALUE(200,901));
    v_total:=v_total+v_client_orders(i);
  END LOOP;
  -- Les occasionnels ont chacun de une à quatre commandes.
  FOR i IN 11..(10+n_occasions) LOOP
    v_client_orders(i):=TRUNC(DBMS_RANDOM.VALUE(1,5));
    v_total:=v_total+v_client_orders(i);
  END LOOP;
  -- Chaque régulier a quatre commandes de base. Le reliquat suit des poids continus.
  FOR i IN (11+n_occasions)..n_clients LOOP
    v_client_orders(i):=4;
    v_total:=v_total+4;
    v_weights(i):=POWER(DBMS_RANDOM.VALUE(0,1),1.5);
    v_weight_sum:=v_weight_sum+v_weights(i);
  END LOOP;
  v_remaining:=n_orders-v_total;
  IF v_remaining<0 THEN RAISE_APPLICATION_ERROR(-20003,'Le profil minimal dépasse le total de commandes'); END IF;
  v_total:=0;
  FOR i IN (11+n_occasions)..n_clients LOOP
    v_cut:=v_remaining*v_weights(i)/v_weight_sum;
    v_client_orders(i):=v_client_orders(i)+TRUNC(v_cut);
    v_total:=v_total+TRUNC(v_cut);
  END LOOP;
  v_total:=0;
  FOR i IN 1..n_clients LOOP v_total:=v_total+v_client_orders(i); END LOOP;
  v_remaining:=n_orders-v_total;
  FOR i IN 1..v_remaining LOOP
    v_prod_id:=11+n_occasions+TRUNC(DBMS_RANDOM.VALUE(0,n_regulars));
    v_client_orders(v_prod_id):=v_client_orders(v_prod_id)+1;
  END LOOP;

  FOR i IN 1..n_categories LOOP
    INSERT INTO categories(id_categorie,nom,description)
    VALUES(i,'Categorie '||i,'Catégorie synthétique v2');
  END LOOP;
  FOR i IN 1..n_clients LOOP
    v_clients(i).id_client:=i;
    v_clients(i).nom:='Nom'||i;
    v_clients(i).prenom:='Prenom'||i;
    v_clients(i).email:='client'||i||'@example.test';
    v_clients(i).date_inscription:=DATE '2020-01-01'+TRUNC(DBMS_RANDOM.VALUE(0,2000));
    IF v_client_orders(i) BETWEEN 200 AND 900 THEN v_clients(i).profil:='GROS';
    ELSIF v_client_orders(i)<=4 THEN v_clients(i).profil:='OCCASIONNEL';
    ELSE v_clients(i).profil:='REGULIER'; END IF;
  END LOOP;
  FORALL i IN 1..n_clients INSERT INTO clients VALUES v_clients(i);

  -- Poids de popularité continus de type Zipf, graine fixe.
  v_weight_sum:=0;
  v_category_max:=CEIL(n_products/n_categories);
  FOR c IN 1..n_categories LOOP v_category_count(c):=0; v_category_sales(c):=0; END LOOP;
  FOR i IN 1..n_products LOOP
    v_weights(i):=1/POWER(i,0.8);
    v_best_sales:=NULL;
    FOR c IN 1..n_categories LOOP
      IF v_category_count(c)<v_category_max AND (v_best_sales IS NULL OR v_category_sales(c)<v_best_sales) THEN
        v_best_sales:=v_category_sales(c);
      END IF;
    END LOOP;
    v_tied:=0;
    v_tolerance:=v_weights(i)*0.05;
    FOR c IN 1..n_categories LOOP
      IF v_category_count(c)<v_category_max AND v_category_sales(c)<=v_best_sales+v_tolerance THEN
        v_tied:=v_tied+1; v_tied_categories(v_tied):=c;
      END IF;
    END LOOP;
    v_category_id:=v_tied_categories(TRUNC(DBMS_RANDOM.VALUE(1,v_tied+1)));
    v_products(i).id_produit:=i;
    v_products(i).id_categorie:=v_category_id;
    v_products(i).nom:='Produit '||i;
    v_products(i).prix_courant:=ROUND(5+DBMS_RANDOM.VALUE(0,995),2);
    v_category_count(v_category_id):=v_category_count(v_category_id)+1;
    v_category_sales(v_category_id):=v_category_sales(v_category_id)+v_weights(i);
    v_weight_sum:=v_weight_sum+v_weights(i);
    v_cumulative(i):=v_weight_sum;
  END LOOP;
  -- Rééquilibre le nombre de références sans déplacer les produits populaires.
  FOR c IN 1..n_categories LOOP
    WHILE v_category_count(c)<FLOOR(n_products/n_categories) LOOP
      v_source_category:=NULL; v_best_sales:=-1;
      FOR d IN 1..n_categories LOOP
        IF v_category_count(d)>FLOOR(n_products/n_categories) AND v_category_sales(d)>v_best_sales THEN
          v_source_category:=d; v_best_sales:=v_category_sales(d);
        END IF;
      END LOOP;
      IF v_source_category IS NULL THEN RAISE_APPLICATION_ERROR(-20007,'Rééquilibrage de catégories impossible'); END IF;
      v_product_to_move:=NULL;
      FOR i IN REVERSE 1..n_products LOOP
        IF v_products(i).id_categorie=v_source_category THEN v_product_to_move:=i; EXIT; END IF;
      END LOOP;
      IF v_product_to_move IS NULL THEN RAISE_APPLICATION_ERROR(-20008,'Produit à déplacer introuvable'); END IF;
      v_products(v_product_to_move).id_categorie:=c;
      v_category_count(v_source_category):=v_category_count(v_source_category)-1;
      v_category_sales(v_source_category):=v_category_sales(v_source_category)-v_weights(v_product_to_move);
      v_category_count(c):=v_category_count(c)+1;
      v_category_sales(c):=v_category_sales(c)+v_weights(v_product_to_move);
    END LOOP;
  END LOOP;
  FORALL i IN 1..n_products INSERT INTO produits VALUES v_products(i);

  -- Poids mensuels 1.0, avec juillet et décembre à 2.5 sur les deux années.
  v_month_total:=0;
  FOR i IN 1..24 LOOP
    IF i IN (7,12,19,24) THEN v_month_weights(i):=2.5;
    ELSE v_month_weights(i):=1; END IF;
    v_month_total:=v_month_total+v_month_weights(i);
    v_month_cum(i):=v_month_total;
  END LOOP;

  -- Affectations client répétées selon les volumes ci-dessus, puis mélange déterministe.
  v_total:=0;
  FOR i IN 1..n_clients LOOP
    FOR j IN 1..v_client_orders(i) LOOP
      v_total:=v_total+1; v_order_client(v_total):=i;
    END LOOP;
  END LOOP;
  IF v_total<>n_orders THEN RAISE_APPLICATION_ERROR(-20004,'Nombre de commandes calculé incorrect'); END IF;
  FOR i IN REVERSE 2..n_orders LOOP
    v_prod_id:=TRUNC(DBMS_RANDOM.VALUE(1,i+1));
    v_cut:=v_order_client(i);
    v_order_client(i):=v_order_client(v_prod_id);
    v_order_client(v_prod_id):=v_cut;
  END LOOP;

  FOR i IN 1..n_orders LOOP
    v_orders(i).id_commande:=i;
    v_orders(i).id_client:=v_order_client(i);
    IF i=1 THEN
      v_orders(i).date_commande:=DATE '2024-01-01';
    ELSIF i=2 THEN
      v_orders(i).date_commande:=DATE '2025-12-31';
    ELSE
      v_month_draw:=DBMS_RANDOM.VALUE(0,v_month_total);
      v_month:=1;
      WHILE v_month<24 AND v_month_draw>v_month_cum(v_month) LOOP v_month:=v_month+1; END LOOP;
      v_month_start:=ADD_MONTHS(DATE '2024-01-01',v_month-1);
      v_days:=TO_NUMBER(TO_CHAR(LAST_DAY(v_month_start),'DD'));
      v_day:=TRUNC(DBMS_RANDOM.VALUE(1,v_days+1));
      v_orders(i).date_commande:=v_month_start+v_day-1;
    END IF;
    IF DBMS_RANDOM.VALUE(0,1)<0.05 THEN
      v_orders(i).statut:='ANNULEE';
    ELSE
      v_rand:=DBMS_RANDOM.VALUE(0,1);
      v_cut:=DATE '2025-12-31'-v_orders(i).date_commande;
      IF v_cut>=365 THEN
        IF v_rand<0.75 THEN v_orders(i).statut:='LIVREE';
        ELSIF v_rand<0.90 THEN v_orders(i).statut:='EXPEDIEE';
        ELSIF v_rand<0.98 THEN v_orders(i).statut:='PAYEE';
        ELSE v_orders(i).statut:='EN_ATTENTE'; END IF;
      ELSIF v_cut>=60 THEN
        IF v_rand<0.45 THEN v_orders(i).statut:='LIVREE';
        ELSIF v_rand<0.75 THEN v_orders(i).statut:='EXPEDIEE';
        ELSIF v_rand<0.95 THEN v_orders(i).statut:='PAYEE';
        ELSE v_orders(i).statut:='EN_ATTENTE'; END IF;
      ELSE
        IF v_rand<0.45 THEN v_orders(i).statut:='EN_ATTENTE';
        ELSIF v_rand<0.80 THEN v_orders(i).statut:='PAYEE';
        ELSE v_orders(i).statut:='EXPEDIEE'; END IF;
      END IF;
    END IF;
  END LOOP;
  FORALL i IN 1..n_orders INSERT INTO commandes VALUES v_orders(i);

  -- Trois à six lignes par commande. Tirage pondéré sans remise, donc sans doublon.
  FOR v_batch_first IN 1..n_orders LOOP
    IF MOD(v_batch_first-1,10000)=0 THEN
      v_lines.DELETE; v_batch_line_n:=0;
      v_batch_last:=LEAST(v_batch_first+9999,n_orders);
    END IF;
    v_line_count:=3+TRUNC(DBMS_RANDOM.VALUE(0,4));
    v_used.DELETE;
    FOR j IN 1..v_line_count LOOP
      v_attempts:=0;
      LOOP
        v_attempts:=v_attempts+1;
        v_rand:=DBMS_RANDOM.VALUE(0,v_weight_sum);
        v_low:=1; v_high:=n_products;
        WHILE v_low<v_high LOOP
          v_mid:=TRUNC((v_low+v_high)/2);
          IF v_rand<=v_cumulative(v_mid) THEN v_high:=v_mid; ELSE v_low:=v_mid+1; END IF;
        END LOOP;
        v_prod_id:=v_low;
        v_found:=FALSE;
        FOR k IN 1..j-1 LOOP IF v_used(k)=v_prod_id THEN v_found:=TRUE; END IF; END LOOP;
        EXIT WHEN NOT v_found;
        IF v_attempts>100 THEN RAISE_APPLICATION_ERROR(-20005,'Tirage produit distinct impossible'); END IF;
      END LOOP;
      v_used(j):=v_prod_id;
      v_batch_line_n:=v_batch_line_n+1;
      v_lines(v_batch_line_n).id_commande:=v_batch_first;
      v_lines(v_batch_line_n).id_produit:=v_prod_id;
      v_lines(v_batch_line_n).quantite:=TRUNC(DBMS_RANDOM.VALUE(1,6));
      -- Prix historique déterministe, croissant avec la date et strictement inférieur au prix courant.
      v_price_factor:=0.90+0.10*((v_orders(v_batch_first).date_commande-DATE '2024-01-01')/
        (DATE '2025-12-31'-DATE '2024-01-01'));
      v_lines(v_batch_line_n).prix_unitaire:=LEAST(
        CEIL(v_products(v_prod_id).prix_courant*v_price_factor*100)/100,
        v_products(v_prod_id).prix_courant-0.01);
    END LOOP;
    IF v_batch_first=v_batch_last THEN
      FORALL k IN 1..v_batch_line_n INSERT INTO lignes_commande VALUES v_lines(k);
      n_lines:=n_lines+v_batch_line_n;
    END IF;
  END LOOP;
  IF n_lines<3*n_orders OR n_lines<60000 THEN
    RAISE_APPLICATION_ERROR(-20006,'Nombre insuffisant de lignes: '||n_lines);
  END IF;
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Mode='||v_mode||'; clients='||n_clients||'; categories='||n_categories||'; produits='||n_products||'; commandes='||n_orders||'; lignes='||n_lines);
  DBMS_OUTPUT.PUT_LINE('DUREE_SECONDES='||TO_CHAR((DBMS_UTILITY.GET_TIME-v_t0)/100,'FM9999990D00'));
END;
/
