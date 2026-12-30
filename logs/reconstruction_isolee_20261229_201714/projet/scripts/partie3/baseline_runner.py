# Cible vÃ©rifiÃ©e avant les fichiers, copies et sessions Oracle.
import sys as _target_sys
from pathlib import Path as _TargetPath
_target_sys.path.insert(0, str(_TargetPath(__file__).resolve().parents[2]))
from tools.oracle_target import require_target
ORACLE_TARGET = require_target()
CONTAINER = ORACLE_TARGET.container_id
import pathlib,subprocess,os,datetime,re,json,csv,statistics,sys,zipfile
R=pathlib.Path(__file__).resolve().parent/'ressources'
P=pathlib.Path(__file__).resolve().parents[2]; W=P/'work/oracle_optimisation'
O=P/'outputs';O.mkdir(parents=True,exist_ok=True)
C=json.loads((R/'baseline_config.json').read_text(encoding='utf-8-sig'))
run=datetime.datetime.now(datetime.timezone.utc).strftime('%Y%m%d_%H%M%S');D=W/('baseline_'+run);D.mkdir(parents=True)
pwd=os.environ.get('COMMERCE_PASSWORD','')
if not pwd:raise SystemExit('COMMERCE_PASSWORD absent')
views=['V_$SESSION','V_$SQL','V_$SQL_PLAN','V_$SQL_PLAN_STATISTICS_ALL','V_$MYSTAT','V_$STATNAME']
def sys_sql(name,body):
 s='SET ECHO OFF VERIFY OFF PAGES 100 LINES 200\nWHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK\nALTER SESSION SET CONTAINER=FREEPDB1;\nSHOW CON_NAME\n'+body+'\nEXIT\n'
 r=ORACLE_TARGET.run(['docker','exec','-i',CONTAINER,'sqlplus','-s','/ as sysdba'],input=s,capture_output=True,text=True)
 (D/(name+'.log')).write_text(r.stdout+r.stderr)
 if r.returncode or re.search(r'ORA-\d+|SP2-\d+',r.stdout+r.stderr):raise RuntimeError(name+' failed')
 return r.stdout
