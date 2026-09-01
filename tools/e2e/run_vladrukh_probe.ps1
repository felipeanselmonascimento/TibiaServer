# E2E da luta do Vladrukh (Bloody Tusks, Summer Update 2025). Requer a stack docker local.
# Poe o Knight 2 (@test2, player 27) na 1a posicao da alavanca (32870,31422,11), no grupo
# god so' durante o teste (pula level/cooldown), com TheFatherOfVampires (49214) = 1, loga,
# puxa a alavanca, confere arena/boss/pocas e a saida. Depois mostra o log do servidor.
# Uso:  powershell -File tools\e2e\run_vladrukh_probe.ps1

param([switch]$Phase2, [switch]$Full, [switch]$NpcOnly)

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_vladrukh_probe'
$probeDst = Join-Path $client 'mods\zz_vladrukh_probe'
$userDir = Join-Path $env:TEMP ("vladrukh_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))
$playerId = 27

function Sql([string]$query) {
    $pw = (docker exec otbr-db-1 printenv MARIADB_ROOT_PASSWORD 2>$null)
    if (-not $pw) { $pw = (docker exec otbr-db-1 printenv MYSQL_ROOT_PASSWORD) }
    docker exec otbr-db-1 mariadb -uroot -p"$pw" canary -N -e $query
}

if ($NpcOnly) {
    Sql "UPDATE players SET group_id=6, posx=32893, posy=31419, posz=11 WHERE id=$playerId;" | Out-Null
    Sql "INSERT INTO player_storage (player_id, ``key``, value) VALUES ($playerId, 49214, 2) ON DUPLICATE KEY UPDATE value=2;" | Out-Null
} else {
    Sql "UPDATE players SET group_id=6, posx=32870, posy=31422, posz=11 WHERE id=$playerId;" | Out-Null
    Sql "INSERT INTO player_storage (player_id, ``key``, value) VALUES ($playerId, 49214, 1) ON DUPLICATE KEY UPDATE value=1;" | Out-Null
}
Sql "UPDATE accounts SET type=6 WHERE id=(SELECT account_id FROM players WHERE id=$playerId);" | Out-Null
Sql "INSERT INTO player_storage (player_id, ``key``, value) VALUES ($playerId, 49201, 2) ON DUPLICATE KEY UPDATE value=2;" | Out-Null

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force

$proc = $null
$results = Join-Path $userDir 'probe_results.json'
$started = Get-Date
try {
    $env:TIBIASERVER_DEV = '1'
    if ($Phase2) { $env:VLADRUKH_PROBE_PHASE2 = '1' } else { $env:VLADRUKH_PROBE_PHASE2 = '0' }
    if ($Full) { $env:VLADRUKH_PROBE_FULL = '1' } else { $env:VLADRUKH_PROBE_FULL = '0' }
    if ($NpcOnly) { $env:VLADRUKH_PROBE_NPCONLY = '1' } else { $env:VLADRUKH_PROBE_NPCONLY = '0' }
    $proc = Start-Process -FilePath (Join-Path $client 'otclient.exe') `
        -ArgumentList "--user-dir=$userDir" -WorkingDirectory $client -PassThru
    Write-Host "client PID $($proc.Id), user-dir $userDir"

    $deadline = (Get-Date).AddMinutes(7)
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
$fails = @($data | Where-Object { -not $_.ok })
Write-Host ("registros: {0}   falhas: {1}" -f $data.Count, $fails.Count)
foreach ($r in $data) {
    Write-Host ("  [{0}] {1} ok={2} {3}" -f $r.kind, $r.name, $r.ok, $r.detail)
}

Write-Host "--- servidor (docker logs, ultimas linhas relevantes):"
docker logs --tail 400 otbr-server-1 2>&1 | Select-String -Pattern 'ladrukh|Encounter|BossLever|Lua Script Error|bt\.' | Select-Object -Last 25 | ForEach-Object { "  $_" }
if ($Full) {
    Write-Host "--- banco (storages 49214 TheFatherOfVampires / 49201 Questline apos o save):"
    Start-Sleep -Seconds 8
    Sql "SELECT ``key``, value FROM player_storage WHERE player_id=$playerId AND ``key`` IN (49201, 49214);" | ForEach-Object { "  storage $_" }
}
Write-Host "screenshots em $userDir\shots"
