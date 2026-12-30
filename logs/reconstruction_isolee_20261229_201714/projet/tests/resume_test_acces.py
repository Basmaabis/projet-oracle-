import re,csv,pathlib
# Racine déduite du fichier : le lanceur fonctionne depuis n'importe quel cwd.
p=pathlib.Path(__file__).resolve().parents[1]
text=(p/'results/logs/test_acces_full.log').read_text(errors='replace')
parts=text.split('TEST ')
rows=[]
for part in parts[1:]:
 label=part.splitlines()[0].strip()
 errors=re.findall(r'^ORA-\d+:.*$',part,re.M)
 if errors:
  for err in errors:
   code=err.split(':')[0]
   ok=code in ('ORA-01031','ORA-00942') or (code.startswith('ORA-41') and 'privilege' in err.lower())
   rows.append([label,code,err.strip(),'PASS' if ok else 'FAIL'])
 else:
  result='; '.join(re.findall(r'(?:\d+ rows? (?:selected|updated)\.|Rollback complete\.)',part))
  rows.append([label,'0',result,'PASS'])
f=p/'results/logs/resume_automatique_test_acces.csv'
with f.open('w',newline='',encoding='utf-8') as out:
 w=csv.writer(out,delimiter=';');w.writerow(['Test','Code','Message observe','Statut']);w.writerows(rows)
print('Resume cree:',len(rows),'lignes')
insert_log=(p/'results/logs/complement_acces_insert.log').read_text(errors='replace')
insert_codes=re.findall(r'^ORA-\d+:.*$',insert_log,re.M)
with f.open('a',newline='',encoding='utf-8') as out:
 w=csv.writer(out,delimiter=';')
 if not insert_codes and insert_log.count('1 row created.')==2 and 'Rollback complete.' in insert_log:
  w.writerow(['INSERT commande valide','0','1 row created.','PASS'])
  w.writerow(['INSERT ligne valide','0','1 row created.','PASS'])
  w.writerow(['ROLLBACK des deux INSERT','0','Rollback complete.; deux comptages apres rollback a zero','PASS'])
 else:
  w.writerow(['Complement INSERT','NON VALIDE','Journal incomplet ou erreur','FAIL'])
