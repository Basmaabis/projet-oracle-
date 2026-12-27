# Plan de premier test isolé, non exécuté

Préparé le 21 décembre 2026 à partir de RECONSTRUCTION.md, des 22 contrôles statiques et des lectures Windows/Docker. Les commandes ci-dessous sont proposées pour une exécution future approuvée. Aucun conteneur ou volume n'a été créé et aucun SQL n'a été lancé pendant cette préparation.

## Ressources relevées et budget proposé

| Ressource | Observée | Budget du test, estimation |
|---|---|---|
| Windows | 15,56 Gio RAM, 2,76 Gio libres, huit processeurs logiques | Conteneur plafonné à 3 Gio, deux CPU, shm de 1 Gio comprise dans son budget mémoire |
| Docker Linux | 8 091 033 600 octets RAM totale, environ 5,14 Gio disponibles au relevé | Conserver une marge pour l'instance existante et Windows |
| Oracle existant | 1,929 Gio utilisés, sans plafond CPU/RAM configuré | Aucun changement de ses limites |
| Disque Windows C: | 139,363 Gio libres au contrôle du 21 décembre 2026 à 18:49:37 UTC | Prévoir 25–35 Gio pour la nouvelle base, ses allocations et les preuves, estimation prudente |
| Disque overlay Linux | 976 047 988 736 octets disponibles logiquement | Ne pas assimiler ce chiffre à la capacité physique libre du disque Windows |
| Tablespace projet | À créer uniquement dans la nouvelle instance | 128 Mio initialement, croissance 64 Mio, plafond et quota 1 Gio |
| Temps | Non mesuré pour une reconstruction complète | Réserver 20–45 minutes avec démarrage, saisies et vérifications, sans garantie |

La marge Windows de 2,76 Gio est faible pour lancer confortablement une deuxième base. Relever de nouveau la mémoire avant toute création. Viser environ 4 Gio disponibles côté Windows est une précaution de planification, pas une exigence officielle Oracle. Si la marge reste insuffisante, différer le test ou utiliser une machine dédiée. Aucun autre projet ne sera arrêté pour libérer de la mémoire.

