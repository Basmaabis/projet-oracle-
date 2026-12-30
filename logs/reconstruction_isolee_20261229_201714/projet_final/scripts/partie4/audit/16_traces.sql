WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET ECHO OFF VERIFY OFF PAGES 1000 LINES 220 LONG 20000 NUMWIDTH 24
SELECT dbusername,event_timestamp,userhost,client_program_name,action_name,object_schema,object_name,return_code,unified_audit_policies,sql_text FROM unified_audit_trail WHERE dbusername='COMMERCE_INCIDENT' AND DBMS_LOB.INSTR(sql_text,'COMPLEMENT_20261221_150730')>0 ORDER BY event_timestamp;
SELECT 'VOLUME|'||COUNT(*)||'|'||NVL(SUM(LENGTHB(DBMS_LOB.SUBSTR(sql_text,4000,1))),0)||'|'||MAX(DBMS_LOB.GETLENGTH(sql_text)) v FROM unified_audit_trail WHERE dbusername='COMMERCE_INCIDENT' AND action_name='INSERT' AND INSTR(unified_audit_policies,'COM_INC_INSERT')>0 AND DBMS_LOB.INSTR(sql_text,'COMPLEMENT_20261221_150730_INSERT')>0;
SELECT 'DELETES|'||COUNT(*) d FROM unified_audit_trail WHERE dbusername='COMMERCE_INCIDENT' AND action_name='DELETE' AND INSTR(unified_audit_policies,'COM_INC_DELETE')>0 AND DBMS_LOB.INSTR(sql_text,'COMPLEMENT_20261221_150730')>0;
SELECT dbusername,event_timestamp,userhost,client_program_name,return_code,unified_audit_policies,sql_text FROM unified_audit_trail WHERE dbusername='APP_REPORTING' AND action_name='LOGON' AND return_code<>0 AND event_timestamp>=TO_TIMESTAMP_TZ('2026-12-21 15:07:30.857646 +00:00','YYYY-MM-DD HH24:MI:SS.FF6 TZH:TZM') ORDER BY event_timestamp;
SELECT 'FAIL_LOGON|'||COUNT(*) f FROM unified_audit_trail WHERE dbusername='APP_REPORTING' AND action_name='LOGON' AND return_code=1017 AND INSTR(unified_audit_policies,'COM_INC_LOGON_FAIL')>0 AND event_timestamp>=TO_TIMESTAMP_TZ('2026-12-21 15:07:30.857646 +00:00','YYYY-MM-DD HH24:MI:SS.FF6 TZH:TZM');
SELECT SUM(bytes) allocated_after FROM dba_segments WHERE owner='AUDSYS';
SELECT username,account_status,lock_date FROM dba_users WHERE username='APP_REPORTING';
EXIT SUCCESS ROLLBACK
