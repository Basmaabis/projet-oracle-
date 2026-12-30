SET ECHO OFF VERIFY OFF DEFINE ON SERVEROUTPUT ON
WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
@@00_garde_app.sql
SET DEFINE ON
VARIABLE suite_vues VARCHAR2(80)
DECLARE n NUMBER; v_texte LONG;
BEGIN
 SELECT COUNT(*) INTO n FROM user_objects WHERE object_name IN ('V_RPT_COMMANDES','V_RPT_LIGNES');
 IF n=0 THEN
  SELECT COUNT(*) INTO n FROM user_tab_privs_made WHERE grantee IN ('ROLE_OPERATEUR','ROLE_REPORTING')
   AND table_name IN ('CLIENTS','CATEGORIES','PRODUITS','COMMANDES','LIGNES_COMMANDE','V_RPT_COMMANDES','V_RPT_LIGNES');
  IF n<>0 THEN RAISE_APPLICATION_ERROR(-20040,'Droits preexistants sans vues : etat partiel'); END IF;
  SELECT COUNT(*) INTO n FROM session_privs WHERE privilege='CREATE VIEW';
  IF n<>1 THEN RAISE_APPLICATION_ERROR(-20034,'CREATE VIEW temporaire requis pour creation initiale'); END IF;
  :suite_vues:='/scripts/scripts/partie1/master_acces_app_creer.sql';
 ELSIF n=2 THEN
  SELECT COUNT(*) INTO n FROM user_objects WHERE object_name IN ('V_RPT_COMMANDES','V_RPT_LIGNES') AND object_type='VIEW' AND status='VALID';
  IF n<>2 THEN RAISE_APPLICATION_ERROR(-20039,'Vues invalides ou objets de type incorrect'); END IF;
 SELECT text INTO v_texte FROM user_views WHERE view_name='V_RPT_COMMANDES';
 IF REGEXP_REPLACE(UPPER(v_texte),'[[:space:]"]','')<>'SELECTID_COMMANDE,ID_CLIENT,DATE_COMMANDE,STATUTFROMCOMMANDES' THEN
  RAISE_APPLICATION_ERROR(-20039,'Definition V_RPT_COMMANDES non conforme');
 END IF;
 SELECT text INTO v_texte FROM user_views WHERE view_name='V_RPT_LIGNES';
 IF REGEXP_REPLACE(UPPER(v_texte),'[[:space:]"]','')<>'SELECTC.ID_COMMANDE,C.DATE_COMMANDE,C.STATUT,P.ID_CATEGORIE,L.ID_PRODUIT,L.QUANTITE,L.PRIX_UNITAIREFROMLIGNES_COMMANDELJOINCOMMANDESCONC.ID_COMMANDE=L.ID_COMMANDEJOINPRODUITSPONP.ID_PRODUIT=L.ID_PRODUIT' THEN
  RAISE_APPLICATION_ERROR(-20039,'Definition V_RPT_LIGNES non conforme');
 END IF;
 SELECT COUNT(*) INTO n FROM user_tab_privs_made WHERE grantee='ROLE_OPERATEUR' AND table_name='CLIENTS' AND privilege='SELECT' AND grantable='NO';
 IF n<>1 THEN RAISE_APPLICATION_ERROR(-20040,'Droit objet attendu absent'); END IF;
 SELECT COUNT(*) INTO n FROM user_tab_privs_made WHERE grantee='ROLE_OPERATEUR' AND table_name='PRODUITS' AND privilege='SELECT' AND grantable='NO';
 IF n<>1 THEN RAISE_APPLICATION_ERROR(-20040,'Droit objet attendu absent'); END IF;
 SELECT COUNT(*) INTO n FROM user_tab_privs_made WHERE grantee='ROLE_OPERATEUR' AND table_name='COMMANDES' AND privilege='SELECT' AND grantable='NO';
 IF n<>1 THEN RAISE_APPLICATION_ERROR(-20040,'Droit objet attendu absent'); END IF;
 SELECT COUNT(*) INTO n FROM user_tab_privs_made WHERE grantee='ROLE_OPERATEUR' AND table_name='COMMANDES' AND privilege='INSERT' AND grantable='NO';
 IF n<>1 THEN RAISE_APPLICATION_ERROR(-20040,'Droit objet attendu absent'); END IF;
 SELECT COUNT(*) INTO n FROM user_tab_privs_made WHERE grantee='ROLE_OPERATEUR' AND table_name='LIGNES_COMMANDE' AND privilege='SELECT' AND grantable='NO';
 IF n<>1 THEN RAISE_APPLICATION_ERROR(-20040,'Droit objet attendu absent'); END IF;
 SELECT COUNT(*) INTO n FROM user_tab_privs_made WHERE grantee='ROLE_OPERATEUR' AND table_name='LIGNES_COMMANDE' AND privilege='INSERT' AND grantable='NO';
 IF n<>1 THEN RAISE_APPLICATION_ERROR(-20040,'Droit objet attendu absent'); END IF;
 SELECT COUNT(*) INTO n FROM user_tab_privs_made WHERE grantee='ROLE_REPORTING' AND table_name='V_RPT_COMMANDES' AND privilege='SELECT' AND grantable='NO';
 IF n<>1 THEN RAISE_APPLICATION_ERROR(-20040,'Droit objet attendu absent'); END IF;
 SELECT COUNT(*) INTO n FROM user_tab_privs_made WHERE grantee='ROLE_REPORTING' AND table_name='V_RPT_LIGNES' AND privilege='SELECT' AND grantable='NO';
 IF n<>1 THEN RAISE_APPLICATION_ERROR(-20040,'Droit objet attendu absent'); END IF;
 SELECT COUNT(*) INTO n FROM user_tab_privs_made WHERE grantee IN ('ROLE_OPERATEUR','ROLE_REPORTING')
 AND table_name IN ('CLIENTS','CATEGORIES','PRODUITS','COMMANDES','LIGNES_COMMANDE','V_RPT_COMMANDES','V_RPT_LIGNES');
 IF n<>8 THEN RAISE_APPLICATION_ERROR(-20040,'Droits objet supplementaires ou manquants'); END IF;
 SELECT COUNT(*) INTO n FROM user_col_privs_made WHERE grantee IN ('ROLE_OPERATEUR','ROLE_REPORTING');
 IF n<>1 THEN RAISE_APPLICATION_ERROR(-20041,'Droits colonne non conformes'); END IF;
 SELECT COUNT(*) INTO n FROM user_col_privs_made WHERE grantee='ROLE_OPERATEUR' AND table_name='COMMANDES'
 AND column_name='STATUT' AND privilege='UPDATE' AND grantable='NO';
 IF n<>1 THEN RAISE_APPLICATION_ERROR(-20041,'UPDATE STATUT attendu'); END IF;
 :suite_vues:='/scripts/scripts/partie1/relance_ignore.sql';
 ELSE RAISE_APPLICATION_ERROR(-20039,'Vues partielles : arret sans remplacement');
 END IF;
END;
/
COLUMN choix_relance NEW_VALUE CHOIX_RELANCE NOPRINT
SELECT :suite_vues AS choix_relance FROM dual;
@&&CHOIX_RELANCE
UNDEFINE CHOIX_RELANCE
