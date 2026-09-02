# E2E das Linked Tasks (port RubinOT). Requer a stack docker local no ar.
# Poe o Knight 2 (@test2, player 27) no grupo god so' durante o teste (o /ltask e'
# talkaction de god), loga e roda a cadeia da sala 1 fim a fim (scroll -> kill de
# Goblin real -> recompensa -> cadeia -> bau -> NPC da sala 3 -> portal da ilha).
# No fim confere no banco: gold no bank, storages do sistema e itens no inbox.
# Uso:  powershell -File tools\e2e\run_ltask_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_ltask_probe'
$probeDst = Join-Path $client 'mods\zz_ltask_probe'
$userDir = Join-Path $env:TEMP ("ltask_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))
$playerId = 27

function Sql([string]$query) {
    $pw = (docker exec otbr-db-1 printenv MARIADB_ROOT_PASSWORD 2>$null)
    if (-not $pw) { $pw = (docker exec otbr-db-1 printenv MYSQL_ROOT_PASSWORD) }
    docker exec otbr-db-1 mariadb -uroot -p"$pw" canary -N -e $query
}

# espera o char sair do online (save de rodada anterior desce DEPOIS do kill do client
# e ressuscitaria os storages que vamos limpar)
for ($i = 0; $i -lt 30; $i++) {
    $on = (Sql "SELECT COUNT(*) FROM players_online WHERE player_id=$playerId;") | Select-Object -Last 1
    if ([int]$on -eq 0) { break }
    Start-Sleep -Seconds 3
}

$bankBefore = [long]((Sql "SELECT balance FROM players WHERE id=$playerId;") | Select-Object -Last 1)
Write-Host "antes: bank=$bankBefore"
# limpa estado de rodadas anteriores do proprio probe
Sql "DELETE FROM player_storage WHERE player_id=$playerId AND ``key`` BETWEEN 61310000 AND 61310039;" | Out-Null
Sql "UPDATE players SET group_id=6 WHERE id=$playerId;" | Out-Null
Sql "UPDATE accounts SET type=6 WHERE id=(SELECT account_id FROM players WHERE id=$playerId);" | Out-Null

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
    Write-Host "FALHOU: sem probe_results.json em $userDir" -ForegroundColor Red
    exit 1
}

$json = Get-Content $results -Raw | ConvertFrom-Json
$falhas = 0
foreach ($r in $json) {
    if ($r.kind -eq 'done') { continue }
    $tag = if ($r.ok) { 'OK  ' } else { $falhas++; 'FAIL' }
    $color = if ($r.ok) { 'Green' } else { 'Red' }
    Write-Host ("[{0}] {1}/{2}  {3}" -f $tag, $r.kind, $r.name, $r.detail) -ForegroundColor $color
}

# ---- checagens no banco. O logout do probe e' bloqueado pelo combate (matou goblin),
# entao o save so' desce quando o servidor kicka a conexao morta (~1 min) — esperar.
for ($i = 0; $i -lt 40; $i++) {
    $on = (Sql "SELECT COUNT(*) FROM players_online WHERE player_id=$playerId;") | Select-Object -Last 1
    if ([int]$on -eq 0) { break }
    Start-Sleep -Seconds 3
}
$bankAfter = [long]((Sql "SELECT balance FROM players WHERE id=$playerId;") | Select-Object -Last 1)
$chk = @()
$chk += , @("bank +10000 (task 1)", (($bankAfter - $bankBefore) -ge 10000), "delta=$($bankAfter - $bankBefore)")
$sv = @{}
foreach ($row in (Sql "SELECT ``key``, value FROM player_storage WHERE player_id=$playerId AND ``key`` BETWEEN 61310000 AND 61310039;")) {
    $p = "$row" -split "`t"
    if ($p.Length -ge 2) { $sv[[string]$p[0]] = [long]$p[1] }
}
$chk += , @("storage started=1", ($sv['61310000'] -eq 1), "v=$($sv['61310000'])")
$chk += , @("sala1 mask cheia", ($sv['61310021'] -eq 1048575), "v=$($sv['61310021'])")
$chk += , @("bau sala1 claimed", ($sv['61310031'] -eq 1), "v=$($sv['61310031'])")
$inbox = [int]((Sql "SELECT COUNT(*) FROM player_inboxitems WHERE player_id=$playerId;") | Select-Object -Last 1)
$chk += , @("inbox tem itens", ($inbox -gt 0), "count=$inbox")
foreach ($c in $chk) {
    $tag = if ($c[1]) { 'OK  ' } else { $falhas++; 'FAIL' }
    $color = if ($c[1]) { 'Green' } else { 'Red' }
    Write-Host ("[{0}] banco/{1}  {2}" -f $tag, $c[0], $c[2]) -ForegroundColor $color
}

$total = ($json | Where-Object { $_.kind -ne 'done' }).Count + $chk.Count
Write-Host ""
if ($falhas -eq 0) {
    Write-Host "LINKED TASKS E2E: $total/$total OK" -ForegroundColor Green
} else {
    Write-Host "LINKED TASKS E2E: $falhas falha(s) de $total (shots em $userDir\shots)" -ForegroundColor Red
    exit 1
}
