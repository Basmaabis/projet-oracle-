from pathlib import Path
import re,json,hashlib,csv
repo=Path(str(next(p for p in __import__('pathlib').Path(__file__).resolve().parents if (p / 'tools' / 'oracle_target.py').is_file())))
p=repo/'scripts/partie1'
out=repo/'logs/reconstruction_statique'
out.mkdir(parents=True,exist_ok=True)
tests=[]
def check(name,condition):
    tests.append({'test':name,'statut':'PASS' if condition else 'FAIL'})
master=(p/'master.sql').read_text(encoding='utf-8')
calls=re.findall(r'(?m)^@@([^\s]+)',master)
check('Dependances directes presentes',all((p/x).is_file() for x in calls))
check('Generateur v2 uniquement','02_chargement_v2.sql' in calls and '02_chargement.sql' not in calls)
check('Aucun script administratif dans master applicatif',not any('admin' in x or 'acces' in x for x in calls))
check('Mode verifie avant DDL',master.index('v_mode NOT IN')<master.index('@@01_schema.sql'))
check('Protection schema non vide avant DDL',master.index('Schema non vide')<master.index('@@01_schema.sql'))
check('Aucun changement de connexion dans master applicatif',not re.search(r'(?im)^\s*(CONNECT|ALTER SESSION SET CONTAINER)',master))
visited=set();missing=[]
def walk(file):
    if file in visited:return
    visited.add(file)
    text=file.read_text(encoding='utf-8-sig')
    for name in re.findall(r'(?m)^@@([^\s]+)',text):
        target=file.parent/name
        if not target.is_file():missing.append(str(target))
        else:walk(target)
walk(p/'master.sql')
check('Dependances transitives presentes',not missing)
check('Pas de connexion dans arbre applicatif',all(not re.search(r'(?im)^\s*CONNECT\b',f.read_text(encoding='utf-8-sig')) for f in visited))
schema=(p/'01_schema.sql').read_text(encoding='utf-8')
check('Index simple FK dans schema',"idx('ix_commandes_client'," in schema and "idx('ix_commandes_client_date'," not in schema)
check('Composite final separe du baseline','@@12_index_retenu.sql' not in master and 'id_client,date_commande,id_commande' in (p/'12_index_retenu.sql').read_text(encoding='utf-8'))
protected=json.loads((repo/'results/documentation/reconstruction/empreintes_protegees.json').read_text())
check('Generateur et seuils inchanges',all(hashlib.sha256((p/name).read_bytes()).hexdigest()==value for name,value in protected.items()))
check('Seuils figes attendus',hashlib.sha256((p/'test_distributions.sql').read_bytes()).hexdigest().upper()=='6D5860735AC6C0FA2AEACECA2C4B0A6987E50D19E31AC15EE92E74EA83D8147D')
for f in ('master_admin.sql','master_acces_admin.sql','master_finalisation_admin.sql'):
    text=(p/f).read_text(encoding='utf-8')
    check(f+' sans session applicative',not re.search(r'(?im)^\s*CONNECT\b',text))
    check(f+' garde SYSDBA',"ISDBA" in text)
    check(f+' sans DROP',not re.search(r'(?im)^\s*DROP\b',text))
check('Arret sans remplacement dans initialisation',"Proprietaire COMMERCE existant" in (p/'master_admin.sql').read_text(encoding='utf-8'))
result={'nature':'REVUE STATIQUE, aucune execution Oracle','tests':tests,'fichiers_applicatifs_parcourus':sorted(str(f.relative_to(repo)) for f in visited),'dependances_manquantes':missing,'reconstruction_reelle':'BLOCKED, aucune instance Oracle isolee vide disponible'}
(out/'tests_statiques.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
print(json.dumps({'tests':len(tests),'PASS':sum(x['statut']=='PASS' for x in tests),'FAIL':sum(x['statut']=='FAIL' for x in tests),'execution_Oracle':False}))
assert all(x['statut']=='PASS' for x in tests)
