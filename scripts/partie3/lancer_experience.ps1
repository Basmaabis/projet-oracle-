param([string]$Container = 'oracle-free', [string]$LogFolder = 'logs')
$ErrorActionPreference = 'Stop'
$logDir = Join-Path $PSScriptRoot $LogFolder
New-Item -ItemType Directory -Force $logDir | Out-Null
if (-not $env:COMMERCE_PASSWORD) {
    $secret = Read-Host 'Mot de passe COMMERCE_APP' -AsSecureString
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secret)
    try { $password = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
} else { $password = $env:COMMERCE_PASSWORD }
if ($password -match '["\r\n]') { throw 'Mot de passe incompatible avec cette connexion SQL*Plus' }
$runId = Get-Date -Format 'yyyyMMddHHmmss'
$samples = [Collections.Generic.List[object]]::new()
$created = $false
function Invoke-App([string]$action, [string]$scenario, [string]$phase) {
    $sql = "SET ECHO OFF VERIFY OFF`nWHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK`nCONNECT COMMERCE_APP/`"$password`"@//localhost:1521/FREEPDB1`nDEFINE EXP_ACTION=$action`nDEFINE EXP_SCENARIO=$scenario`nDEFINE EXP_PHASE=$phase`nDEFINE EXP_RUN=$runId`n@/scripts/scripts/partie3/06_optimisation.sql`nEXIT`n"
    $out = $sql | docker exec -i $Container sqlplus -s -L /nolog
    if ($LASTEXITCODE -ne 0) { throw ($out -join "`n") }
    return $out
}
function Invoke-Observer([string]$sql) {
    $head = "WHENEVER SQLERROR EXIT SQL.SQLCODE`nSET HEADING OFF FEEDBACK OFF PAGESIZE 0 LINESIZE 250 SERVEROUTPUT ON SIZE UNLIMITED`n"
    $out = ($head + $sql + "`nEXIT`n") | docker exec -i -e ORACLE_PDB_SID=FREEPDB1 $Container sqlplus -s -L '/ as sysdba'
    if ($LASTEXITCODE -ne 0) { throw ($out -join "`n") }
    return $out
}
function Get-Metric([string]$tag) {
    $out = Invoke-Observer "SELECT 'METRIC|'||NVL(SUM(executions),0)||'|'||NVL(SUM(buffer_gets),0)||'|'||NVL(SUM(elapsed_time),0)||'|'||NVL(SUM(rows_processed),0) FROM v`$sql WHERE parsing_schema_name='COMMERCE_APP' AND INSTR(sql_text,'/* $tag */')>0;"
    $line = $out | Where-Object { $_ -match '^METRIC\|' } | Select-Object -First 1
    if (-not $line) { throw "Mesure absente pour $tag" }
    $parts = $line.Trim().Split('|')
    return ,@([long]$parts[1],[long]$parts[2],[long]$parts[3],[long]$parts[4])
}
try {
    Invoke-App STATS R1_G BASE | Add-Content (Join-Path $logDir '06_optimisation.log')
    Invoke-App COST R1_G BASE | Add-Content (Join-Path $logDir 'cout_sans_index.log')
    foreach ($phase in @('BASE','INDEX','REWRITE','TRADE')) {
        if ($phase -eq 'INDEX') {
            Invoke-App INDEX R1_G BASE | Add-Content (Join-Path $logDir 'index.log')
            $created = $true
            Invoke-App SPACE R1_G BASE | Add-Content (Join-Path $logDir 'index.log')
            Invoke-App COST R1_G BASE | Add-Content (Join-Path $logDir 'cout_avec_index.log')
        }
        $scenarios = if ($phase -eq 'TRADE') { @('R3_T') } else { @('R1_G','R1_T','R2_M','R2_A','R3_T') }
        foreach ($scenario in $scenarios) {
            $eq = Invoke-App EQUIV $scenario $phase
            ($eq -join "`n") | Add-Content (Join-Path $logDir 'equivalences.log')
            $tag = "EXP_${scenario}_${phase}_$runId"
            $previous = $null
            foreach ($iteration in 0..5) {
                $out = Invoke-App RUN $scenario $phase
                $out | Add-Content (Join-Path $logDir 'executions.log')
                $m = Get-Metric $tag
                if ($iteration -gt 0) {
                    if (($m[0]-$previous[0]) -ne 1) { throw "Nombre d'exÃ©cutions inattendu pour $tag" }
                    $samples.Add([pscustomobject]@{
                        Scenario=$scenario; Phase=$phase; Run=$iteration
                        Gets=($m[1]-$previous[1]); Milliseconds=($m[2]-$previous[2])/1000
                        Rows=($m[3]-$previous[3])
                    })
                }
                $previous = $m
            }
            $planSql = @"
BEGIN
 FOR r IN (SELECT sql_id,child_number FROM v`$sql
  WHERE parsing_schema_name='COMMERCE_APP' AND INSTR(sql_text,'/* $tag */')>0
    AND plan_hash_value<>0 AND executions>0
  ORDER BY executions DESC,last_active_time DESC FETCH FIRST 1 ROW ONLY) LOOP
  FOR p IN (SELECT plan_table_output FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(r.sql_id,r.child_number,'ALLSTATS LAST'))) LOOP
   DBMS_OUTPUT.PUT_LINE(p.plan_table_output);
  END LOOP;
 END LOOP;
END;
/
"@
            Invoke-Observer $planSql | Set-Content (Join-Path $logDir "plan_${scenario}_$phase.log")
            Write-Output "$scenario $phase terminÃ©"
        }
    }
} finally {
    $samples | Export-Csv -NoTypeInformation -Encoding utf8 (Join-Path $logDir 'mesures.csv')
    if ($created) { Invoke-App DROP R1_G BASE | Add-Content (Join-Path $logDir 'index.log') }
    $password = $null
}
function Median($values) { $sorted = @($values | Sort-Object); return $sorted[[int]($sorted.Count/2 - 0.5)] }
$summary = $samples | Group-Object Scenario,Phase | ForEach-Object {
    $g = $_.Group
    [pscustomobject]@{ Scenario=$g[0].Scenario; Phase=$g[0].Phase
      MedianMs=(Median $g.Milliseconds); MedianGets=(Median $g.Gets); Rows=$g[0].Rows }
}
$summary | Export-Csv -NoTypeInformation -Encoding utf8 (Join-Path $logDir 'medianes.csv')
$summary | Format-Table -AutoSize
