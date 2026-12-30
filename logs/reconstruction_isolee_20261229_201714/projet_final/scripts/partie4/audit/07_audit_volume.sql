SET ECHO OFF VERIFY OFF PAGES 1000 LINES 240 LONG 20000 NUMWIDTH 24
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SELECT banner_full FROM v$version;
SELECT dbusername,event_timestamp,userhost,client_program_name,action_name,object_schema,object_name,return_code,unified_audit_policies,sql_text FROM unified_audit_trail WHERE dbusername='COMMERCE_INCIDENT' AND DBMS_LOB.INSTR(sql_text,'AUD_20261221_150257_VOLUME')>0 ORDER BY event_timestamp;
SELECT 'VOLUME|'||COUNT(*)||'|'||NVL(SUM(LENGTHB(DBMS_LOB.SUBSTR(sql_text,4000,1))),0)||'|'||MAX(DBMS_LOB.GETLENGTH(sql_text)) mesure FROM unified_audit_trail WHERE dbusername='COMMERCE_INCIDENT' AND action_name='INSERT' AND INSTR(unified_audit_policies,'COM_INC_INSERT')>0 AND DBMS_LOB.INSTR(sql_text,'AUD_20261221_150257_VOLUME')>0;
SELECT SUM(bytes) audsys_allocated_after FROM dba_segments WHERE owner='AUDSYS';
SELECT dbusername,event_timestamp,userhost,client_program_name,action_name,return_code,unified_audit_policies FROM unified_audit_trail WHERE dbusername='COMMERCE_INCIDENT' AND action_name='LOGON' AND return_code<>0 AND INSTR(unified_audit_policies,'COM_INC_LOGON_FAIL')>0 ORDER BY event_timestamp DESC FETCH FIRST 5 ROWS ONLY;
SELECT event_timestamp,dbusername,userhost,client_program_name,sql_text FROM unified_audit_trail WHERE object_schema='COMMERCE_INCIDENT' AND object_name='PRODUITS' AND action_name='UPDATE' AND REGEXP_LIKE(DBMS_LOB.SUBSTR(sql_text,4000,1),'PRIX_COURANT','i');
EXIT SUCCESS ROLLBACK
