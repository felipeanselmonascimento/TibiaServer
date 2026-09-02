# E2E da Between the Lines Quest (Summer Update 2025). Requer a stack docker local.
# Poe o Knight 2 (@test2, player 27) no grupo god perto da poca de tinta de Carlin com
# Inkwing = 1 e roda a corrente inteira de mecanicas (ver zz_btl_probe/probe.lua).
# Uso:  powershell -File tools\e2e\run_btl_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_btl_probe'
$probeDst = Join-Path $client 'mods\zz_btl_probe'
$userDir = Join-Path $env:TEMP ("btl_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))
$playerId = 27

function Sql([string]$query) {
    $pw = (docker exec otbr-db-1 printenv MARIADB_ROOT_PASSWORD 2>$null)
    if (-not $pw) { $pw = (docker exec otbr-db-1 printenv MYSQL_ROOT_PASSWORD) }
    docker exec otbr-db-1 mariadb -uroot -p"$pw" canary -N -e $query
}

# perto da poca de tinta (z9, fim da caverna de Carlin importada do cache)
Sql "UPDATE players SET group_id=6, posx=32532, posy=31779, posz=9 WHERE id=$playerId;" | Out-Null
Sql "UPDATE accounts SET type=6 WHERE id=(SELECT account_id FROM players WHERE id=$playerId);" | Out-Null
# Questline=1, Inkwing=1 (Phillip pediu a caca); zera o resto da quest
Sql "INSERT INTO player_storage (player_id, ``key``, value) VALUES ($playerId, 49221, 1) ON DUPLICATE KEY UPDATE value=1;" | Out-Null
Sql "INSERT INTO player_storage (player_id, ``key``, value) VALUES ($playerId, 49222, 1) ON DUPLICATE KEY UPDATE value=1;" | Out-Null
Sql "DELETE FROM player_storage WHERE player_id=$playerId AND ``key`` IN (49223,49224,49225,49226,49227,49228,49229,49230);" | Out-Null
# cooldowns/kv de rodadas anteriores (leonard-cd, figurines, quadros, paginas devolvidas)
Sql "DELETE FROM kv_store WHERE key_name LIKE 'player.$playerId.quest.btl%';" 2>$null | Out-Null
# itens da quest que sobraram de rodadas anteriores (mochila cheia quebra o /i)
Sql "DELETE FROM player_items WHERE player_id=$playerId AND itemtype IN (50975,50979,50980,50981,51078,51079,51236,51376,51377,51380,51381,51423,51439,51440,51441,51510,51511,51512,51568,51623,51656,51657,51749,51750,51751,51752,51753,51754,51755);" | Out-Null

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force

$proc = $null
$results = Join-Path $userDir 'probe_results.json'
try {
    $env:TIBIASERVER_DEV = '1'
    $proc = Start-Process -FilePath (Join-Path $client 'otclient.exe') `
        -ArgumentList "--user-dir=$userDir" -WorkingDirectory $client -PassThru
    Write-Host "client PID $($proc.Id), user-dir $userDir"

    $deadline = (Get-Date).AddMinutes(8)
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
docker logs --tail 400 otbr-server-1 2>&1 | Select-String -Pattern 'eonard|Inkwing|btl|Encounter|Lua Script Error' | Select-Object -Last 25 | ForEach-Object { "  $_" }
Write-Host "screenshots em $userDir\shots"
