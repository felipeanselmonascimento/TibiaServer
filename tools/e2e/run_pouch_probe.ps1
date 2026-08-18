# E2E da Loot Pouch (gold pouch 23721) da Game Store.
#
# O probe loga na @test2 e roda o ciclo inteiro da mochila: a oferta na
# categoria "Items" (390 coins), a compra (debito + entrega na Store Inbox),
# a unicidade (OFFER_TYPE_ITEM_UNIQUE), abrir a pouch, por moeda dentro e ver
# a tranqueira ser recusada, marcar a pouch como container de loot da categoria
# Gold e finalmente o quick loot de um corpo mandando o ouro para dentro dela.
# Fecha conferindo as duas rotas de UI do client (Item:isLootPouch e
# g_game.updateLootContainer).
#
# Resultados:
#   <user-dir>\probe_results.json  - um registro por checagem
#   <user-dir>\shots\*.png         - loja, inbox, pouch, quick loot
#
# Requisitos: stack docker local no ar (login 8088) e conta @test2/test.
# O talkaction zz_pouch_e2e.lua e instalado no datapack e REMOVIDO no final
# (dois restarts do otbr-server-1 -- use -SkipServerRestart se ja estiver
# instalado de uma rodada anterior).
#
# Uso:  powershell -File tools\e2e\run_pouch_probe.ps1

param(
    [switch]$SkipServerRestart,
    [switch]$KeepTalkAction
)

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_pouch_probe'
$probeDst = Join-Path $client 'mods\zz_pouch_probe'
$talkSrc = Join-Path $PSScriptRoot 'zz_pouch_e2e.lua'
$talkDst = Join-Path $repo 'server\data\scripts\talkactions\player\zz_pouch_e2e.lua'
$userDir = Join-Path $env:TEMP ("pouch_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

# ATENCAO: a porta 7172 nao serve de sonda -- o docker-proxy aceita a conexao
# no host mesmo com o Canary ainda carregando mapa/scripts (foi o que travou a
# 1a versao deste script no "Connecting to game server"). O sinal honesto e a
# linha "server online!" no log do container.
function Wait-GameServer {
    param([string]$Since, [int]$TimeoutSeconds = 300)

    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        $log = docker logs --since $Since otbr-server-1 2>&1 | Out-String
        if ($log -match 'server online!') { return $true }
        Start-Sleep -Seconds 3
    }
    return $false
}

function Restart-GameServer {
    $since = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
    docker restart otbr-server-1 | Out-Null
    return (Wait-GameServer -Since $since)
}

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force
Copy-Item $talkSrc $talkDst -Force
Write-Host "talkaction instalado em $talkDst"

if (-not $SkipServerRestart) {
    Write-Host "reiniciando otbr-server-1 para carregar o talkaction..."
    if (-not (Restart-GameServer)) {
        Write-Error "servidor nao voltou (sem 'server online!' no log)"
    }
    Start-Sleep -Seconds 3
}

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
    Start-Sleep -Seconds 3   # logout limpo antes do kill
} finally {
    if ($proc -and -not $proc.HasExited) {
        Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
    }
    Remove-Item $probeDst -Recurse -Force -ErrorAction SilentlyContinue

    if (-not $KeepTalkAction) {
        Remove-Item $talkDst -Force -ErrorAction SilentlyContinue
        Write-Host "talkaction removido; reiniciando otbr-server-1..."
        Restart-GameServer | Out-Null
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