Oracle indique pour Free Linux 1 Go minimum, 2 Go recommandés et 10 Go disque minimum. Le budget ci-dessus inclut une marge pour le conteneur et le projet. Sources [configuration Linux](https://docs.oracle.com/en/database/oracle/oracle-database/26/xeinl/requirements/system-requirements.html) et [image officielle](https://github.com/oracle/docker-images/blob/main/OracleDatabase/SingleInstance/README.md).

Le disque de données Docker est localisé à `C:\Users\Lenovo\AppData\Local\Docker\wsl\disk\docker_data.vhdx`. Son fichier a une longueur de 50 880 053 248 octets, soit 47,386 Gio. Cette longueur ne mesure pas à elle seule les blocs réellement alloués à un fichier VHDX dynamique. Le petit `wsl\main\ext4.vhdx`, 117 440 512 octets, correspond à la distribution docker-desktop, confirmée par son enregistrement WSL, et doit être distingué du disque de données.

Le contrôle direct du volume NTFS C: donne 149 639 815 168 octets libres, soit 139,363 Gio. Un second relevé Win32_LogicalDisk donne 149 640 278 016 octets, avec une variation de 462 848 octets entre les lectures. Le budget de 25–35 Gio pour le nouveau test est couvert au moment du relevé. Le budget inclut la croissance du VHDX et les preuves locales, sans les compter deux fois. Le stockage et les I/O restent partagés physiquement sur C: malgré les volumes Docker distincts. Aucun VHDX n'a été monté, compacté, déplacé ou modifié par ce contrôle. Les espaces libres Linux et Windows ne doivent pas être additionnés. Voir [preuve de localisation](stockage_vhdx_verifie.json) et [relevé initial](ressources_plan.json).

## Isolement prévu

Le seul Oracle présent est oracle-free. Le nouveau conteneur aura un nom unique, un volume de données neuf, un volume de journaux neuf et `--network none`. Aucun port ne sera publié. SQL*Plus sera exécuté par docker exec, avec localhost désignant le nouveau conteneur. Le port 1522 était libre au relevé, mais n'est pas nécessaire.

L'image locale sera réutilisée par son ID immuable. Il ne s'agit pas d'un docker commit ni d'une copie de la couche de données du conteneur existant. Aucun --volumes-from et aucun montage de C:\projet_oracle. Les fichiers du projet seront copiés dans le conteneur, pas montés en écriture.

Le stockage de la base existante n'apparaît pas dans ses montages, il est dans sa couche inscriptible. Il faut donc préserver le conteneur lui-même, en plus des volumes. Aucune commande prune, rm, stop ou restart n'est incluse.

## Commandes PowerShell de préparation et création future

Ne pas lancer maintenant. Réexécuter d'abord les lectures de ressources. La même console PowerShell conserve les noms utilisés dans toutes les étapes suivantes.

```powershell
$ErrorActionPreference = 'Stop'
$Repo = 'C:\Users\Lenovo\Documents\Codex\2026-12-18\projet-oracle'
$RunId = Get-Date -Format 'yyyyMMdd_HHmmss'
$Target = "oracle-reconstruction-test-$RunId"
$DataVolume = "$Target-data"
$LogVolume = "$Target-logs"
$Proof = Join-Path $Repo "results\reconstruction\$RunId"
$Image = 'sha256:f5a1791bf5628fd1a97e07584ff5ac5537da5021c23e70f5083f48c8fcd6476e'

function Assert-DockerExit {
    param([int]$Code, [string]$Etape)
    if ($Code -ne 0) { throw "Echec Docker pendant $Etape, code $Code" }
}

if ($Target -eq 'oracle-free') { throw 'Cible protegee' }
docker image inspect $Image --format '{{.Id}}'
Assert-DockerExit $LASTEXITCODE 'verification image locale'
$Names = @(docker ps -a --format '{{.Names}}')
Assert-DockerExit $LASTEXITCODE 'inventaire conteneurs'
$Volumes = @(docker volume ls --format '{{.Name}}')
Assert-DockerExit $LASTEXITCODE 'inventaire volumes'
if ($Names -contains $Target) { throw 'Nom de conteneur deja present' }
if (($Volumes -contains $DataVolume) -or ($Volumes -contains $LogVolume)) {
    throw 'Volume deja present, aucune reutilisation autorisee'
}
New-Item -ItemType Directory -Path $Proof | Out-Null
Get-FileHash "$Repo\work\oracle_part1\02_chargement_v2.sql", "$Repo\work\oracle_part1\test_distributions.sql" |
    Export-Csv (Join-Path $Proof 'sources_sha256.csv') -NoTypeInformation

docker volume create --label "oracle.project.reconstruction=$RunId" $DataVolume
Assert-DockerExit $LASTEXITCODE 'creation volume neuf de donnees'
docker volume create --label "oracle.project.reconstruction=$RunId" $LogVolume
Assert-DockerExit $LASTEXITCODE 'creation volume neuf de journaux'

# Secret bootstrap genere en memoire, jamais imprime ni mis dans un fichier.
$env:ORACLE_PWD = ([guid]::NewGuid().ToString('N') + 'Aa9#')
try {
    docker run -d --pull never --name $Target --network none --restart no --hostname $Target --add-host "${Target}:127.0.0.1" `
      --cpus 2 --memory 3g --memory-swap 4g --shm-size 1g `
      --label "oracle.project.reconstruction=$RunId" `
      --mount "type=volume,source=$DataVolume,target=/opt/oracle/oradata" `
      --mount "type=volume,source=$LogVolume,target=/scripts/logs" `
      --env ORACLE_PWD $Image
    Assert-DockerExit $LASTEXITCODE 'creation du conteneur isole'
} finally {
    Remove-Item Env:ORACLE_PWD -ErrorAction SilentlyContinue
}
```

Le hostname du nouveau conteneur est associé explicitement à 127.0.0.1 pour permettre la résolution locale avec le réseau désactivé. Le secret bootstrap fourni par l'environnement est accessible aux administrateurs Docker dans la configuration du nouveau conteneur. Ne pas enregistrer docker inspect complet ni Config.Env. Il n'est pas nécessaire aux sessions locales SYSDBA prévues ici. Le plafond swap ne garantit pas que le moteur dispose effectivement de swap, ce point est à observer lors du démarrage.

Si une création échoue, arrêter le parcours. Les volumes déjà créés restent en place et sont identifiés par leur label. Aucun nettoyage automatique n'est prévu.

## Attente et vérification avant tout SQL

```powershell
$Healthy = $false
for ($i = 0; $i -lt 120; $i++) {
    $Health = docker inspect $Target --format '{{.State.Health.Status}}'
    Assert-DockerExit $LASTEXITCODE 'lecture sante'
    if ($Health -eq 'healthy') { $Healthy = $true; break }
    $State = docker inspect $Target --format '{{.State.Status}}'
    Assert-DockerExit $LASTEXITCODE 'lecture etat'
    if ($State -in @('exited','dead')) { throw 'Demarrage interrompu' }
    Start-Sleep -Seconds 10
}
if (-not $Healthy) { throw 'Sante non confirmee apres 20 minutes' }

