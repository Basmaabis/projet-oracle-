# Cible vÃ©rifiÃ©e avant les fichiers, copies et sessions Oracle.
import sys as _target_sys
from pathlib import Path as _TargetPath
_target_sys.path.insert(0, str(_TargetPath(__file__).resolve().parents[2]))
from tools.oracle_target import require_target
ORACLE_TARGET = require_target()
CONTAINER = ORACLE_TARGET.container_id
import pathlib,os,subprocess,json,re,datetime,csv,statistics,sys
R=pathlib.Path(__file__).resolve().parent/'ressources'
W=pathlib.Path(__file__).resolve().parents[2]/'work/oracle_optimisation';RUN=datetime.datetime.now(datetime.timezone.utc).strftime('%Y%m%d_%H%M%S');D=W/('ab_cout_'+RUN);D.mkdir(parents=True);pwd=os.environ.get('COMMERCE_PASSWORD','');assert pwd
base=json.loads((R/'baseline_queries.json').read_text());rw=json.loads((R/'e3_queries.json').read_text())['R1'];metrics=[];cost=[];current=None
head='WHENEVER SQLERROR EXIT FAILURE ROLLBACK\nSET ECHO OFF VERIFY OFF PAGES 1000 LINES 240 NUMWIDTH 24 LONG 200000\n'
def sql(name,body,quiet=False):
 body=body.replace(';',';\n')
 file=D/(name+'.sql');remote='/scripts/'+name+'_'+RUN+'.sql';logremote='/scripts/logs/'+name+'_'+RUN+'.log'
 script=head+('SET TERMOUT OFF\nSPOOL '+logremote+'\n' if quiet else '')+body+('\nSPOOL OFF\nSET TERMOUT ON\n' if quiet else '\n')+'EXIT SUCCESS ROLLBACK\n';file.write_text(script,encoding='ascii')
 ORACLE_TARGET.run(['docker','cp',str(file),CONTAINER+':'+remote],check=True,capture_output=True)
 login='SET ECHO OFF VERIFY OFF\nWHENEVER SQLERROR EXIT FAILURE ROLLBACK\nCONNECT COMMERCE_APP/"'+pwd+'"@//localhost:1521/FREEPDB1\n@'+remote+'\n'
 r=ORACLE_TARGET.run(['docker','exec','-i',CONTAINER,'sqlplus','-s','/nolog'],input=login,text=True,capture_output=True)
 t=r.stdout+r.stderr
 if quiet:
  c=ORACLE_TARGET.run(['docker','exec',CONTAINER,'cat',logremote],text=True,capture_output=True);t+=c.stdout+c.stderr
 t=t.replace(pwd,'[REDACTED]');(D/(name+'.log')).write_text(t)
 if r.returncode or re.search(r'ORA-\d+|SP2-\d+|User has no SELECT|cannot fetch plan',t,re.I):raise RuntimeError(name+' failed')
 return t
pre=(R/'ab_cout_preflight.sql').read_text().replace('EXIT SUCCESS ROLLBACK','')
def invariant(name):
 t=sql(name,pre)
 if 'COUNTS|20000|30|5000|200000|899211' not in t or 'HASH|17396644729581625011' not in t:raise RuntimeError('Invariant failed '+name)
 return t
def create(kind):
 global current
 idx='IX_AB_CMD_CLIENT_DATE' if kind=='E3' else 'IX_AB_CMD_DATE_STATUT';cols='id_client,date_commande,id_commande' if kind=='E3' else 'date_commande,statut,id_commande'
 sql('create_'+idx+'_'+str(len(cost)),f'CREATE INDEX {idx} ON COMMANDES({cols});');current=idx
 return idx
def drop(label):
 global current
 if current:
  sql(label+'_index_ddl_size',"SELECT DBMS_METADATA.GET_DDL('INDEX','"+current+"',USER) FROM dual; SELECT segment_name,bytes,bytes/1048576 mb FROM user_segments WHERE segment_name='"+current+"';")
  sql(label+'_drop','DROP INDEX '+current+';');current=None
