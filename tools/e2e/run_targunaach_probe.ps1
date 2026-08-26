# E2E do Castle Crasher de brinde na chegada a Targuna.
#
# O eventcallbacks_arrival_hint.lua concede o achievement "Castle Crasher" na
# saida de PZ de quem tem town Targuna (decisao do Felipe 2026-08-26: em OT
# ninguem vai pisar em 10 castelos de areia de Aragonia). O probe valida:
#   1. a mensagem "Congratulations! You earned the achievement Castle Crasher."
#      chega ao sair da PZ;
#   2. re-entrar e re-sair da PZ NAO gera segunda mensagem (dedup do isUnlocked).
#
# Preparo (este script faz sozinho, via banco):
#   - town_id do "Sorcerer 10" (@test10, guid 104) vira 34 (Targuna) — a
#     callback so olha a town, entao a PZ do templo de Thais serve de fronteira;
#   - as chaves kv player.104.achievements.* sao apagadas para o teste ser
#     re-rodavel. ATENCAO: o kv do Canary tem cache em memoria — se o char ja
#     logou desde o ultimo boot do server, reinicie o otbr-server-1 antes.
#   - no fim, town_id volta a 8 (Thais).
#
# Requisitos: stack docker local no ar (login 8088 + otbr-db-1).
# Uso:  powershell -File tools\e2e\run_targunaach_probe.ps1

$ErrorActionPreference = 'Stop'

$GUID = 104   # Sorcerer 10, @test10

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_targunaach_probe'
$probeDst = Join-Path $client 'mods\zz_targunaach_probe'
$userDir = Join-Path $env:TEMP ("targunaach_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

function Invoke-Db($sql) {
    # SQL por stdin: aspas aninhadas (ps1 -> sh -> mariadb) truncavam o comando
    $sql | docker exec -i otbr-db-1 sh -c 'mariadb -uroot -p"$MARIADB_ROOT_PASSWORD" canary'
    if ($LASTEXITCODE -ne 0) { throw "SQL falhou: $sql" }
}

# O save do logout e' assincrono: mexer no banco com o char ainda online (ou
# recem-morto) e' sobrescrito pelo save do kick. Espera sair de players_online.
$tent = 0
while ($true) {
    $on = "SELECT COUNT(*) FROM players_online WHERE player_id = $GUID;" |
        docker exec -i otbr-db-1 sh -c 'mariadb -uroot -p"$MARIADB_ROOT_PASSWORD" canary -N'
    if ($on -eq '0') { break }
    $tent++
    if ($tent -gt 20) { throw "guid $GUID nao saiu de players_online" }
    Write-Host "guid $GUID ainda online, aguardando..."
    Start-Sleep -Seconds 3
}
Start-Sleep -Seconds 2   # folga para o save do logout terminar

Write-Host "preparo: town 34, dock de Targuna + limpeza do kv de achievements do guid $GUID"
# 31938,31929,7 = TARGUNA_DOCK (destino da Anna); a PZ do dock termina em
# y=31929 — um passo ao sul e' a saida de PZ real do recem-chegado
Invoke-Db "UPDATE players SET town_id = 34, posx = 31938, posy = 31929, posz = 7 WHERE id = $GUID;"
Invoke-Db "DELETE FROM kv_store WHERE key_name LIKE 'player.$GUID.achievements.%';"
# limpa tambem os storages da chegada (ArrivalHint 49161 / Questline 49168)
# para o teste reproduzir a PRIMEIRA chegada
Invoke-Db "DELETE FROM player_storage WHERE player_id = $GUID AND ``key`` IN (49161, 49168);"

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force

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
    Start-Sleep -Seconds 3       # o save do logout escreve town 34 de novo
    try { Invoke-Db "UPDATE players SET town_id = 8 WHERE id = $GUID;" } catch {
        Write-Warning "nao consegui devolver a town do guid $GUID para 8: $_"
    }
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
Write-Host "screenshots em $userDir\shots"
if ($fails.Count -gt 0) { exit 1 }
