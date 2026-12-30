WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET ECHO OFF VERIFY OFF PAGES 1000 LINES 220 LONG 20000
SELECT dbusername,event_timestamp,userhost,client_program_name,action_name,object_schema,object_name,return_code,unified_audit_policies,sql_text FROM unified_audit_trail WHERE dbusername='COMMERCE_INCIDENT' AND object_schema='COMMERCE_INCIDENT' AND object_name='PRODUITS' AND action_name='UPDATE' AND DBMS_LOB.INSTR(sql_text,'PRIX_20261221_150524')>0 ORDER BY event_timestamp;
SELECT 'AUDIT_PRIX|'||COUNT(*) preuve FROM unified_audit_trail WHERE dbusername='COMMERCE_INCIDENT' AND object_schema='COMMERCE_INCIDENT' AND object_name='PRODUITS' AND action_name='UPDATE' AND return_code=0 AND INSTR(unified_audit_policies,'COM_INC_PRIX')>0 AND DBMS_LOB.INSTR(sql_text,'PRIX_20261221_150524')>0;
EXIT SUCCESS ROLLBACK