$Isolated = (docker inspect $Target | ConvertFrom-Json)[0]
Assert-DockerExit $LASTEXITCODE 'inspection cible'
$Existing = (docker inspect oracle-free | ConvertFrom-Json)[0]
Assert-DockerExit $LASTEXITCODE 'inspection protegee en lecture seule'
if ($Isolated.Id -eq $Existing.Id) { throw 'Conteneur identique' }
if ($Isolated.HostConfig.NetworkMode -ne 'none') { throw 'Reseau non isole' }
if ($null -ne $Isolated.HostConfig.PortBindings -and @($Isolated.HostConfig.PortBindings.PSObject.Properties).Count -ne 0) {
    throw 'Port publie inattendu'
}
$DataMount = @($Isolated.Mounts | Where-Object Destination -eq '/opt/oracle/oradata')
if ($DataMount.Count -ne 1 -or $DataMount[0].Name -ne $DataVolume) {
    throw 'Volume de donnees inattendu'
}
$Shared = @($Isolated.Mounts | Where-Object { $_.Source -in @($Existing.Mounts.Source) })
if ($Shared.Count -ne 0) { throw 'Montage partage avec la base protegee' }
$Isolated | Select-Object Id,Image,Mounts,
    @{Name='NetworkMode';Expression={$_.HostConfig.NetworkMode}},
    @{Name='PortBindings';Expression={$_.HostConfig.PortBindings}} |
    ConvertTo-Json -Depth 8 | Set-Content (Join-Path $Proof 'isolement.json')

docker exec -u 0 $Target mkdir -p /scripts/work /scripts/logs
Assert-DockerExit $LASTEXITCODE 'creation des dossiers isoles'
docker cp "$Repo\work\oracle_part1" "${Target}:/scripts/work/"
Assert-DockerExit $LASTEXITCODE 'copie partie 1'
docker cp "$Repo\tests" "${Target}:/scripts/"
Assert-DockerExit $LASTEXITCODE 'copie tests'
docker exec -u 0 $Target chown oracle:oinstall /scripts/logs
Assert-DockerExit $LASTEXITCODE 'droits du volume de journaux neuf'
docker exec $Target sha256sum /scripts/work/oracle_part1/02_chargement_v2.sql /scripts/work/oracle_part1/test_distributions.sql |
    Set-Content (Join-Path $Proof 'sources_sha256_conteneur.log')
