"""Qualifie les erreurs attendues d'un journal de tests d'acces, sans Oracle."""
import re

def qualifier(text):
    parts=re.split(r'(?m)^(TEST [^\r\n]+)\r?$',text)
    report=[]
    forbidden=('interdit','invisible','invisibles','refuse','refusee')
    for i in range(1,len(parts),2):
        name=parts[i]; body=parts[i+1]
        codes=re.findall(r'(?m)^(?:ORA-|PLS-|SP2-)(\d+):',body)
        errors=re.findall(r'(?m)^((?:ORA-|PLS-|SP2-)[^\r\n]*)',body)
        if 'procedure vulnerable' in name.lower():
            status='BLOCKED'
            reason='Objet COMMERCE_TEST absent de la reconstruction : refus non attribuable au seul privilege'
        elif any(k in name.lower() for k in forbidden):
            accepted=all(c in ('01031','00942','06550','00201') or c.startswith('41') for c in codes)
            specific=('06550' not in codes or '00201' in codes)
            expected_number=4 if 'tables de base' in name else (2 if 'ecriture sur la vue' in name else 1)
            actual_number=len(re.findall(r'(?m)^ERROR at line ',body))
            status='PASS' if errors and accepted and specific and actual_number==expected_number else 'FAIL'
            reason='Refus Oracle observe et compatible avec le test' if status=='PASS' else 'Refus absent, incomplet ou erreur inattendue'
        else:
            valid=not errors
            if 'lecture clients' in name.lower(): valid=valid and bool(re.search(r'\b20000\b',body))
            if 'changement du statut' in name.lower(): valid=valid and '1 row updated.' in body and 'Rollback complete.' in body
            if 'lecture des deux vues' in name.lower():valid=valid and '200000' in body and '899211' in body
            if 'r3 dix produits' in name.lower():valid=valid and '10 rows selected.' in body
            if 'r2 mois' in name.lower():valid=valid and '720 rows selected.' in body
            if 'corrigee (4.4)' in name.lower():valid=valid and '1 row selected.' in body and 'no rows selected' in body
            status='PASS' if valid else 'FAIL'
            reason='Sortie autorisee observee sans erreur Oracle' if valid else 'Resultat autorise non conforme'
        report.append({'test':name,'status':status,'messages':errors,'reason':reason})
    if len(report)<16:report.append({'test':'Couverture du journal','status':'FAIL','messages':[],'reason':'Nombre de groupes insuffisant'})
    for who in ('APP_OPERATEUR','APP_REPORTING'):
        if not re.search(r'(?m)^'+who+r'\s*$',text):report.append({'test':'Session '+who,'status':'FAIL','messages':[],'reason':'Session non prouvee'})
    return report
