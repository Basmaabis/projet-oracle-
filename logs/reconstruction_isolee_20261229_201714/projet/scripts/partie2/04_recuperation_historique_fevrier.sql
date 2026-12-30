-- HISTORIQUE : variante fevrier, hors parcours principal.
-- ExÃ©cuter comme COMMERCE_APP. Modes SNAPSHOT, INSERT, DELETE, RESTORE, VERIFY.
-- DÃ©finir RECUP_STEP dans SQL*Plus avant lancement.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SET VERIFY OFF
DECLARE
BEGIN
 IF SYS_CONTEXT('USERENV','SESSION_USER')<>'COMMERCE_APP' OR
    SYS_CONTEXT('USERENV','CON_NAME')<>'FREEPDB1' THEN
   RAISE_APPLICATION_ERROR(-20050,'Contexte applicatif requis'); END IF;
END;
/
-- ExÃ©cuter les fichiers de chaque Ã©tape sÃ©parÃ©ment avec le lanceur.
PROMPT Etape &RECUP_STEP
@@recup_&RECUP_STEP..sql