Assert-DockerExit $LASTEXITCODE 'empreintes copiees'
```

Comparer les deux empreintes avant de poursuivre. Le fichier de seuils doit garder SHA-256 6D5860735AC6C0FA2AEACECA2C4B0A6987E50D19E31AC15EE92E74EA83D8147D. Ne pas utiliser docker logs brut sans filtrage de secrets. Le groupe oinstall et l'accès en écriture du compte oracle aux journaux doivent être confirmés dans la nouvelle image avant les spools.

## Phase SYSDBA et prérequis Oracle

Ouvrir la console suivante, puis saisir les instructions SQL indiquées. Chaque session est terminée par EXIT. Après son retour, enregistrer immédiatement $LASTEXITCODE et interrompre sur un code non nul.

```powershell
docker exec -it --user oracle $Target sqlplus -L /nolog
```

```sql
SET ECHO OFF VERIFY OFF
WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
CONNECT / AS SYSDBA
ALTER SESSION SET CONTAINER=FREEPDB1;
SHOW CON_NAME
SPOOL /scripts/logs/00_preflight.log
SELECT banner_full FROM v$version;
SELECT name,open_mode FROM v$pdbs;
SELECT username FROM dba_users WHERE username LIKE 'COMMERCE%';
SELECT tablespace_name FROM dba_tablespaces WHERE tablespace_name='TS_COMMERCE';
SELECT name,value FROM v$parameter WHERE name='db_create_file_dest';
SPOOL OFF
```

Attendus FREEPDB1 en READ WRITE, version conforme à l'image épinglée, aucun propriétaire COMMERCE et aucun TS_COMMERCE. Si un propriétaire existe déjà, arrêter sans supprimer quoi que ce soit.

Si et seulement si DB_CREATE_FILE_DEST est vide dans cette nouvelle instance, cette commande est proposée avant le master administratif, après confirmation du chemin et de son écriture par oracle.

```sql
ALTER SYSTEM SET db_create_file_dest='/opt/oracle/oradata' SCOPE=BOTH;
```

Ce paramétrage n'a pas été éprouvé dans la nouvelle instance. S'il échoue, arrêter et conserver l'erreur. Ne pas appliquer un correctif à oracle-free.

Puis dans la même session isolée

```sql
SPOOL /scripts/logs/01_admin.log
@/scripts/work/oracle_part1/master_admin.sql
SPOOL OFF
EXIT SUCCESS
```

Le secret applicatif est saisi à l'invite masquée, sans guillemet double ni esperluette comme requis par ces fichiers SQL*Plus. Ne pas activer SET ECHO ON ou VERIFY ON autour de la saisie et des instructions d'identification.

## Premier chargement TEST

Nouvelle console SQL*Plus dans le même conteneur, ouverte avec la commande docker exec précédente.

```sql
SET ECHO OFF VERIFY OFF
WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
CONNECT COMMERCE_APP@//localhost:1521/FREEPDB1
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME') pdb FROM dual;
SPOOL /scripts/logs/02_master_test.log
@/scripts/work/oracle_part1/master.sql TEST
SPOOL OFF
EXIT SUCCESS
```

Attendus 20 000 clients, 30 catégories, 5 000 produits et 100 000 commandes. Le minimum de lignes est 300 000 en TEST. Les anciennes preuves TEST donnaient 449 555 lignes, chiffre de référence à confirmer, sans modifier les seuils pour obtenir ce résultat.

Le master doit prouver MODE_VERIFIE=TEST, volumes, 34 contraintes ENABLED VALIDATED, contrôles de distributions figés, tests négatifs, prix historique, statistiques et tailles. Toutes les erreurs SQL inattendues doivent produire un code de sortie non nul. Le marqueur MASTER_APPLICATIF_TERMINE est nécessaire mais ne suffit pas sans lecture du journal.

Le chargement et les DDL font des COMMIT. Le ROLLBACK d'un test négatif ne permet pas d'annuler l'initialisation entière. En cas d'échec, conserver le nouvel environnement dans son état et analyser le journal, sans nettoyage automatique ni remplacement d'objet.

## Contrôles d'intégrité et preuves avant/après les accès

Exécuter les contrôles sous COMMERCE_APP, avant les tests d'accès puis après, dans deux spools distincts. Les requêtes suivantes sont proposées, non exécutées.

```sql
SELECT 'CLIENTS' objet,COUNT(*) n FROM clients
UNION ALL SELECT 'CATEGORIES',COUNT(*) FROM categories
UNION ALL SELECT 'PRODUITS',COUNT(*) FROM produits
UNION ALL SELECT 'COMMANDES',COUNT(*) FROM commandes
UNION ALL SELECT 'LIGNES_COMMANDE',COUNT(*) FROM lignes_commande;
SELECT table_name,constraint_name,status,validated FROM user_constraints
ORDER BY table_name,constraint_name;
SELECT COUNT(*) orphelines FROM lignes_commande l
WHERE NOT EXISTS (SELECT 1 FROM commandes c WHERE c.id_commande=l.id_commande)
OR NOT EXISTS (SELECT 1 FROM produits p WHERE p.id_produit=l.id_produit);
SELECT COUNT(*) commandes_sans_ligne FROM commandes c
WHERE NOT EXISTS (SELECT 1 FROM lignes_commande l WHERE l.id_commande=c.id_commande);
SELECT COUNT(*) produits_sans_categorie FROM produits p
WHERE NOT EXISTS (SELECT 1 FROM categories c WHERE c.id_categorie=p.id_categorie);
SELECT COUNT(*) commandes_sans_client FROM commandes c
WHERE NOT EXISTS (SELECT 1 FROM clients cl WHERE cl.id_client=c.id_client);
SELECT COUNT(*) montants_invalides FROM
(SELECT id_commande,SUM(quantite*prix_unitaire) montant
 FROM lignes_commande GROUP BY id_commande)
