-- Precontrole en SYSDBA avant les tests, aucun privilege ajoute.
SET ECHO OFF VERIFY OFF SERVEROUTPUT ON
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
ALTER SESSION SET CONTAINER=FREEPDB1;
DECLARE n NUMBER;
BEGIN
 IF SYS_CONTEXT('USERENV','ISDBA')<>'TRUE' THEN RAISE_APPLICATION_ERROR(-20030,'SYSDBA requis pour precontrole'); END IF;
 SELECT COUNT(*) INTO n FROM dba_users WHERE username IN ('APP_OPERATEUR','APP_REPORTING') AND account_status='OPEN';
 IF n<>2 THEN RAISE_APPLICATION_ERROR(-20046,'Deux comptes de test ouverts requis : ne pas modifier automatiquement leurs identifiants'); END IF;
 SELECT COUNT(*) INTO n FROM dba_objects WHERE owner='COMMERCE_APP' AND object_name IN ('V_RPT_COMMANDES','V_RPT_LIGNES','RECHERCHER_CLIENTS') AND status='VALID';
 IF n<>3 THEN RAISE_APPLICATION_ERROR(-20046,'Vues et procedure valides requises avant tests'); END IF;
 SELECT COUNT(*) INTO n FROM dba_sys_privs WHERE privilege<>'CREATE SESSION' AND grantee IN
 (SELECT granted_role FROM dba_role_privs START WITH grantee IN ('APP_OPERATEUR','APP_REPORTING') CONNECT BY NOCYCLE PRIOR granted_role=grantee
  UNION SELECT 'APP_OPERATEUR' FROM dual UNION SELECT 'APP_REPORTING' FROM dual UNION SELECT 'PUBLIC' FROM dual);
 IF n<>0 THEN RAISE_APPLICATION_ERROR(-20047,'Privilege systeme inattendu : ne pas lancer les DDL negatifs'); END IF;
 SELECT COUNT(*) INTO n FROM dba_tab_privs WHERE owner='COMMERCE_APP' AND privilege='DELETE'
 AND table_name IN ('CLIENTS','CATEGORIES','PRODUITS','COMMANDES','LIGNES_COMMANDE')
 AND grantee IN ('APP_OPERATEUR','APP_REPORTING','ROLE_OPERATEUR','ROLE_REPORTING','PUBLIC');
 IF n<>0 THEN RAISE_APPLICATION_ERROR(-20047,'Droit DELETE inattendu : tests annules'); END IF;
END;
/
@@test_acces.sql