binds='VARIABLE id_client NUMBER\nVARIABLE date_debut VARCHAR2(10)\nVARIABLE date_fin VARCHAR2(10)\nVARIABLE t0 VARCHAR2(40)\nVARIABLE g0 NUMBER\nVARIABLE secs NUMBER\nVARIABLE gets NUMBER\n'
def tagged(q,tag,idx=None):
 q=re.sub(r'/\* (?:BASE_|E3_)[^*]+\*/','/* '+tag+' */',q)
 if idx:q=q.replace('GATHER_PLAN_STATISTICS','GATHER_PLAN_STATISTICS NO_INDEX(c '+idx+')')
 return q

def trial(q,label,n):
 prefix=q[:q.index(' */',q.index(' */')+3)+3]
 s=f'PROMPT START|{label}|{n}\n'
 s+="BEGIN SELECT NVL(SUM(buffer_gets),0) INTO :g0 FROM v$sql WHERE sql_text LIKE '"+prefix+"%'; :t0:=TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS.FF9'); END;\n/\n"
 s+=q+';\n'
 s+="DECLARE dt INTERVAL DAY TO SECOND; g NUMBER; BEGIN dt:=SYSTIMESTAMP-TO_TIMESTAMP(:t0,'YYYY-MM-DD HH24:MI:SS.FF9'); :secs:=EXTRACT(DAY FROM dt)*86400+EXTRACT(HOUR FROM dt)*3600+EXTRACT(MINUTE FROM dt)*60+EXTRACT(SECOND FROM dt); SELECT NVL(SUM(buffer_gets),0) INTO g FROM v$sql WHERE sql_text LIKE '"+prefix+"%'; :gets:=g-:g0; END;\n/\n"
 s+=f"SELECT 'M|{label}|{n}|'||TO_CHAR(:secs,'FM999990D999999999','NLS_NUMERIC_CHARACTERS=''.,''')||'|'||TO_CHAR(:gets,'FM999999999990') m FROM dual;\n"
 s+="SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR((SELECT sql_id FROM (SELECT sql_id FROM v$sql WHERE sql_text LIKE '"+prefix+"%' ORDER BY last_active_time DESC,child_number DESC) WHERE ROWNUM=1),(SELECT child_number FROM (SELECT child_number FROM v$sql WHERE sql_text LIKE '"+prefix+"%' ORDER BY last_active_time DESC,child_number DESC) WHERE ROWNUM=1),'ALLSTATS LAST'));\nROLLBACK;\n"
 return s

def measure_pair(case,k,idx,bquery,start,end,client=1):
 a=tagged(base[k],'AB_'+RUN+'_'+case+'_A',idx);b=tagged(bquery,'AB_'+RUN+'_'+case+'_B')
 s=binds+f"BEGIN :id_client:={client}; :date_debut:='{start}'; :date_fin:='{end}'; END;\n/\n"
 for n in range(21):
  s+=trial(a,'A',n)+trial(b,'B',n)
 t=sql(case+'_ABAB',s,True)
 for label,num,sec,gets in re.findall(r'^M\|(A|B)\|(\d+)\|([\d.]+)\|(\d+)\s*$',t,re.M):
  if int(num):metrics.append(dict(cas=case,variante=label,repetition=int(num),secondes=float(sec),gets=int(gets)))
 if len([x for x in metrics if x['cas']==case])!=40:raise RuntimeError(case+' incomplete')
 print(case,'40 mesures PASS',flush=True)
