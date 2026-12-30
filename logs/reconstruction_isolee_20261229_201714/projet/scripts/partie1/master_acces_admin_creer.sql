SET ECHO OFF VERIFY OFF DEFINE ON SERVEROUTPUT ON
WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
CREATE ROLE role_operateur;
CREATE ROLE role_reporting;
CREATE USER app_operateur IDENTIFIED BY "&&p_operateur_pwd";
CREATE USER app_reporting IDENTIFIED BY "&&p_reporting_pwd";
UNDEFINE p_operateur_pwd p_reporting_pwd
GRANT CREATE SESSION TO app_operateur;
GRANT CREATE SESSION TO app_reporting;
GRANT role_operateur TO app_operateur;
GRANT role_reporting TO app_reporting;
GRANT CREATE VIEW TO commerce_app;
PROMPT Fermer cette phase puis ouvrir la session applicative pour master_acces_app.sql.