WHERE montant IS NULL OR montant<=0;
SELECT COUNT(*) doublons_email FROM
(SELECT email FROM clients GROUP BY email HAVING COUNT(*)>1);
SELECT COUNT(*) doublons_produit_commande FROM
(SELECT id_commande,id_produit FROM lignes_commande
 GROUP BY id_commande,id_produit HAVING COUNT(*)>1);
SELECT TO_CHAR(c.date_commande,'YYYY-MM') mois,COUNT(*) lignes,
 SUM(l.quantite*l.prix_unitaire) montant
FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
GROUP BY TO_CHAR(c.date_commande,'YYYY-MM') ORDER BY mois;
@/scripts/work/oracle_part1/07_empreintes.sql
@/scripts/work/oracle_part1/10_stockage.sql
```

Attendus zéro pour les anomalies, 24 mois pour les totaux, mêmes volumes et empreintes avant/après les tests annulés. Les SELECT qui affichent zéro ne sont pas des assertions automatiques, leur qualification doit être enregistrée séparément. Pour les tests négatifs explicites complémentaires, le fichier /scripts/tests/test_integrite_negatif.sql imprime des PASS/FAIL mais ne garantit pas à lui seul un code de sortie en échec pour tous ses FAIL logiques.

## Accès et finalisation du premier test

Dans une nouvelle session SYSDBA isolée, après connexion locale et sélection de FREEPDB1

```sql
SPOOL /scripts/logs/03_acces_admin.log
@/scripts/work/oracle_part1/master_acces_admin.sql
SPOOL OFF
EXIT SUCCESS
```

Dans une nouvelle session COMMERCE_APP isolée, après connexion à FREEPDB1

```sql
SPOOL /scripts/logs/04_acces_app.log
@/scripts/work/oracle_part1/master_acces_app.sql
SPOOL OFF
EXIT SUCCESS
```

Lancer ensuite test_acces.sql depuis une session SYSDBA isolée. Le script sélectionne FREEPDB1, demande les deux secrets à l'exécution et ouvre de vraies sessions des comptes de test.

```sql
@/scripts/tests/test_acces.sql
```

Le script comporte des PAUSE et WHENEVER SQLERROR CONTINUE pour les refus attendus. Un code de retour nul ne suffit pas à valider. Qualifier chaque opération autorisée et chacun des douze refus de privilège ou visibilité, sans accepter une erreur de colonne, de syntaxe ou de contrainte comme un refus valide. Refuser la validation si une création de table ou un DELETE interdit réussit.

Rejouer ensuite les contrôles d'intégrité et empreintes et vérifier leur égalité avec l'état avant. Après réussite seulement, ouvrir une dernière session SYSDBA isolée

```sql
SPOOL /scripts/logs/05_finalisation.log
@/scripts/work/oracle_part1/master_finalisation_admin.sql
SELECT grantee,privilege FROM dba_sys_privs
WHERE grantee IN ('COMMERCE_APP','ROLE_OPERATEUR','ROLE_REPORTING','APP_OPERATEUR','APP_REPORTING');
SELECT owner,object_name,status FROM dba_objects
WHERE owner='COMMERCE_APP' AND status<>'VALID';
SPOOL OFF
EXIT SUCCESS
```

Vérifier COMMERCE_APP LOCKED, CREATE TABLE/CREATE VIEW absents, aucun ANY pour les rôles ou comptes et zéro objet INVALID. ACCOUNT LOCK ne termine pas les sessions déjà ouvertes, toutes les sessions du parcours doivent être fermées.

## Conservation des preuves

Après chaque retour de SQL*Plus, exécuter la commande PowerShell ci-dessous avec le nom de phase correspondant, sans poursuivre en cas d'échec inattendu.

```powershell
$ExitCode = $LASTEXITCODE
"phase=nom_de_phase code=$ExitCode instant=$([DateTimeOffset]::UtcNow.ToString('o'))" |
    Add-Content (Join-Path $Proof 'codes_retour.log')
