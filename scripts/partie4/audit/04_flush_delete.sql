SET ECHO OFF VERIFY OFF PAGES 1000 LINES 240 LONG 20000 NUMWIDTH 24
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SELECT banner_full FROM v$version;
SELECT dbusername,event_timestamp,userhost,client_program_name,action_name,object_schema,object_name,return_code,unified_audit_policies,sql_text FROM unified_audit_trail WHERE dbusername='COMMERCE_INCIDENT' AND DBMS_LOB.INSTR(sql_text,'AUD_20261221_150257_DELETE')>0 ORDER BY event_timestamp;
SELECT SUM(bytes) audsys_allocated_before FROM dba_segments WHERE owner='AUDSYS';
EXIT SUCCESS ROLLBACK
