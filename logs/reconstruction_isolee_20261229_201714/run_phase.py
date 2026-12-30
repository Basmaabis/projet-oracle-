from pathlib import Path
import os, sys, json, re, subprocess, time
RUN=Path(__file__).resolve().parent
cfg=json.loads((RUN/'configuration.json').read_text(encoding='utf-8-sig'))
COPY=Path(cfg['project_copy'])
os.environ['ORACLE_CONTAINER']='oracle-test'
os.environ['ORACLE_CONFIRM_TARGET']='oracle-test'
os.environ['ORACLE_REQUIRE_ISOLATION']='1'
os.environ['ORACLE_EXPECTED_CONTAINER_ID']=cfg['expected_id']
sys.path.insert(0,str(COPY))
from tools.oracle_target import require_target
T=require_target()
phase=sys.argv[1].upper()
role=sys.argv[2].upper() if len(sys.argv)>2 else 'SYS'
if role not in ('SYS','COMMERCE_APP'): raise SystemExit('Role non autorise')
values={}
private=COPY/'secrets_local.sql'
if private.exists():
 for line in private.read_text(encoding='utf-8-sig').splitlines():
  m=re.fullmatch(r"DEFINE\s+(\w+)\s*=\s*'([^']*)'\s*",line,re.I)
  if m: values[m.group(1).lower()]=m.group(2)
if phase not in ('CATALOGUE','PREPARATION'):
 for key in ('p_initial_pwd','p_operateur_pwd','p_reporting_pwd','incident_pwd'):
  if key not in values or values[key].startswith('EXEMPLE_'): raise SystemExit('Secret local absent ou factice : '+key)
header='SET ECHO OFF VERIFY OFF DEFINE ON SERVEROUTPUT ON\nWHENEVER SQLERROR EXIT FAILURE ROLLBACK\nWHENEVER OSERROR EXIT FAILURE ROLLBACK\n'
if role=='SYS': login='CONNECT / AS SYSDBA\nALTER SESSION SET CONTAINER=FREEPDB1;\n'
else: login='CONNECT COMMERCE_APP/"'+values['p_initial_pwd']+'"@//localhost:1521/FREEPDB1\n'
if phase=='SECURITE_DEFENSIVE':
 body='@/scripts/scripts/securite_defensive_test.sql\n'
elif phase=='INVARIANTS':
 body='@/scripts/scripts/controle_invariants_test.sql\n'
elif phase=='PREPARATION':
 body="SHOW USER\nSHOW CON_NAME\nALTER SYSTEM SET db_create_file_dest='/opt/oracle/oradata' SCOPE=BOTH;\nSELECT name,value FROM v$parameter WHERE name='db_create_file_dest';\n"
elif phase=='CATALOGUE':
 body="SHOW USER\nSHOW CON_NAME\nSELECT banner_full FROM v$version;\nSELECT name,value FROM v$parameter WHERE name='db_create_file_dest';\nSELECT username FROM dba_users WHERE username LIKE 'COMMERCE%' OR username IN ('APP_OPERATEUR','APP_REPORTING');\n"
else:
 if phase not in ('ADMIN','DONNEES','ACCES_ADMIN','ACCES_APP','PROCEDURE','TEST_ACCES','INDEX','MAINTENANCE','FINALISATION'): raise SystemExit('Phase inconnue')
 body='SHOW USER\nSHOW CON_NAME\n@/scripts/scripts/master_global.sql '+phase+' COMPLET\n'
start=time.perf_counter()
r=T.run(['docker','exec','-i','--workdir','/scripts',T.container_id,'sqlplus','-s','-L','/nolog'],input=header+login+body+'\nEXIT SUCCESS ROLLBACK\n',text=True,capture_output=True)
text=r.stdout+r.stderr
for value in sorted(values.values(),key=len,reverse=True):
 if value: text=text.replace(value,'[MASQUE]')
label=phase.lower()+'_'+str(time.time_ns())
(RUN/(label+'.log')).write_text(text,encoding='utf-8')
errors=re.findall(r'(?m)^(?:ORA-|SP2-|PLS-)[^\r\n]*',text)
meta={'attempt':cfg.get('attempt',1),'phase':phase,'role':role,'mode':'COMPLET','returncode':r.returncode,'seconds':time.perf_counter()-start,'errors':errors,'log':label+'.log'}
(RUN/(label+'.json')).write_text(json.dumps(meta,indent=2),encoding='utf-8')
print(json.dumps(meta))
if phase=='TEST_ACCES':
 from tools.verifier_journal_acces import qualifier
 report=qualifier(text)
 (RUN/(label+'_tests.json')).write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding='utf-8')
 for item in report: print(json.dumps(item,ensure_ascii=False))
 if r.returncode or any(x['status']=='FAIL' for x in report): raise SystemExit(1)
else:
 if r.returncode or errors:
  print(text)
  raise SystemExit(1)
 print(text[-6000:])