if ($ExitCode -ne 0) { throw 'Phase Oracle interrompue' }
```

Copier les journaux, puis créer leur manifeste. Aucun journal de secret ou inspect complet ne doit être ajouté.

```powershell
docker cp "${Target}:/scripts/logs/." "$Proof"
Assert-DockerExit $LASTEXITCODE 'copie des preuves'
Get-ChildItem $Proof -File | Where-Object Name -ne 'preuves_sha256.csv' | Get-FileHash -Algorithm SHA256 |
    Export-Csv (Join-Path $Proof 'preuves_sha256.csv') -NoTypeInformation
```

Conserver isolement.json, empreintes des sources, versions Oracle/SQL*Plus, contrôle OMF, mode reçu, durée réellement mesurée, volumes, contraintes, anomalies, distributions, négatifs, empreintes avant/après, index et tailles, matrice des droits, messages d'accès et état verrouillé. Scanner les secrets avant tout ajout Git. Rien n'est commité ou poussé par ce plan.


## Ordre corrigé pour la baseline et les index

Le premier test de reconstruction décrit plus haut utilise le master actuel pour vérifier la configuration finale, y compris le composite retenu. Ce test n'est pas une baseline de performance et ses temps ne doivent pas être présentés comme une référence sans optimisation.

Pour le lancement global des performances, prévoir un autre parcours dans une nouvelle instance initialement vide. Aucune suppression du composite existant n'est nécessaire dans la base protégée.

| Ordre | Phase dans la nouvelle instance seulement | Index et état requis |
|---|---|---|
| 1 | Initialisation et chargement v2 avec un master de référence dédié | PK, UQ et trois index FK simples, aucun composite expérimental |
| 2 | Contrôles d'intégrité, choix des clients/périodes, statistiques et droits V$ temporaires | Même jeu et mêmes statistiques pour toute la comparaison |
| 3 | Baseline R1/R2/R3 avec chauffe, mesures et plans | Enregistrer l'inventaire prouvant l'absence de composite |
| 4 | E1 index seul, E2 réécriture seule, E3 combinaison, E4 autre index | Un candidat à la fois, équivalence et retour à l'état de référence entre expériences |
| 5 | Robustesse A/B et coût d'écriture | Lots fixes, ROLLBACK, aucune collecte de statistiques de tables entre variantes |
| 6 | Application du composite finalement retenu | Seulement après toutes les mesures, conserver le simple selon la décision documentée |
| 7 | Droits, procédures et sécurité restant à construire, révocation des droits temporaires | Prévoir toutes les créations avant le verrouillage final |
| 8 | Finalisation SYSDBA et preuves | Révocations temporaires, COMMERCE_APP LOCKED, contrôles finaux |

Le master de référence dédié doit être préparé en copie, en retirant uniquement l'appel `@@12_index_retenu.sql`. Les commandes suivantes sont proposées pour la future instance isolée. Elles ne sont pas exécutées ni ne créent un fichier pendant cette revue.

```powershell
$MasterSource = Join-Path $Repo 'work\oracle_part1\master.sql'
$MasterReference = Join-Path $Proof 'master_baseline.sql'
$MasterContent = Get-Content -LiteralPath $MasterSource -Raw
$IndexCall = '(?m)^@@12_index_retenu\.sql\r?\n'
if ([regex]::Matches($MasterContent, $IndexCall).Count -ne 1) {
    throw 'Appel index absent ou ambigu, arret'
}
[regex]::Replace($MasterContent, $IndexCall, '') |
    Set-Content -LiteralPath $MasterReference -Encoding utf8
Get-FileHash $MasterSource, $MasterReference -Algorithm SHA256 |
    Export-Csv (Join-Path $Proof 'masters_reference_sha256.csv') -NoTypeInformation
