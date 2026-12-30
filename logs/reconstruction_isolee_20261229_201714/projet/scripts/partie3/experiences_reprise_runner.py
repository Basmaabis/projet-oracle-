# Cible vÃ©rifiÃ©e avant les fichiers, copies et sessions Oracle.
import sys as _target_sys
from pathlib import Path as _TargetPath
_target_sys.path.insert(0, str(_TargetPath(__file__).resolve().parents[2]))
from tools.oracle_target import require_target
ORACLE_TARGET = require_target()
CONTAINER = ORACLE_TARGET.container_id
import pathlib,os,subprocess,datetime,re,json,csv,statistics,zipfile
R=pathlib.Path(__file__).resolve().parent/'ressources'
P=pathlib.Path(__file__).resolve().parents[2];W=P/'work/oracle_optimisation';O=P/'outputs';O.mkdir(parents=True,exist_ok=True)
RESUME=os.environ.get('EXP_RESUME_DIR','')
RUN=RESUME.replace('experiences_','') if RESUME else datetime.datetime.now(datetime.timezone.utc).strftime('%Y%m%d_%H%M%S');D=W/('experiences_'+RUN);D.mkdir(parents=True,exist_ok=bool(RESUME))
pwd=os.environ.get('COMMERCE_PASSWORD','');assert pwd,'COMMERCE_PASSWORD absent'
C=json.loads((R/'baseline_config.json').read_text(encoding='utf-8-sig'));B=json.loads((R/'baseline_queries.json').read_text());baseline={r['cas']:r for r in csv.DictReader((R/'baseline_synthese.csv').open(),delimiter=';')}
source=(pathlib.Path(__file__).resolve().parent/'baseline_runner.py').read_text();generator=source[source.index('header='):source.index("(D/'baseline.sql')")]
allcases=[('R1_gros','R1',1,'2025-01-01','2026-01-01'),('R1_typique','R1',13,'2025-01-01','2026-01-01'),('R2_mois','R2',0,'2025-07-01','2025-08-01'),('R2_12mois','R2',0,'2025-01-01','2026-01-01'),('R3_3mois','R3',0,'2025-10-01','2026-01-01')]
rewrite="""SELECT /*+ GATHER_PLAN_STATISTICS */ /* TAG */ c.id_commande,c.date_commande,c.statut,
 (SELECT NVL(SUM(l.quantite*l.prix_unitaire),0) FROM lignes_commande l WHERE l.id_commande=c.id_commande) montant_total
FROM (SELECT id_commande,date_commande,statut FROM commandes WHERE id_client=:id_client AND date_commande>=TO_DATE(:date_debut,'YYYY-MM-DD') AND date_commande<TO_DATE(:date_fin,'YYYY-MM-DD') ORDER BY date_commande DESC,id_commande DESC FETCH FIRST 20 ROWS ONLY) c
ORDER BY c.date_commande DESC,c.id_commande DESC"""
views=['V_$SESSION','V_$SQL','V_$SQL_PLAN','V_$SQL_PLAN_STATISTICS_ALL','V_$MYSTAT','V_$STATNAME']
summary=[];measurements=[];current_index=None
criteria={'gain':'buffer_gets median <= -20% AND (time median <= -20% OR min-max disjoint)','regression':'time median >= +10% OR buffer_gets median >= +10%','priority':'gain first, then regression, else non concluant','same_plan':'time gap cannot be attributed to modification'}
(D/'criteres.json').write_text(json.dumps(criteria,indent=2))
def call(name,sql,admin=False):
 sql=sql.replace('; SELECT ', ';\nSELECT ').replace(';',';\n').replace('WHENEVER SQLERROR EXIT FAILURE ROLLBACK','WHENEVER SQLERROR EXIT FAILURE ROLLBACK')
 if re.match(r'^E[1-4]_',name):
  expfile=D/(name[:2]+'.sql')
  if not expfile.exists():expfile.write_text('WHENEVER SQLERROR EXIT FAILURE ROLLBACK\nSET ECHO OFF VERIFY OFF\n',encoding='ascii')
  with expfile.open('a',encoding='ascii') as out:out.write('\nPROMPT PHASE '+name+'\n'+sql+'\n')
 if admin:
  args=['docker','exec','-i',CONTAINER,'sqlplus','-s','/ as sysdba'];login='ALTER SESSION SET CONTAINER=FREEPDB1;\n'
 else:
  args=['docker','exec','-i',CONTAINER,'sqlplus','-s','/nolog'];login='CONNECT COMMERCE_APP/"'+pwd+'"@//localhost:1521/FREEPDB1\n'
 pre='SET ECHO OFF VERIFY OFF PAGES 1000 LINES 240 LONG 200000 LONGCHUNKSIZE 200000 NUMWIDTH 24\nWHENEVER SQLERROR EXIT FAILURE ROLLBACK\n'
 r=ORACLE_TARGET.run(args,input=pre+login+sql+'\nEXIT\n',capture_output=True,text=True)
 t=(r.stdout+r.stderr).replace(pwd,'[REDACTED]');(D/(name+'.log')).write_text(t)
 if r.returncode or re.search(r'ORA-\d+|SP2-\d+|User has no SELECT|cannot fetch plan',t,re.I):raise RuntimeError(name+' failed')
 return t
