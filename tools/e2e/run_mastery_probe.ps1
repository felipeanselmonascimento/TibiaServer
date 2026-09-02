# Sanidade do onWeaponMastered (achievements/titulos de Weapon Proficiency, SU2025).
# Requer a stack docker com a imagem elysera/canary REBUILDADA (C++ novo).
# Uso:  powershell -File tools\e2e\run_mastery_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_mastery_probe'
$probeDst = Join-Path $client 'mods\zz_mastery_probe'
$userDir = Join-Path $env:TEMP ("mastery_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))
$playerId = 27

function Sql([string]$query) {
    $pw = (docker exec otbr-db-1 printenv MARIADB_ROOT_PASSWORD 2>$null)
    if (-not $pw) { $pw = (docker exec otbr-db-1 printenv MYSQL_ROOT_PASSWORD) }
    docker exec otbr-db-1 mariadb -uroot -p"$pw" canary -N -e $query
}

Sql "UPDATE players SET group_id=6 WHERE id=$playerId;" | Out-Null
Sql "UPDATE accounts SET type=6 WHERE id=(SELECT account_id FROM players WHERE id=$playerId);" | Out-Null
# zera estado de proficiency/achievement/titulo de rodadas anteriores
Sql "DELETE FROM kv_store WHERE key_name LIKE 'player.$playerId.weapon-proficiency%' OR key_name LIKE 'player.$playerId.achievements%' OR key_name LIKE 'player.$playerId.titles%';" | Out-Null
Sql "DELETE FROM player_items WHERE player_id=$playerId AND itemtype=3264;" | Out-Null

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force

$proc = $null
$results = Join-Path $userDir 'probe_results.json'
try {
    $env:TIBIASERVER_DEV = '1'
    $proc = Start-Process -FilePath (Join-Path $client 'otclient.exe') `
        -ArgumentList "--user-dir=$userDir" -WorkingDirectory $client -PassThru
    Write-Host "client PID $($proc.Id), user-dir $userDir"

    $deadline = (Get-Date).AddMinutes(3)
    while ((Get-Date) -lt $deadline) {
        if ((Test-Path $results) -and (Select-String -Path $results -Pattern '"done"' -Quiet)) { break }
        if ($proc.HasExited) { break }
        Start-Sleep -Seconds 3
    }
} finally {
    if ($proc -and -not $proc.HasExited) {
        Start-Sleep -Seconds 5
        Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
    }
    Remove-Item $probeDst -Recurse -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 3
    Sql "UPDATE players SET group_id=1 WHERE id=$playerId;" | Out-Null
    Sql "UPDATE accounts SET type=1 WHERE id=(SELECT account_id FROM players WHERE id=$playerId);" | Out-Null
}

if (-not (Test-Path $results)) {
    Write-Error "probe nao produziu resultados em $results"
}

$data = Get-Content $results -Raw | ConvertFrom-Json
foreach ($r in $data) {
    Write-Host ("  [{0}] {1} ok={2} {3}" -f $r.kind, $r.name, $r.ok, $r.detail)
}

Write-Host "--- kv do banco (titulos/achievements pos-save):"
Sql "SELECT key_name FROM kv_store WHERE key_name LIKE 'player.$playerId.titles%' OR key_name LIKE 'player.$playerId.achievements.unlocked%';" | ForEach-Object { "  $_" }
