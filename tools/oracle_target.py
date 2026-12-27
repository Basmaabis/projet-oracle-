"""Vérification de cible Docker, sans connexion Oracle."""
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
        raise RuntimeError('Cible Docker inaccessible, aucune opération autorisée')
    data = json.loads(r.stdout)
    if len(data) != 1:
        raise RuntimeError('Cible Docker ambiguë')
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
        # Chaque exec/cp est épinglé à l'identité vérifiée, jamais au nom seul.
        self.assert_changes()
        if not isinstance(command, (list, tuple)) or command[:2] not in (
                ['docker', 'exec'], ['docker', 'cp']):
            raise RuntimeError('Commande non autorisée par ce lanceur')
        if command[1] == 'exec':
            if self.container_id not in command:
                raise RuntimeError('Identité de cible absente de docker exec')
        else:
            endpoints = [x for x in command[2:] if isinstance(x, str)
                         and x.startswith(self.container_id + ':')]
            if len(endpoints) != 1:
                raise RuntimeError('Destination/source Docker non confirmée')
        return subprocess.run(command, **kwargs)

def require_target():
    name = os.environ.get('ORACLE_CONTAINER', 'oracle-free')
    if not re.fullmatch(r'[A-Za-z0-9][A-Za-z0-9_.-]*', name):
        raise RuntimeError('Nom de conteneur invalide')
    if os.environ.get('ORACLE_CONFIRM_TARGET') != name:
        raise RuntimeError('Définir ORACLE_CONFIRM_TARGET avec le nom exact avant tout lancement')
    isolated = os.environ.get('ORACLE_REQUIRE_ISOLATION') == '1'
    if isolated and name == 'oracle-free':
        raise RuntimeError('La cible protégée est interdite en mode isolé')
    data = _inspect(name)
    actual = data.get('Name', '').lstrip('/')
    identity = data.get('Id', '')
    if actual != name or not re.fullmatch(r'[0-9a-f]{64}', identity):
        raise RuntimeError('Identité Docker inattendue')
    if not data.get('State', {}).get('Running'):
        raise RuntimeError('Le conteneur doit être déjà démarré')
    expected = os.environ.get('ORACLE_EXPECTED_CONTAINER_ID')
    if expected and expected != identity:
        raise RuntimeError('Identité différente de ORACLE_EXPECTED_CONTAINER_ID')
    if isolated:
        host = data.get('HostConfig', {})
        if host.get('NetworkMode') != 'none' or host.get('PortBindings'):
            raise RuntimeError('Mode isolé requis sans réseau ni port publié')
        mounts = data.get('Mounts', [])
        disks = [m for m in mounts if m.get('Destination') == '/opt/oracle/oradata']
        if len(disks) != 1 or disks[0].get('Type') != 'volume':
            raise RuntimeError('Volume de données dédié requis')
        protected = _inspect('oracle-free')
        sources = {m.get('Source') for m in protected.get('Mounts', [])}
        if any(m.get('Source') in sources for m in mounts):
            raise RuntimeError('Montage partagé avec la cible protégée')
    target = OracleTarget(name, identity, isolated)
    print('Cible Oracle confirmée ' + name + ' id=' + identity[:12])
    return target
