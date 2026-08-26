# E2E das duas primeiras missoes da Targuna concedidas no level 10.
#
# creaturescripts_level10_grant.lua entrega, uma unica vez por personagem:
#   "An Ancient Enemy"     -> estado 4 + 2 platinum + 1500 xp
#   "A Long Lost Treasure" -> estado 4 + adventurer backpack (com corda)
# mais um banner "Quest completed" por missao. O gatilho e' o onAdvance para o
# level 10; quem ja passou dele ganha no login — e' esse caminho que o probe
# exercita (nao da para forjar um level up pelo client).
#
# Preparo (este script faz sozinho, via banco):
#   - "Sorcerer Noob 11" (@test11, guid 109) vai a level 12 (exp 17600);
#   - storages da Targuna e as kv do brinde sao apagadas para re-rodar.
#     ATENCAO: o kv do Canary tem cache em memoria — se o char ja logou desde
#     o ultimo boot do server, reinicie o otbr-server-1 antes.
#   - no fim, o char volta para level 8 (exp 4200).
#
# Alem dos checks do client, o runner confere no banco (depois do logout) que
# os itens das duas recompensas foram parar na mochila.
#
# Requisitos: stack docker local no ar (login 8088 + otbr-db-1).
# Uso:  powershell -File tools\e2e\run_targuna10_probe.ps1

$ErrorActionPreference = 'Stop'

$GUID = 109   # Sorcerer Noob 11, @test11
$LEVEL_TESTE = 12
$EXP_TESTE = 17600   # exatamente o level 12
$LEVEL_ORIGINAL = 8
$EXP_ORIGINAL = 4200 # exatamente o level 8

