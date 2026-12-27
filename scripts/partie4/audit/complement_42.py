# Cible vÃ©rifiÃ©e avant les fichiers, copies et sessions Oracle.
import sys as _target_sys
from pathlib import Path as _TargetPath
_target_sys.path.insert(0, str(_TargetPath(__file__).resolve().parents[3]))
from tools.oracle_target import require_target
ORACLE_TARGET = require_target()
CONTAINER = ORACLE_TARGET.container_id
import pathlib,subprocess,os,datetime,re,uuid,csv,zipfile
W=pathlib.Path(__file__).resolve().parents[3]/'work/oracle_part4/audit';D=W/('complement_'+datetime.datetime.now(datetime.timezone.utc).strftime('%Y%m%d_%H%M%S'));D.mkdir(parents=True);O=pathlib.Path(__file__).resolve().parents[3]/'outputs';pwd=os.environ.get('COMMERCE_INCIDENT_PASSWORD','');assert pwd;O.mkdir(parents=True,exist_ok=True);tag=D.name.upper()
head='WHENEVER SQLERROR EXIT FAILURE ROLLBACK\nSET ECHO OFF VERIFY OFF PAGES 1000 LINES 220 LONG 20000 NUMWIDTH 24\n'
def sql(name,body,admin=False):
 (D/(name+'.sql')).write_text(head+body+'\nEXIT SUCCESS ROLLBACK\n')
 login='ALTER SESSION SET CONTAINER=FREEPDB1;\n' if admin else 'CONNECT COMMERCE_INCIDENT/"'+pwd+'"@//localhost:1521/FREEPDB1\n'
 r=ORACLE_TARGET.run(['docker','exec','-i',CONTAINER,'sqlplus','-s','/ as sysdba' if admin else '/nolog'],input=head+login+body+'\nEXIT SUCCESS ROLLBACK\n',capture_output=True,text=True)
 t=(r.stdout+r.stderr).replace(pwd,'[REDACTED]');(D/(name+'.log')).write_text(t)
 if r.returncode or re.search(r'ORA-\d+|SP2-\d+',t):raise RuntimeError(name+' failed')
 return t
