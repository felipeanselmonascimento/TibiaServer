# E2E dos Echo Raids (Summer Update 2026). Requer a stack docker local no ar.
# Poe o Knight 2 (@test2, player 27) no grupo god so' durante o teste (o /echo e'
# talkaction de god), loga, forca um eco de Rat com raid de Warden, pisa, mata,
# abre o corpo; depois confere no banco os kv do sistema e os charm points, e no
# log do docker a linha "[EchoRaids] ... gatilhou eco".
# Uso:  powershell -File tools\e2e\run_echo_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_echo_probe'
$probeDst = Join-Path $client 'mods\zz_echo_probe'
$userDir = Join-Path $env:TEMP ("echo_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))
$playerId = 27

function Sql([string]$query) {
    $pw = (docker exec otbr-db-1 printenv MARIADB_ROOT_PASSWORD 2>$null)
    if (-not $pw) { $pw = (docker exec otbr-db-1 printenv MYSQL_ROOT_PASSWORD) }
    docker exec otbr-db-1 mariadb -uroot -p"$pw" canary -N -e $query
}

$charmBefore = [int](Sql "SELECT charm_points FROM player_charms WHERE player_id=$playerId;")
$kvBefore = Sql "SELECT COUNT(*) FROM kv_store WHERE key_name LIKE 'player.${playerId}.echo-raids.%';"
Write-Host "antes: charm_points=$charmBefore kv echo-raids=$kvBefore"
# talkaction de god checa o TIPO DA CONTA (TalkActions::checkWord), nao so' o grupo;
# e o char nasce no templo (PZ, onde monstro nao spawna) -> rua validada 32345,32261,7
Sql "UPDATE players SET group_id=6, posx=32345, posy=32261, posz=7 WHERE id=$playerId;" | Out-Null
Sql "UPDATE accounts SET type=6 WHERE id=(SELECT account_id FROM players WHERE id=$playerId);" | Out-Null

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force

$proc = $null
$results = Join-Path $userDir 'probe_results.json'
$started = Get-Date
try {
    $env:TIBIASERVER_DEV = '1'
    $proc = Start-Process -FilePath (Join-Path $client 'otclient.exe') `
        -ArgumentList "--user-dir=$userDir" -WorkingDirectory $client -PassThru
    Write-Host "client PID $($proc.Id), user-dir $userDir"

    $deadline = (Get-Date).AddMinutes(5)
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

Write-Host "--- servidor (docker logs desde o inicio do probe):"
$since = $started.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss')
docker logs --since $since otbr-server-1 2>&1 | Select-String -Pattern 'EchoRaids|echo_raids|Lua Script Error' | ForEach-Object { "  $_" }

Write-Host "--- banco (o save do char vai no logout/kick; pode levar ~1 min):"
Start-Sleep -Seconds 8
$charmAfter = [int](Sql "SELECT charm_points FROM player_charms WHERE player_id=$playerId;")
Write-Host "  charm_points: $charmBefore -> $charmAfter"
Sql "SELECT key_name, value FROM kv_store WHERE key_name LIKE 'player.${playerId}.echo-raids.%';" | ForEach-Object { "  kv $_" }
Write-Host "screenshots em $userDir\shots"