priv="SELECT grantee,owner,table_name,privilege,grantable FROM dba_tab_privs WHERE grantee='COMMERCE_APP' AND owner='SYS' AND table_name IN ("+','.join("'"+v+"'" for v in views)+") ORDER BY table_name;"
queries={
'R1':'''SELECT /*+ GATHER_PLAN_STATISTICS */ /* TAG_R1 */ c.id_commande,c.date_commande,c.statut,
 (SELECT NVL(SUM(l.quantite*l.prix_unitaire),0) FROM lignes_commande l WHERE l.id_commande=c.id_commande) montant_total
FROM commandes c WHERE c.id_client=:id_client
 AND c.date_commande>=TO_DATE(:date_debut,'YYYY-MM-DD') AND c.date_commande<TO_DATE(:date_fin,'YYYY-MM-DD')
ORDER BY c.date_commande DESC,c.id_commande DESC FETCH FIRST 20 ROWS ONLY''',
'R2':'''SELECT /*+ GATHER_PLAN_STATISTICS */ /* TAG_R2 */ TRUNC(c.date_commande,'MM') mois,p.id_categorie,SUM(l.quantite*l.prix_unitaire) ventes
FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande JOIN produits p ON p.id_produit=l.id_produit
WHERE c.date_commande>=TO_DATE(:date_debut,'YYYY-MM-DD') AND c.date_commande<TO_DATE(:date_fin,'YYYY-MM-DD') AND c.statut<>'ANNULEE'
GROUP BY TRUNC(c.date_commande,'MM'),p.id_categorie ORDER BY mois,p.id_categorie''',
'R3':'''SELECT /*+ GATHER_PLAN_STATISTICS */ /* TAG_R3 */ l.id_produit,SUM(l.quantite) quantite_vendue
FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
WHERE c.date_commande>=TO_DATE(:date_debut,'YYYY-MM-DD') AND c.date_commande<TO_DATE(:date_fin,'YYYY-MM-DD') AND c.statut<>'ANNULEE'
GROUP BY l.id_produit ORDER BY quantite_vendue DESC,l.id_produit ASC FETCH FIRST 10 ROWS ONLY'''}
for k in queries:queries[k]=queries[k].replace('TAG_'+k,'BASE_'+run+'_'+k)
cases=[('R1_gros','R1',C['gros_client'],C['r1_debut'],C['r1_fin']),('R1_typique','R1',C['typique_client'],C['r1_debut'],C['r1_fin']),('R2_mois','R2',0,C['r2_mois_debut'],C['r2_mois_fin']),('R2_12mois','R2',0,C['r2_annee_debut'],C['r2_annee_fin']),('R3_3mois','R3',0,C['r3_debut'],C['r3_fin'])]
header='''SET ECHO OFF VERIFY OFF FEEDBACK ON PAGES 1000 LINES 240 TRIMSPOOL ON NUMWIDTH 24
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME') con_name FROM dual;
VARIABLE id_client NUMBER
VARIABLE date_debut VARCHAR2(10)
VARIABLE date_fin VARCHAR2(10)
VARIABLE t0 VARCHAR2(40)
VARIABLE elapsed NUMBER
VARIABLE gets0 NUMBER
VARIABLE delta_gets NUMBER
VARIABLE reads0 NUMBER
VARIABLE delta_reads NUMBER
'''
s=header
for name,k,client,start,end in cases:
 q=queries[k]; prefix=q.split('\n')[0].split(' */',2)[0]+' */' if False else q[:q.index(' */',q.index(' */')+3)+3]
 # Prefix contains the hint and the unique run/query tag.
 for n in range(11):
  s+=f"PROMPT BEGIN_CASE|{name}|{n}\nBEGIN :id_client:={client}; :date_debut:='{start}'; :date_fin:='{end}'; END;\n/\n"
  s+="BEGIN SELECT NVL(SUM(buffer_gets),0) INTO :gets0 FROM v$sql WHERE sql_text LIKE '"+prefix+"%'; SELECT m.value INTO :reads0 FROM v$mystat m JOIN v$statname n ON n.statistic#=m.statistic# WHERE n.name='session logical reads'; :t0:=TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS.FF9'); END;\n/\n"
  s+=q+';\n'
  s+="DECLARE dt INTERVAL DAY TO SECOND; g NUMBER; r NUMBER; BEGIN dt:=SYSTIMESTAMP-TO_TIMESTAMP(:t0,'YYYY-MM-DD HH24:MI:SS.FF9'); :elapsed:=EXTRACT(DAY FROM dt)*86400+EXTRACT(HOUR FROM dt)*3600+EXTRACT(MINUTE FROM dt)*60+EXTRACT(SECOND FROM dt); SELECT NVL(SUM(buffer_gets),0) INTO g FROM v$sql WHERE sql_text LIKE '"+prefix+"%'; :delta_gets:=g-:gets0; SELECT m.value INTO r FROM v$mystat m JOIN v$statname n ON n.statistic#=m.statistic# WHERE n.name='session logical reads'; :delta_reads:=r-:reads0; END;\n/\n"
  s+=f"SELECT 'MEASURE|{name}|{n}|'||TO_CHAR(:elapsed,'FM9999990D999999999','NLS_NUMERIC_CHARACTERS=''.,''')||'|'||TO_CHAR(:delta_gets,'FM99999999999999999990')||'|'||TO_CHAR(:delta_reads,'FM99999999999999999990') measure FROM dual;\n"
  s+="SELECT 'CURSOR|'||sql_id||'|'||child_number||'|'||plan_hash_value FROM (SELECT sql_id,child_number,plan_hash_value FROM v$sql WHERE sql_text LIKE '"+prefix+"%' ORDER BY last_active_time DESC,child_number DESC) WHERE ROWNUM=1;\n"
  s+="SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR((SELECT sql_id FROM (SELECT sql_id FROM v$sql WHERE sql_text LIKE '"+prefix+"%' ORDER BY last_active_time DESC,child_number DESC) WHERE ROWNUM=1),(SELECT child_number FROM (SELECT child_number FROM v$sql WHERE sql_text LIKE '"+prefix+"%' ORDER BY last_active_time DESC,child_number DESC) WHERE ROWNUM=1),'ALLSTATS LAST'));\n"
  s+=f'PROMPT END_CASE|{name}|{n}\n'