$ADVENTURER_BACKPACK = 53074
$PLATINUM = 3035
$ROPE = 3003

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_targuna10_probe'
$probeDst = Join-Path $client 'mods\zz_targuna10_probe'
$userDir = Join-Path $env:TEMP ("targuna10_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

function Invoke-Db($sql) {
    # SQL por stdin: aspas aninhadas (ps1 -> sh -> mariadb) truncavam o comando
    $sql | docker exec -i otbr-db-1 sh -c 'mariadb -uroot -p"$MARIADB_ROOT_PASSWORD" canary'
    if ($LASTEXITCODE -ne 0) { throw "SQL falhou: $sql" }
}

function Get-Db($sql) {
    $sql | docker exec -i otbr-db-1 sh -c 'mariadb -uroot -p"$MARIADB_ROOT_PASSWORD" canary -N'
}

function Wait-Offline {
    $tent = 0
    while ($true) {
        $on = Get-Db "SELECT COUNT(*) FROM players_online WHERE player_id = $GUID;"
        if ($on -eq '0') { break }
        $tent++
        if ($tent -gt 20) { throw "guid $GUID nao saiu de players_online" }
        Write-Host "guid $GUID ainda online, aguardando..."
        Start-Sleep -Seconds 3
    }
    Start-Sleep -Seconds 2   # folga para o save do logout terminar
}

Wait-Offline

Write-Host "preparo: guid $GUID em level $LEVEL_TESTE + limpeza das storages/kv da Targuna"
Invoke-Db "UPDATE players SET level = $LEVEL_TESTE, experience = $EXP_TESTE WHERE id = $GUID;"
# 49162 AncientEnemy, 49163 LongLostTreasure, 49164 piratas, 49166 ovos, 49168 questline
Invoke-Db "DELETE FROM player_storage WHERE player_id = $GUID AND ``key`` IN (49162, 49163, 49164, 49166, 49168);"
Invoke-Db "DELETE FROM kv_store WHERE key_name LIKE 'player.$GUID.elysera.targuna-level10-%';"
# as recompensas de rodadas anteriores atrapalhariam a contagem final
Invoke-Db "DELETE FROM player_items WHERE player_id = $GUID AND itemtype = $ADVENTURER_BACKPACK;"

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force

$platAntes = [int](Get-Db "SELECT IFNULL(SUM(count), 0) FROM player_items WHERE player_id = $GUID AND itemtype = $PLATINUM;")

$proc = $null
$results = Join-Path $userDir 'probe_results.json'
try {
    $env:TIBIASERVER_DEV = '1'
    $proc = Start-Process -FilePath (Join-Path $client 'otclient.exe') `
        -ArgumentList "--user-dir=$userDir" -WorkingDirectory $client -PassThru
    Write-Host "client PID $($proc.Id), user-dir $userDir"

    $deadline = (Get-Date).AddMinutes(4)
    while ((Get-Date) -lt $deadline) {
        if ((Test-Path $results) -and (Select-String -Path $results -Pattern '"done"' -Quiet)) { break }
        if ($proc.HasExited) { break }
        Start-Sleep -Seconds 3
    }
} finally {
    if ($proc -and -not $proc.HasExited) {
        Start-Sleep -Seconds 4   # deixa o safeLogout acontecer
        Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
    }
    Remove-Item $probeDst -Recurse -Force -ErrorAction SilentlyContinue
}

# ---- checks de banco (o save do logout ja escreveu a mochila) ----
$itemChecks = @()
try {
    Wait-Offline
    $bp = [int](Get-Db "SELECT COUNT(*) FROM player_items WHERE player_id = $GUID AND itemtype = $ADVENTURER_BACKPACK;")
    $rope = [int](Get-Db "SELECT COUNT(*) FROM player_items WHERE player_id = $GUID AND itemtype = $ROPE;")
    $platDepois = [int](Get-Db "SELECT IFNULL(SUM(count), 0) FROM player_items WHERE player_id = $GUID AND itemtype = $PLATINUM;")

    $itemChecks += [pscustomobject]@{ kind = 'db'; name = 'adventurer-backpack'; ok = ($bp -ge 1); detail = "unidades=$bp" }
    $itemChecks += [pscustomobject]@{ kind = 'db'; name = 'corda-dentro'; ok = ($rope -ge 1); detail = "unidades=$rope" }
    $itemChecks += [pscustomobject]@{ kind = 'db'; name = 'platinum-+2'; ok = (($platDepois - $platAntes) -ge 2); detail = "antes=$platAntes depois=$platDepois" }

    $st = Get-Db "SELECT ``key``, value FROM player_storage WHERE player_id = $GUID AND ``key`` IN (49162, 49163, 49168) ORDER BY ``key``;"
    $itemChecks += [pscustomobject]@{ kind = 'db'; name = 'storages'; ok = $true; detail = ($st -join ' ; ') }
} finally {
    Start-Sleep -Seconds 2
    try { Invoke-Db "UPDATE players SET level = $LEVEL_ORIGINAL, experience = $EXP_ORIGINAL WHERE id = $GUID;" } catch {
        Write-Warning "nao consegui devolver o level do guid $GUID para $LEVEL_ORIGINAL : $_"
    }
}

if (-not (Test-Path $results)) {
    Write-Error "probe nao produziu resultados em $results"
}

# ConvertFrom-Json do PS 5.1 devolve o array inteiro como UM objeto: o foreach
# desenrola (um "+= @(...)" aninharia tudo num Object[] so)
$data = @()
foreach ($r in (Get-Content $results -Raw | ConvertFrom-Json)) { $data += $r }
foreach ($r in $itemChecks) { $data += $r }
$fails = @($data | Where-Object { -not $_.ok })
Write-Host ("registros: {0}   falhas: {1}" -f $data.Count, $fails.Count)
foreach ($r in $data) {
    Write-Host ("  [{0}] {1} ok={2} {3}" -f $r.kind, $r.name, $r.ok, $r.detail)
}
Write-Host "screenshots em $userDir\shots"
if ($fails.Count -gt 0) { exit 1 }