try:
 invariant('before_all')
 idx=create('E3')
 measure_pair('R1_gros','R1',idx,rw,'2025-01-01','2026-01-01')
 # Five distinct clients: 1,13 plus one-command, regular 5-30 and regular 50-199.
 clientq="""WITH cc AS (SELECT cl.id_client,cl.profil,COUNT(c.id_commande) n,SUM(CASE WHEN c.date_commande>=DATE '2025-01-01' AND c.date_commande<DATE '2026-01-01' THEN 1 ELSE 0 END) win FROM clients cl LEFT JOIN commandes c ON c.id_client=cl.id_client GROUP BY cl.id_client,cl.profil), chosen AS (SELECT id_client FROM cc WHERE id_client IN (1,13) UNION SELECT MIN(id_client) FROM cc WHERE n=1 AND win>0 AND id_client NOT IN (1,13) UNION SELECT MIN(id_client) FROM cc WHERE n BETWEEN 5 AND 30 AND win>0 AND id_client NOT IN (1,13) UNION SELECT MIN(id_client) FROM cc WHERE n BETWEEN 50 AND 199 AND win>0 AND id_client NOT IN (1,13)) SELECT 'CLIENT|'||cc.id_client||'|'||cc.profil||'|'||cc.n||'|'||cc.win||'|'||(SELECT COUNT(*) FROM (SELECT date_commande FROM commandes d WHERE d.id_client=cc.id_client AND date_commande>=DATE '2025-01-01' AND date_commande<DATE '2026-01-01' GROUP BY date_commande HAVING COUNT(*)>1)) info FROM cc JOIN chosen ON chosen.id_client=cc.id_client ORDER BY cc.id_client;"""
 ct=sql('robust_clients',clientq);clients=re.findall(r'^CLIENT\|(\d+)\|([^|]+)\|(\d+)\|(\d+)\|(\d+)',ct,re.M)
 if len(clients)!=5 or not any(int(x[4])>0 for x in clients):raise RuntimeError('Clients robustesse non conformes')
 for cid,profile,total,win,ties in clients:
  a=tagged(base['R1'],'ROB_'+RUN+'_A_'+cid,idx);b=tagged(rw,'ROB_'+RUN+'_B_'+cid)
  s=binds+f"BEGIN :id_client:={cid}; :date_debut:='2025-01-01'; :date_fin:='2026-01-01'; END;\n/\n"
  cols='id_commande,date_commande,statut,montant_total';order='date_commande DESC,id_commande DESC'
  tests=[('MINUS_AB','SELECT * FROM a MINUS SELECT * FROM b'),('MINUS_BA','SELECT * FROM b MINUS SELECT * FROM a'),('ALL_AB','SELECT * FROM a MINUS ALL SELECT * FROM b'),('ALL_BA','SELECT * FROM b MINUS ALL SELECT * FROM a'),('ORDER_AB',f'SELECT {cols},ROW_NUMBER() OVER(ORDER BY {order}) rn FROM a MINUS ALL SELECT {cols},ROW_NUMBER() OVER(ORDER BY {order}) rn FROM b'),('ORDER_BA',f'SELECT {cols},ROW_NUMBER() OVER(ORDER BY {order}) rn FROM b MINUS ALL SELECT {cols},ROW_NUMBER() OVER(ORDER BY {order}) rn FROM a'),('DUP_A',f'SELECT {cols} FROM a GROUP BY {cols} HAVING COUNT(*)>1'),('DUP_B',f'SELECT {cols} FROM b GROUP BY {cols} HAVING COUNT(*)>1')]
  for lab,q in tests:s+=f"WITH a AS ({a}),b AS ({b}) SELECT 'EQ|{lab}|'||COUNT(*) diff FROM ({q});\n"
  for n in range(2):s+=trial(a,'A',n)+trial(b,'B',n)
  t=sql('robust_'+cid,s,True);eq=re.findall(r'^EQ\|\w+\|(\d+)',t,re.M)
  if len(eq)!=8 or any(int(x) for x in eq):raise RuntimeError('Equivalence client '+cid)
  print('Robustesse',cid,'PASS',flush=True)
 drop('E3_reads')
 idx=create('E4')
 measure_pair('R2_12mois','R2',idx,base['R2'],'2025-01-01','2026-01-01')
 measure_pair('R3_3mois','R3',idx,base['R3'],'2025-10-01','2026-01-01')
 drop('E4_reads')
 invariant('before_inserts')
 for n in range(1,6):
  for mode in ('SANS','AVEC'):
   if mode=='AVEC':create('E3')
   body="""VARIABLE secs NUMBER
VARIABLE redo NUMBER
VARIABLE reads NUMBER
DECLARE
 t TIMESTAMP WITH TIME ZONE; elapsed INTERVAL DAY TO SECOND; r0 NUMBER; l0 NUMBER; r1 NUMBER; l1 NUMBER;
BEGIN
 SELECT m.value INTO r0 FROM v$mystat m JOIN v$statname n ON n.statistic#=m.statistic# WHERE n.name='redo size';
 SELECT m.value INTO l0 FROM v$mystat m JOIN v$statname n ON n.statistic#=m.statistic# WHERE n.name='session logical reads';
 t:=SYSTIMESTAMP;
 INSERT INTO commandes(id_commande,id_client,date_commande,statut) SELECT 920000000+LEVEL,LEVEL,DATE '2025-12-31','PAYEE' FROM dual CONNECT BY LEVEL<=10000;
 INSERT INTO lignes_commande(id_commande,id_produit,quantite,prix_unitaire) SELECT 920000000+LEVEL,1,1,(SELECT prix_courant FROM produits WHERE id_produit=1) FROM dual CONNECT BY LEVEL<=10000;
 elapsed:=SYSTIMESTAMP-t;
 :secs:=EXTRACT(DAY FROM elapsed)*86400+EXTRACT(HOUR FROM elapsed)*3600+EXTRACT(MINUTE FROM elapsed)*60+EXTRACT(SECOND FROM elapsed);
 SELECT m.value INTO r1 FROM v$mystat m JOIN v$statname n ON n.statistic#=m.statistic# WHERE n.name='redo size';
 SELECT m.value INTO l1 FROM v$mystat m JOIN v$statname n ON n.statistic#=m.statistic# WHERE n.name='session logical reads';
 :redo:=r1-r0; :reads:=l1-l0;
END;
/
SELECT 'COST|'||TO_CHAR(:secs,'FM999990D999999999','NLS_NUMERIC_CHARACTERS=''.,''')||'|'||TO_CHAR(:redo,'FM999999999999990')||'|'||TO_CHAR(:reads,'FM999999999999990') c FROM dual;
SELECT COUNT(*) inserted_orders FROM commandes WHERE id_commande BETWEEN 920000001 AND 920010000;
SELECT COUNT(*) inserted_lines FROM lignes_commande WHERE id_commande BETWEEN 920000001 AND 920010000;
ROLLBACK;
SELECT 'LEFT|'||(SELECT COUNT(*) FROM commandes WHERE id_commande BETWEEN 920000001 AND 920010000)||'|'||(SELECT COUNT(*) FROM lignes_commande WHERE id_commande BETWEEN 920000001 AND 920010000) remaining FROM dual;
"""
   t=sql('insert_'+str(n)+'_'+mode,body);m=re.search(r'^COST\|([\d.]+)\|(\d+)\|(\d+)',t,re.M)
   if not m or 'LEFT|0|0' not in t:raise RuntimeError('Insert/rollback failed')
   cost.append(dict(repetition=n,mode=mode,secondes=float(m.group(1)),redo=int(m.group(2)),logical_reads=int(m.group(3))))
   if mode=='AVEC' and n<5:drop('insert_'+str(n))
   print('Insertion',n,mode,'PASS',flush=True)
   invariant('after_insert_'+str(n)+'_'+mode)
 invariant('after_all')
 sql('final_index_ddl_size',"SELECT DBMS_METADATA.GET_DDL('INDEX','IX_AB_CMD_CLIENT_DATE',USER) FROM dual; SELECT segment_name,bytes,bytes/1048576 mb FROM user_segments WHERE segment_name='IX_AB_CMD_CLIENT_DATE';")
 (D/'metrics.json').write_text(json.dumps(metrics,indent=2));(D/'cost.json').write_text(json.dumps(cost,indent=2));(D/'clients.json').write_text(json.dumps(clients,indent=2));(D/'PASS.txt').write_text('A/B 120 mesures, robustesse 5 clients, 10 insertions rollback; hash et comptages inchanges; index composite final present')
 print('PASS',D,flush=True)
except Exception as e:
 (D/'STOP.txt').write_text(str(e)+'; index courant='+str(current));print('STOP',e,'INDEX',current,'RESULTS',D,flush=True);sys.exit(1)