priv="SELECT grantee,table_name,privilege,grantable FROM dba_tab_privs WHERE grantee='COMMERCE_APP' AND owner='SYS' AND table_name IN ("+','.join("'"+v+"'" for v in views)+") ORDER BY table_name;"
try:
 call('connexion','SELECT USER,SYS_CONTEXT(\'USERENV\',\'CON_NAME\') con_name FROM dual;')
 call('droits_avant',priv,True)
 call('droits_pendant',priv,True)
 chk=call('index_avant',"SELECT index_name,table_name,status FROM user_indexes ORDER BY index_name;\nSELECT COUNT(*) bad_indexes FROM user_indexes WHERE index_name LIKE 'IX_EXP%' OR index_name IN ('IX_COMMANDES_CLIENT_DATE','IX_E1_CMD_CLIENT_DATE','IX_E3_CMD_CLIENT_DATE','IX_E4_CMD_DATE_STATUT');")
 # No experimental index should preexist.
 if not RESUME and re.search(r'IX_EXP|IX_COMMANDES_CLIENT_DATE|IX_E[134]_CMD',chk):raise RuntimeError('Index experimental preexistant')
 for exp in ['E1','E2','E3','E4']:
  X=D/exp;X.mkdir(exist_ok=bool(RESUME))
  index={'E1':'IX_E1_CMD_CLIENT_DATE','E2':None,'E3':'IX_E3_CMD_CLIENT_DATE','E4':'IX_E4_CMD_DATE_STATUT'}[exp]
  if index and not (RESUME and exp=='E1'):
   cols='id_client,date_commande,id_commande' if exp in ('E1','E3') else 'date_commande,statut,id_commande'
   call(exp+'_create_index','CREATE INDEX '+index+' ON COMMANDES('+cols+');');current_index=index
  queries={k:re.sub(r'/\* BASE_.*? \*/','/* '+exp+'_'+RUN+'_'+k+' */',v) for k,v in B.items()}
  if exp in ('E2','E3'):queries['R1']=rewrite.replace('TAG',exp+'_'+RUN+'_R1')
  cases=allcases if exp=='E1' else allcases[:2] if exp in ('E2','E3') else allcases[2:]
  # Equivalence tests do not constitute rerunning the timed baseline.
  eq='VARIABLE id_client NUMBER\nVARIABLE date_debut VARCHAR2(10)\nVARIABLE date_fin VARCHAR2(10)\n'
  for name,k,client,start,end in cases:
   a=B[k]
   if index:a=a.replace('GATHER_PLAN_STATISTICS','GATHER_PLAN_STATISTICS NO_INDEX(c '+index+')')
   b=queries[k]
   cols,order={'R1':('id_commande,date_commande,statut,montant_total','date_commande DESC,id_commande DESC'),'R2':('mois,id_categorie,ventes','mois,id_categorie'),'R3':('id_produit,quantite_vendue','quantite_vendue DESC,id_produit ASC')}[k]
   eq+=f"BEGIN :id_client:={client}; :date_debut:='{start}'; :date_fin:='{end}'; END;\n/\n"
   tests=[('MINUS_AB','SELECT * FROM a MINUS SELECT * FROM b'),('MINUS_BA','SELECT * FROM b MINUS SELECT * FROM a'),('MINUS_ALL_AB','SELECT * FROM a MINUS ALL SELECT * FROM b'),('MINUS_ALL_BA','SELECT * FROM b MINUS ALL SELECT * FROM a'),('ORDER_AB',f'SELECT {cols},ROW_NUMBER() OVER(ORDER BY {order}) rn FROM a MINUS ALL SELECT {cols},ROW_NUMBER() OVER(ORDER BY {order}) rn FROM b'),('ORDER_BA',f'SELECT {cols},ROW_NUMBER() OVER(ORDER BY {order}) rn FROM b MINUS ALL SELECT {cols},ROW_NUMBER() OVER(ORDER BY {order}) rn FROM a'),('DUP_A',f'SELECT {cols} FROM a GROUP BY {cols} HAVING COUNT(*)>1'),('DUP_B',f'SELECT {cols} FROM b GROUP BY {cols} HAVING COUNT(*)>1')]
   for label,t in tests:eq+=f"WITH a AS ({a}),b AS ({b}) SELECT 'EQ|{name}|{label}|'||COUNT(*) result FROM ({t});\n"
  (X/'equivalence.sql').write_text(eq,encoding='ascii')
  eqlog=(D/'E1_equivalence.log').read_text() if RESUME and exp=='E1' else call(exp+'_equivalence',eq)
  vals=re.findall(r'^EQ\|[^\r\n]+\|(\d+)\s*$',eqlog,re.M)
  if len(vals)!=len(cases)*8 or any(int(v) for v in vals):raise RuntimeError(exp+' equivalence failed')
  # Reuse exactly the baseline collection protocol with new cursor tags.
  ns={'queries':queries,'cases':cases};exec(generator,ns);s=ns['s'];(X/'mesures.sql').write_text(s,encoding='ascii');(X/'queries.json').write_text(json.dumps(queries,indent=2))
  text=(D/'E1_execution.log').read_text() if RESUME and exp=='E1' else call(exp+'_execution',s)
  for name,k,client,start,end in cases:
   vals=[];hashes=set()
   for n in range(11):
    block=text.split(f'BEGIN_CASE|{name}|{n}',1)[1].split(f'END_CASE|{name}|{n}',1)[0];(X/f'{name}_{n:02d}_plan.log').write_text(block)
    m=re.search(r'MEASURE\|'+name+r'\|'+str(n)+r'\|([\d.]+)\|(\d+)\|(\d+)',block)
    cur=re.search(r'CURSOR\|([^|\s]+)\|(\d+)\|(\d+)',block);rows=int(re.search(r'(\d+) rows? selected\.',block).group(1))
    if not m or not cur or 'A-Rows' not in block:raise RuntimeError(exp+' mesures incompletes')
    hashes.add(cur.group(3))
    if n:
     rec=dict(experience=exp,cas=name,rep=n,secondes=float(m.group(1)),buffer_gets=int(m.group(2)),logical_reads=int(m.group(3)),lignes=rows,plan_hash=cur.group(3));measurements.append(rec);vals.append(rec)
   tm=[v['secondes'] for v in vals];bg=[v['buffer_gets'] for v in vals];med=statistics.median(tm);gets=statistics.median(bg);ref=baseline[name];dt=100*(med/float(ref['mediane_s'])-1);dg=100*(gets/float(ref['buffer_gets_mediane'])-1)
   gain=dg<=-20 and (dt<=-20 or max(tm)<float(ref['min_s']) or min(tm)>float(ref['max_s']))
   verdict='gain' if gain else 'regression' if dt>=10 or dg>=10 else 'non concluant'
   same=hashes=={ref['plan_hash']}
   summary.append(dict(experience=exp,cas=name,mediane_ms=med*1000,min_ms=min(tm)*1000,max_ms=max(tm)*1000,buffer_gets=gets,A_Rows=rows,plan_hash=','.join(sorted(hashes)),temps_delta_pct=dt,gets_delta_pct=dg,verdict=verdict,plan_identique=same,attribution='Ecart de temps non attribuable a la modification (plan hash identique)' if same else 'Plan different observe'))
  # Record the candidate index before its authorized removal.
  if index:
   ddl=call(exp+'_index_ddl_size',"SELECT DBMS_METADATA.GET_DDL('INDEX','"+index+"',USER) FROM dual; SELECT segment_name,bytes,bytes/1048576 mb FROM user_segments WHERE segment_name='"+index+"';")
   (X/'index_ddl_size.log').write_text(ddl)
   call(exp+'_drop_index','DROP INDEX '+index+';');current_index=None
  call(exp+'_index_apres',"SELECT index_name FROM user_indexes ORDER BY index_name;")
  (D/'synthese.json').write_text(json.dumps(summary,indent=2));print(exp,'PASS: equivalence, mesures, retour baseline',flush=True)
 for name,items in [('synthese.csv',summary),('mesures.csv',measurements)]:
  with (D/name).open('w',newline='',encoding='utf-8') as f:
   w=csv.DictWriter(f,fieldnames=items[0].keys(),delimiter=';');w.writeheader();w.writerows(items)
 call('droits_fin_conserves',priv,True)
 (D/'PASS.txt').write_text('E1 E2 E3 E4 terminees. Index candidats supprimes; six droits de lecture conserves selon instruction utilisateur.')
 print(json.dumps(summary,indent=2),flush=True)
except Exception as e:
 (D/'STOP.txt').write_text(str(e)+'; index courant='+str(current_index));print('STOP',str(e),'INDEX',current_index,flush=True)
print('RESULTS',D,flush=True)




