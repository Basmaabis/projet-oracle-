WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET PAGES 1000 LINES 220
ALTER SESSION SET CONTAINER=FREEPDB1;
SHOW CON_NAME
REVOKE SELECT ON sys.v_$session FROM commerce_app;
REVOKE SELECT ON sys.v_$sql FROM commerce_app;
REVOKE SELECT ON sys.v_$sql_plan FROM commerce_app;
REVOKE SELECT ON sys.v_$sql_plan_statistics_all FROM commerce_app;
REVOKE SELECT ON sys.v_$mystat FROM commerce_app;
REVOKE SELECT ON sys.v_$statname FROM commerce_app;
SELECT grantee,table_name,privilege FROM dba_tab_privs WHERE grantee='COMMERCE_APP' AND owner='SYS' AND table_name IN ('V_$SESSION','V_$SQL','V_$SQL_PLAN','V_$SQL_PLAN_STATISTICS_ALL','V_$MYSTAT','V_$STATNAME');
SELECT index_name,column_position,column_name FROM dba_ind_columns WHERE index_owner='COMMERCE_APP' AND index_name IN ('IX_AB_CMD_CLIENT_DATE','IX_COMMANDES_CLIENT') ORDER BY index_name,column_position;
SELECT profile FROM dba_profiles WHERE profile='PROFIL_APPLI';
SELECT owner,object_name FROM dba_objects WHERE owner='SYS' AND object_name='COMMERCE_VERIFY_PASSWORD';
EXIT SUCCESS ROLLBACK