try:
 t=sql('11_activation_logon',"AUDIT POLICY COM_INC_LOGON_FAIL BY APP_REPORTING WHENEVER NOT SUCCESSFUL;\nSELECT policy_name,entity_name,success,failure FROM audit_unified_enabled_policies WHERE policy_name LIKE 'COM_INC_%' ORDER BY policy_name,entity_name;\nSELECT 'T0|'||TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS.FF6 TZH:TZM') t0 FROM dual;",True)
 t0=re.search(r'^T0\|(.+)',t,re.M).group(1).strip()
 sql('12_incident',f"""SELECT COUNT(*) commandes_avant FROM commandes;
SELECT COUNT(*) lignes_avant FROM lignes_commande;
DELETE /* {tag}_LIGNES */ FROM lignes_commande WHERE id_commande IN (SELECT id_commande FROM commandes WHERE date_commande>=DATE '2024-01-01' AND date_commande<DATE '2024-02-01');
DELETE /* {tag}_COMMANDES */ FROM commandes WHERE date_commande>=DATE '2024-01-01' AND date_commande<DATE '2024-02-01';
COMMIT;
SELECT COUNT(*) commandes_apres FROM commandes;
SELECT COUNT(*) lignes_apres FROM lignes_commande;""")
 for n in range(1,6):
  wrong=uuid.uuid4().hex
  r=ORACLE_TARGET.run(['docker','exec','-i',CONTAINER,'sqlplus','-L','-s','/nolog'],input=head+'CONNECT APP_REPORTING/"'+wrong+'"@//localhost:1521/FREEPDB1\nEXIT ROLLBACK\n',capture_output=True,text=True)
  (D/f'13_logon_{n}.log').write_text(r.stdout+r.stderr)
  if 'ORA-01017' not in r.stdout+r.stderr:raise RuntimeError('LOGON unexpected '+str(n))
 sql('14_volume_before',"SELECT SUM(bytes) allocated_before FROM dba_segments WHERE owner='AUDSYS';",True)
 t=sql('15_insert',f"""SELECT COUNT(*) lignes_avant FROM lignes_commande;
INSERT /* {tag}_INSERT */ INTO lignes_commande(id_commande,id_produit,quantite,prix_unitaire)
SELECT x.id_commande,x.id_produit,1,p.prix_courant FROM (SELECT c.id_commande,MIN(p.id_produit) id_produit FROM (SELECT id_commande FROM commandes ORDER BY id_commande FETCH FIRST 10000 ROWS ONLY) c CROSS JOIN produits p WHERE p.id_produit BETWEEN 4991 AND 5000 AND NOT EXISTS (SELECT 1 FROM lignes_commande l WHERE l.id_commande=c.id_commande AND l.id_produit=p.id_produit) GROUP BY c.id_commande) x JOIN produits p ON p.id_produit=x.id_produit;
SELECT COUNT(*) lignes_pendant FROM lignes_commande;
ROLLBACK;
SELECT COUNT(*) lignes_apres_rollback FROM lignes_commande;""")
 assert '10000 rows created.' in t
 trace=f"""SELECT dbusername,event_timestamp,userhost,client_program_name,action_name,object_schema,object_name,return_code,unified_audit_policies,sql_text FROM unified_audit_trail WHERE dbusername='COMMERCE_INCIDENT' AND DBMS_LOB.INSTR(sql_text,'{tag}')>0 ORDER BY event_timestamp;
SELECT 'VOLUME|'||COUNT(*)||'|'||NVL(SUM(LENGTHB(DBMS_LOB.SUBSTR(sql_text,4000,1))),0)||'|'||MAX(DBMS_LOB.GETLENGTH(sql_text)) v FROM unified_audit_trail WHERE dbusername='COMMERCE_INCIDENT' AND action_name='INSERT' AND INSTR(unified_audit_policies,'COM_INC_INSERT')>0 AND DBMS_LOB.INSTR(sql_text,'{tag}_INSERT')>0;
SELECT 'DELETES|'||COUNT(*) d FROM unified_audit_trail WHERE dbusername='COMMERCE_INCIDENT' AND action_name='DELETE' AND INSTR(unified_audit_policies,'COM_INC_DELETE')>0 AND DBMS_LOB.INSTR(sql_text,'{tag}')>0;
SELECT dbusername,event_timestamp,userhost,client_program_name,return_code,unified_audit_policies,sql_text FROM unified_audit_trail WHERE dbusername='APP_REPORTING' AND action_name='LOGON' AND return_code<>0 AND event_timestamp>=TO_TIMESTAMP_TZ('{t0}','YYYY-MM-DD HH24:MI:SS.FF6 TZH:TZM') ORDER BY event_timestamp;
SELECT 'FAIL_LOGON|'||COUNT(*) f FROM unified_audit_trail WHERE dbusername='APP_REPORTING' AND action_name='LOGON' AND return_code=1017 AND INSTR(unified_audit_policies,'COM_INC_LOGON_FAIL')>0 AND event_timestamp>=TO_TIMESTAMP_TZ('{t0}','YYYY-MM-DD HH24:MI:SS.FF6 TZH:TZM');
SELECT SUM(bytes) allocated_after FROM dba_segments WHERE owner='AUDSYS';
SELECT username,account_status,lock_date FROM dba_users WHERE username='APP_REPORTING';"""
 t=sql('16_traces',trace,True)
 assert 'DELETES|2' in t and 'FAIL_LOGON|5' in t
 v=re.search(r'VOLUME\|(\d+)\|(\d+)\|(\d+)',t);assert v and v.group(1)=='1'
 (D/'PASS.txt').write_text('Traces: 2 DELETE, 5 LOGON rates, 1 INSERT pour 10000 lignes annulees; pas de purge')
 print('PASS',D,'VOLUME',v.groups());print(t[-1200:])
except Exception as e:(D/'STOP.txt').write_text(str(e));print('STOP',e,D);sys.exit(1)
