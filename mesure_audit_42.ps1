

$ErrorActionPreference = 'Stop'
$ct = 'oracle-free'
$log = Join-Path (Get-Location) 'results\logs\42_mesure_audit_volume.log'
$out = @()

$chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789'.ToCharArray()
$pw = -join (1..20 | ForEach-Object { $chars | Get-Random })

function Run-Sys([string]$sql) {
  "alter session set container = FREEPDB1;`nset linesize 200 pagesize 0 feedback off heading off`n$sql`nexit" |
    docker exec -i $ct sqlplus -s / as sysdba
}
function Run-Inc([string]$sql) {
  "set serveroutput on feedback off`n$sql`nexit" |
    docker exec -i $ct sqlplus -L -s "commerce_incident/`"$pw`"@//localhost:1521/FREEPDB1"
}
function Mesure {
  $r = Run-Sys "select count(*)||';'||nvl(sum(case when object_name='LIGNES_COMMANDE' then 1 end),0) from unified_audit_trail where dbusername='COMMERCE_INCIDENT';
select nvl(sum(bytes),0) from dba_segments where owner='AUDSYS';"
  $l = @($r | Where-Object { $_ -match '\S' })
  $p = ($l[-2] -replace '\s','') -split ';'
  [pscustomobject]@{ Total=[long]$p[0]; Lignes=[long]$p[1]; Octets=[long]($l[-1].Trim()) }
}
function Median($a) { $s = $a | Sort-Object; $s[[int][math]::Floor(($s.Count-1)/2)] }

$out += ("=== Contexte ===")
$out += Run-Sys "select banner_full from v`$version;"
$out += Run-Sys "select policy_name||' | '||enabled_opt||' | '||entity_name from audit_unified_enabled_policies where policy_name='COM_INC_INSERT';"

Run-Sys "alter user commerce_incident identified by `"$pw`" account unlock;" | Out-Null
$test = Run-Inc "select 'CONNECT_OK_'||user from dual;"
if (-not ($test -match 'CONNECT_OK_COMMERCE_INCIDENT')) { throw "Connexion COMMERCE_INCIDENT impossible : arret." }

$cntAvant = Run-Inc "select count(*) from commandes;"
$res = @{ A = @(); B = @() }

foreach ($essai in 'A','B') {
  foreach ($n in 1..3) {
    $off = 0; if ($essai -eq 'B') { $off = 1000000 }
    $base = 930000000 + $off + ($n * 100000)
    $avant = Mesure
    $prep = "insert into commandes (id_commande,id_client,date_commande,statut)
      select $base+level,(select min(id_client) from clients),date '2025-06-15','EN_ATTENTE' from dual connect by level<=10000;"
    if ($essai -eq 'A') {
      $corps = "$prep
declare t0 timestamp := systimestamp; begin
  insert into lignes_commande (id_commande,id_produit,quantite,prix_unitaire)
  select $base+level,(select min(id_produit) from produits),1,10 from dual connect by level<=10000;
  dbms_output.put_line('MS='||round(extract(second from (systimestamp-t0))*1000+extract(minute from (systimestamp-t0))*60000)); end;
/
rollback;"
    } else {
      $corps = "$prep
declare t0 timestamp := systimestamp; pid number; begin
  select min(id_produit) into pid from produits;
  for i in 1..10000 loop
    insert into lignes_commande (id_commande,id_produit,quantite,prix_unitaire) values ($base+i,pid,1,10);
  end loop;
  dbms_output.put_line('MS='||round(extract(second from (systimestamp-t0))*1000+extract(minute from (systimestamp-t0))*60000)); end;
/
rollback;"
    }
    $r = Run-Inc $corps
    $ms = [double](([string]($r | Select-String 'MS=')) -replace '\D','')
    Start-Sleep -Seconds 3
    $apres = Mesure
    $res[$essai] += [pscustomobject]@{
      Traces=($apres.Total-$avant.Total); TracesLignes=($apres.Lignes-$avant.Lignes)
      Octets=($apres.Octets-$avant.Octets); Ms=$ms }
    $out += ("Essai $essai.$n : traces +$($apres.Total-$avant.Total) (dont LIGNES_COMMANDE +$($apres.Lignes-$avant.Lignes)), AUDSYS +$($apres.Octets-$avant.Octets) octets, $ms ms")
  }
}

$cntApres = Run-Inc "select count(*) from commandes;"
$out += ("=== Verification : commandes avant=$($cntAvant -join '') apres=$($cntApres -join '') (doivent etre identiques) ===")
foreach ($e in 'A','B') {
  $out += ("Resume $e : traces mediane $(Median ($res[$e].Traces)) ; LIGNES_COMMANDE mediane $(Median ($res[$e].TracesLignes)) ; AUDSYS mediane $(Median ($res[$e].Octets)) octets ; duree mediane $(Median ($res[$e].Ms)) ms")
}
$out += ("Politique active pendant la mesure : COM_INC_INSERT (utilisateur COMMERCE_INCIDENT).")
New-Item -ItemType Directory -Force (Split-Path $log) | Out-Null
$out | Set-Content -Encoding UTF8 $log
$out
$pw = $null
