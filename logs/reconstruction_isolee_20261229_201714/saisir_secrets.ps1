$ErrorActionPreference = 'Stop'
$destination = Join-Path $PSScriptRoot 'projet\secrets_local.sql'
if (Test-Path -LiteralPath $destination) { throw 'Un fichier prive existe deja : aucune substitution automatique.' }
$definitions = [Collections.Generic.List[string]]::new()
$definitions.Add('SET ECHO OFF VERIFY OFF DEFINE ON')
$definitions.Add("DEFINE CONFIRMATION = 'INSTANCE_ISOLEE'")
foreach ($item in @(@('p_initial_pwd','COMMERCE_APP'),@('p_operateur_pwd','APP_OPERATEUR'),@('p_reporting_pwd','APP_REPORTING'),@('incident_pwd','COMMERCE_INCIDENT'))) {
  $secure = Read-Host ('Mot de passe TEST pour ' + $item[1]) -AsSecureString
  $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
  try { $value = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
  if ($value.Length -lt 12 -or $value -cmatch '[&"''\r\n]' -or $value -cnotmatch '[A-Z]' -or $value -cnotmatch '[a-z]' -or $value -notmatch '[0-9]' -or $value -notmatch '[^A-Za-z0-9]') { throw 'Valeur incompatible : minimum 12 caracteres, majuscule, minuscule, chiffre, symbole ; sans esperluette ni guillemets.' }
  $definitions.Add("DEFINE " + $item[0] + " = '" + $value + "'")
  $value = $null
}
[IO.File]::WriteAllLines($destination, $definitions, [Text.UTF8Encoding]::new($false))
$definitions.Clear()
Write-Host 'Secrets de TEST enregistres localement, sans affichage. Confirmer prets dans le chat.'