docker cp $MasterReference "${Target}:/scripts/work/oracle_part1/master_baseline.sql"
Assert-DockerExit $LASTEXITCODE 'copie master de reference isole'
```

Dans la session COMMERCE_APP déjà authentifiée de la nouvelle instance, lancer `@/scripts/work/oracle_part1/master_baseline.sql TEST` pour un test fonctionnel de ce parcours ou `COMPLET` pour une nouvelle instance vierge de mesure à pleine échelle. Toutes les dépendances @@ restent dans le même dossier. Cette variante conserve la collecte de statistiques déjà présente dans le master. Elle ne rend pas les lanceurs de benchmark prêts à l'emploi et doit être contrôlée avant exécution.

Après les expériences seulement, la session COMMERCE_APP de cette même instance pourra appliquer `@/scripts/work/oracle_part1/12_index_retenu.sql`. Ne pas exécuter `master_finalisation_admin.sql` avant les autres créations applicatives nécessaires au parcours global. Pour le seul premier test fonctionnel, la finalisation décrite plus haut reste la dernière phase.

Plusieurs lanceurs existants ciblent encore `oracle-free` en dur, notamment baseline_runner.py, experiences_reprise_runner.py et ab_cout_runner.py. Ils ne doivent pas être réutilisés tels quels. Il faut d'abord rendre le nom du conteneur explicite, refuser la cible protégée et contrôler chaque docker exec et docker cp. C'est un blocage du lancement global, même si le conteneur de test possède son propre réseau. Aucun de ces lanceurs n'est modifié ou exécuté dans cette revue.

La création de plusieurs instances simultanées n'est pas couverte par le budget mémoire d'un seul conteneur de test. Le passage de TEST à COMPLET et les deux essais de reproductibilité devront tenir compte de cette limite, sans arrêter un service existant ni nettoyer un environnement sans autorisation.

## Étapes supplémentaires pour toutes les parties

1. Disposer d'un lanceur global qui gère des connexions distinctes et des codes de sortie par phase. Les PAUSE d'accès doivent être remplacées par un pilotage contrôlé, en conservant les erreurs attendues et en bloquant sur les inattendues.
2. Suivre le parcours performance ci-dessous, avec préparation sans composite, statistiques, baseline, expériences ciblées, application de l'index final et verrouillage en dernier. Le premier test fonctionnel par master.sql TEST reste distinct de ce parcours. Ne supprimer aucun index de la base existante.
3. Valider COMPLET sur une seconde instance ou un second volume neuf. Ne pas lancer COMPLET à la suite de TEST dans le même schéma rempli. Deux reconstructions vierges indépendantes sont nécessaires pour vérifier les empreintes de reproductibilité sans effacement.
4. Préparer Data Pump dans l'instance isolée, avec répertoires et noms de dumps uniques. Créer une copie d'incident isolée, puis mesurer T0/T1, RTO/RPO, contraintes et totaux. Les politiques d'audit liées aux objets viennent après la création de cette copie.
5. Préparer les six droits V$ temporaires dans la copie de performance, collecter les statistiques avant baseline, fixer les paramètres réellement représentatifs du jeu, puis mesures, équivalence, coût d'écriture et révocations. Les clients, périodes et plans doivent être vérifiés sur le nouveau jeu TEST, les anciens chiffres ne sont pas transférables.
6. Orchestrer profil, verrouillage, audit, confidentialité et les deux procédures d'injection dans leurs propriétaires de test. 05_securite.sql global n'est pas présent. La finalisation du propriétaire doit être placée après les créations nécessaires ou précédée d'une maintenance explicitement contrôlée, uniquement dans la nouvelle instance.
7. Prévoir les nouveaux spools et états de fin pour toutes les variantes, puis consolider README, rapport, matrice et déclaration d'usage de l'IA. Le jeu TEST n'atteste pas les volumes COMPLET.

Ces étapes globales ne sont pas fournies comme une commande unique prête à être déclarée validée. Les dépendances de contexte, les privilèges temporaires, l'ordre des index et l'automatisation des tests restent des travaux à éprouver.

## Risques, arrêts et statuts

- RAM actuelle faible et contention CPU/I/O avec la base protégée, même avec réseau et volumes isolés. Réévaluer avant lancement, aucun flush ni changement de limites de la base existante.
- Initialisation OMF et autorisations du volume neuf non éprouvées. Arrêter au premier prérequis manquant.
- Les 22 contrôles sont statiques, ils ne détectent pas toutes les erreurs SQL*Plus, PL/SQL, mots de passe, espace, rôles ou plans.
- En cas d'échec après un DDL ou le chargement, conserver l'état partiel et le journal. Aucun DROP ni rechargement automatique.
- Le conteneur et ses volumes consommeront des ressources après le test. Leur arrêt ou nettoyage fera l'objet d'une décision distincte, aucune commande n'est incluse ici.
- Préparation du plan PASS. Création de l'environnement et reconstruction Oracle NON EXÉCUTÉES. Validation réelle BLOCKED tant qu'aucun essai n'est exécuté et analysé. Le démarrage immédiat est déconseillé avec la marge mémoire observée.


