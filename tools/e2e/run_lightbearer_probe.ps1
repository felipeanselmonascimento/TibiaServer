# E2E do evento The Lightbearer (Temple of Light, 8.54). Requer a stack docker
# local. Poe o Knight 2 (@test2, player 27) no grupo god ao lado do Lucius de
# Yalahar, com inventario limpo + mochila e os storages/kv do evento zerados, e
# roda o ciclo inteiro (ver zz_lightbearer_probe/probe.lua).
# Uso:  powershell -File tools\e2e\run_lightbearer_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_lightbearer_probe'
$probeDst = Join-Path $client 'mods\zz_lightbearer_probe'
$userDir = Join-Path $env:TEMP ("lightbearer_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))
$playerId = 27

function Sql([string]$query) {
    $pw = (docker exec otbr-db-1 printenv MARIADB_ROOT_PASSWORD 2>$null)
    if (-not $pw) { $pw = (docker exec otbr-db-1 printenv MYSQL_ROOT_PASSWORD) }
    docker exec otbr-db-1 mariadb -uroot -p"$pw" canary -N -e $query
}

# ao lado do Lucius do Magician Quarter de Yalahar
Sql "UPDATE players SET group_id=6, posx=32893, posy=31089, posz=7 WHERE id=$playerId;" | Out-Null
Sql "UPDATE accounts SET type=6 WHERE id=(SELECT account_id FROM players WHERE id=$playerId);" | Out-Null
# storages do evento zerados
Sql "DELETE FROM player_storage WHERE player_id=$playerId AND ``key`` IN (42504,42505,42506);" | Out-Null
# inventario limpo + mochila vazia (findPlayerItem nao ve container fechado; o
# probe abre a mochila ao logar)
Sql "DELETE FROM player_items WHERE player_id=$playerId;" | Out-Null
Sql "INSERT INTO player_items (player_id, pid, sid, itemtype, count, attributes) VALUES ($playerId, 3, 101, 2854, 1, '');" | Out-Null
# estado global do evento zerado
Sql "DELETE FROM kv_store WHERE key_name LIKE '%lightbearer%';" 2>$null | Out-Null

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force

$proc = $null
$results = Join-Path $userDir 'probe_results.json'
try {
    $env:TIBIASERVER_DEV = '1'
    $proc = Start-Process -FilePath (Join-Path $client 'otclient.exe') `
        -ArgumentList "--user-dir=$userDir" -WorkingDirectory $client -PassThru
    Write-Host "client PID $($proc.Id), user-dir $userDir"

    $deadline = (Get-Date).AddMinutes(6)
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
    Write-Host "SEM RESULTADOS ($results)" -ForegroundColor Red
    exit 1
}

$data = Get-Content $results -Raw | ConvertFrom-Json
$falhas = 0
foreach ($r in $data) {
    if ($r.kind -eq 'done') { continue }
    if ($r.kind -eq 'msgs') { Write-Host "[msgs] $($r.detail)" -ForegroundColor DarkGray; continue }
    $cor = if ($r.ok) { 'Green' } else { 'Red' }
    if (-not $r.ok) { $falhas++ }
    Write-Host ("[{0}] {1}: {2}  {3}" -f $r.kind, $r.name, $(if ($r.ok) { 'OK' } else { 'FALHOU' }), $r.detail) -ForegroundColor $cor
}
$total = ($data | Where-Object { $_.kind -ne 'done' -and $_.kind -ne 'msgs' }).Count
Write-Host ""
Write-Host ("{0}/{1} checks OK (user-dir {2})" -f ($total - $falhas), $total, $userDir) -ForegroundColor $(if ($falhas -eq 0) { 'Green' } else { 'Red' })
exit $(if ($falhas -eq 0) { 0 } else { 1 })