s+='EXIT\n'
(D/'baseline.sql').write_text(s,encoding='ascii');(D/'queries.json').write_text(json.dumps(queries,indent=2));(D/'config.json').write_text(json.dumps(C,indent=2))
added=[]
try:
 before=sys_sql('droits_avant',priv)
 if 'no rows selected' not in before:raise RuntimeError('Droits preexistants inattendus, arret avant octroi')
 for v in views:
  sys_sql('grant_'+v.replace('$',''),f'GRANT SELECT ON sys.{v} TO commerce_app;');added.append(v)
 sys_sql('droits_pendant',priv)
 body='SET ECHO OFF VERIFY OFF\nCONNECT COMMERCE_APP/"'+pwd+'"@//localhost:1521/FREEPDB1\n'+s
 r=ORACLE_TARGET.run(['docker','exec','-i',CONTAINER,'sqlplus','-s','/nolog'],input=body,capture_output=True,text=True)
 text=(r.stdout+r.stderr).replace(pwd,'[REDACTED]');(D/'execution.log').write_text(text)
 if r.returncode or re.search(r'ORA-\d+|SP2-\d+|User has no SELECT|cannot fetch plan',text,re.I):raise RuntimeError('Erreur execution: consulter execution.log')
 summary=[];measurements=[]
 for name,k,client,start,end in cases:
  vals=[];counts=[];hashes=[]
  for n in range(11):
   block=text.split(f'BEGIN_CASE|{name}|{n}',1)[1].split(f'END_CASE|{name}|{n}',1)[0]
   (D/f'{name}_{n:02d}_plan_results.log').write_text(block)
   m=re.search(r'MEASURE\|'+name+r'\|'+str(n)+r'\|([\d.]+)\|(\d+)\|(\d+)',block)
   if not m:raise RuntimeError('Mesure absente '+name)
   rowcount=int(re.search(r'(\d+) rows? selected\.',block).group(1))
   if (k=='R1' and not 0<rowcount<=20) or (k=='R3' and rowcount!=10) or (k=='R2' and rowcount!=(30 if name=='R2_mois' else 360)):raise RuntimeError('Volume inattendu '+name)
   cur=re.search(r'CURSOR\|([^|\s]+)\|(\d+)\|(\d+)',block)
   if not cur or 'A-Rows' not in block or 'E-Rows' not in block:raise RuntimeError('Plan incomplet '+name)
   counts.append(rowcount);hashes.append(cur.group(3))
   if n:
    rec=dict(cas=name,repetition=n,secondes=float(m.group(1)),buffer_gets=int(m.group(2)),session_logical_reads=int(m.group(3)),lignes=rowcount,plan_hash=cur.group(3));measurements.append(rec);vals.append(rec)
  ts=[x['secondes'] for x in vals];gs=[x['buffer_gets'] for x in vals]
  summary.append(dict(cas=name,n=10,mediane_s=statistics.median(ts),min_s=min(ts),max_s=max(ts),buffer_gets_mediane=statistics.median(gs),lignes=counts[-1],plan_hash=','.join(sorted(set(hashes)))))
 for filename,rows in [('mesures.csv',measurements),('synthese.csv',summary)]:
  with (D/filename).open('w',newline='',encoding='utf-8') as f:
   w=csv.DictWriter(f,fieldnames=rows[0].keys(),delimiter=';');w.writeheader();w.writerows(rows)
 (D/'PASS.txt').write_text('Cinq cas, 1 chauffe et 10 mesures chacun; plans ALLSTATS LAST captures. R2 groupes uniques par GROUP BY mois,categorie.')
 print(json.dumps(summary,indent=2),flush=True)
except Exception as e:
 (D/'STOP.txt').write_text(str(e));print('STOP',str(e),flush=True)
finally:
 for v in added:sys_sql('revoke_'+v.replace('$',''),f'REVOKE SELECT ON sys.{v} FROM commerce_app;')
 sys_sql('droits_apres',priv)
 print('RESULTS',str(D),flush=True)
