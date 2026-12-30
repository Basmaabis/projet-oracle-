"""VÃ©rification de cible Docker, sans connexion Oracle."""
import json
import os
import re
import subprocess
from dataclasses import dataclass

def _inspect(name, optional=False):
    r = subprocess.run(['docker', 'container', 'inspect', name],
                       capture_output=True, text=True, timeout=15)
    if r.returncode:
        if optional:
            return None
        raise RuntimeError('Cible Docker inaccessible, aucune opÃ©ration autorisÃ©e')
    data = json.loads(r.stdout)
    if len(data) != 1:
        raise RuntimeError('Cible Docker ambiguÃ«')
    return data[0]

@dataclass(frozen=True)
class OracleTarget:
    name: str
    container_id: str
    isolated: bool

    def assert_changes(self):
        if os.environ.get('ORACLE_CONFIRM_TARGET') != self.name:
            raise RuntimeError('ORACLE_CONFIRM_TARGET doit confirmer exactement la cible')

    def run(self, command, **kwargs):
        # Chaque exec/cp est Ã©pinglÃ© Ã  l'identitÃ© vÃ©rifiÃ©e, jamais au nom seul.
        self.assert_changes()
        if not isinstance(command, (list, tuple)) or command[:2] not in (
                ['docker', 'exec'], ['docker', 'cp']):
            raise RuntimeError('Commande non autorisÃ©e par ce lanceur')
        if command[1] == 'exec':
            if self.container_id not in command:
                raise RuntimeError('IdentitÃ© de cible absente de docker exec')
        else:
            endpoints = [x for x in command[2:] if isinstance(x, str)
                         and x.startswith(self.container_id + ':')]
            if len(endpoints) != 1:
                raise RuntimeError('Destination/source Docker non confirmÃ©e')
        return subprocess.run(command, **kwargs)

def require_target():
    name = os.environ.get('ORACLE_CONTAINER', 'oracle-free')
    if not re.fullmatch(r'[A-Za-z0-9][A-Za-z0-9_.-]*', name):
        raise RuntimeError('Nom de conteneur invalide')
    if os.environ.get('ORACLE_CONFIRM_TARGET') != name:
        raise RuntimeError('DÃ©finir ORACLE_CONFIRM_TARGET avec le nom exact avant tout lancement')
    isolated = os.environ.get('ORACLE_REQUIRE_ISOLATION') == '1'
    if isolated and name == 'oracle-free':
        raise RuntimeError('La cible protÃ©gÃ©e est interdite en mode isolÃ©')
    data = _inspect(name)
    actual = data.get('Name', '').lstrip('/')
    identity = data.get('Id', '')
    if actual != name or not re.fullmatch(r'[0-9a-f]{64}', identity):
        raise RuntimeError('IdentitÃ© Docker inattendue')
    if not data.get('State', {}).get('Running'):
        raise RuntimeError('Le conteneur doit Ãªtre dÃ©jÃ  dÃ©marrÃ©')
    expected = os.environ.get('ORACLE_EXPECTED_CONTAINER_ID')
    if expected and expected != identity:
        raise RuntimeError('IdentitÃ© diffÃ©rente de ORACLE_EXPECTED_CONTAINER_ID')
    if isolated:
        host = data.get('HostConfig', {})
        mode = host.get('NetworkMode')
        if host.get('PortBindings'):
            raise RuntimeError('Aucun port publie autorise en mode isole')
        if mode != 'none':
            if mode in ('host', 'bridge', 'default'):
                raise RuntimeError('Reseau partage interdit en mode isole')
            check = subprocess.run(['docker', 'network', 'inspect', mode],
                                   capture_output=True, text=True, timeout=15)
            if check.returncode:
                raise RuntimeError('Reseau isole inaccessible')
            networks = json.loads(check.stdout)
            if len(networks) != 1 or not networks[0].get('Internal'):
                raise RuntimeError('Reseau interne dedie requis')
            if set(networks[0].get('Containers', {})) - {identity}:
                raise RuntimeError('Reseau partage avec un autre conteneur')
        mounts = data.get('Mounts', [])
        disks = [m for m in mounts if m.get('Destination') == '/opt/oracle/oradata']
        if len(disks) != 1 or disks[0].get('Type') != 'volume':
            raise RuntimeError('Volume de donnÃ©es dÃ©diÃ© requis')
        # Refuser tout montage egal ou imbrique avec une autre cible.
        inventory = subprocess.run(['docker', 'ps', '-aq'], capture_output=True,
                                   text=True, timeout=15)
        if inventory.returncode:
            raise RuntimeError('Inventaire des montages impossible : arret')
        def normalized(source):
            value = str(source or '').replace(chr(92), '/').lower()
            return value.rstrip('/') if value != '/' else '/'
        for other_id in inventory.stdout.split():
            other = _inspect(other_id)
            if other.get('Id') == identity:
                continue
            for mine in mounts:
                a = normalized(mine.get('Source'))
                for foreign in other.get('Mounts', []):
                    b = normalized(foreign.get('Source'))
                    if a and b and (a == '/' or b == '/' or a == b or a.startswith(b + '/') or b.startswith(a + '/')):
                        raise RuntimeError('Montage partage ou imbrique avec un autre conteneur')
    target = OracleTarget(name, identity, isolated)
    print('Cible Oracle confirmÃ©e ' + name + ' id=' + identity[:12])
    return target
