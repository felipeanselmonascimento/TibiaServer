# E2E do "Modify" do Weapon Proficiency (SU2026). Requer a stack docker local com
# a imagem do server REBUILDADA (o Modify e C++ novo). Poe o Knight 2 (@test2,
# player 27) no grupo god no templo de Thais (PZ), com fire sword na mao e o kv
# de proficiency zerado, e roda a corrente de gates/custos/sorteio/restore
# (ver zz_wpmodify_probe/probe.lua).
# Uso:  powershell -File tools\e2e\run_wpmodify_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_wpmodify_probe'
$probeDst = Join-Path $client 'mods\zz_wpmodify_probe'
$userDir = Join-Path $env:TEMP ("wpmodify_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))
$playerId = 27

function Sql([string]$query) {
    $pw = (docker exec otbr-db-1 printenv MARIADB_ROOT_PASSWORD 2>$null)
    if (-not $pw) { $pw = (docker exec otbr-db-1 printenv MYSQL_ROOT_PASSWORD) }
    docker exec otbr-db-1 mariadb -uroot -p"$pw" canary -N -e $query
}

# o kv do Canary tem CACHE em memoria (armadilha do Castle Crasher): wipe por SQL
# nao morde com o server de pe. Restart primeiro (flush do cache), wipe depois.
docker restart otbr-server-1 | Out-Null
$deadlineBoot = (Get-Date).AddMinutes(4)
while ((Get-Date) -lt $deadlineBoot) {
    $tail = docker logs otbr-server-1 --tail 5 2>&1 | Out-String
    if ($tail -match 'online!') { break }
    Start-Sleep -Seconds 4
}

# templo de Thais (PZ) + dust folgado (o /adddusts clampa no forge_dust_level)
Sql "UPDATE players SET group_id=6, posx=32369, posy=32241, posz=7, forge_dusts=5000, forge_dust_level=5000 WHERE id=$playerId;" | Out-Null
Sql "UPDATE accounts SET type=6 WHERE id=(SELECT account_id FROM players WHERE id=$playerId);" | Out-Null
# inventario: mochila + fire sword (3280) na mao esquerda
Sql "DELETE FROM player_items WHERE player_id=$playerId;" | Out-Null
Sql "INSERT INTO player_items (player_id, pid, sid, itemtype, count, attributes) VALUES ($playerId, 3, 101, 2854, 1, ''), ($playerId, 6, 102, 3280, 1, '');" | Out-Null
# estado de proficiency zerado (xp, perks e modificacoes moram no kv)
Sql "DELETE FROM kv_store WHERE key_name LIKE 'player.$playerId.weapon-proficiency%';" 2>$null | Out-Null

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force

$proc = $null
$results = Join-Path $userDir 'probe_results.json'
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
