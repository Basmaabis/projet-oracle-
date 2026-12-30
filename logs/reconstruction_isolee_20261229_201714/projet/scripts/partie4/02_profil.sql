WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET PAGES 1000 LINES 220
ALTER SESSION SET CONTAINER=FREEPDB1;
CREATE FUNCTION SYS.COMMERCE_VERIFY_PASSWORD(username VARCHAR2,password VARCHAR2,old_password VARCHAR2) RETURN BOOLEAN IS
BEGIN
 IF LENGTH(password)<12 OR NOT REGEXP_LIKE(password,'[A-Z]','c') OR NOT REGEXP_LIKE(password,'[a-z]','c') OR NOT REGEXP_LIKE(password,'[0-9]') OR NOT REGEXP_LIKE(password,'[^A-Za-z0-9]') THEN
 RAISE_APPLICATION_ERROR(-20061,'Minimum 12 caracteres, majuscule, minuscule, chiffre et symbole requis');
 END IF;
 IF INSTR(LOWER(password),LOWER(username))>0 THEN
 RAISE_APPLICATION_ERROR(-20062,'Le mot de passe contient le nom du compte');
 END IF;
 IF old_password IS NOT NULL AND password=old_password THEN
 RAISE_APPLICATION_ERROR(-20063,'Le mot de passe doit changer');
 END IF;
 RETURN TRUE;
END;
/
CREATE PROFILE PROFIL_APPLI LIMIT FAILED_LOGIN_ATTEMPTS 5 PASSWORD_LOCK_TIME 1/96 PASSWORD_LIFE_TIME 90 PASSWORD_GRACE_TIME 7 PASSWORD_VERIFY_FUNCTION SYS.COMMERCE_VERIFY_PASSWORD;
ALTER USER APP_OPERATEUR PROFILE PROFIL_APPLI;
ALTER USER APP_REPORTING PROFILE PROFIL_APPLI;
SELECT username,account_status,profile FROM dba_users WHERE username IN ('SYS','COMMERCE_APP','APP_OPERATEUR','APP_REPORTING');
SELECT resource_name,limit FROM dba_profiles WHERE profile='PROFIL_APPLI' ORDER BY resource_name;
SELECT username,account_status,profile,oracle_maintained FROM dba_users WHERE account_status='OPEN' ORDER BY username;
SELECT grantee,owner,table_name,privilege,grantable FROM dba_tab_privs WHERE grantee='PUBLIC' ORDER BY owner,table_name,privilege;
EXIT SUCCESS ROLLBACK
