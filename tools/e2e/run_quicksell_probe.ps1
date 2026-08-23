# E2E do Quick Sell ("Sell All") do game_npctrade.
#
# O probe loga na @test4, roda o !qstest setup (NPC "E2E Trader" + itens na
# mochila), abre a loja e exercita a janela nova: lista com checkbox, Total,
# blacklist (persistida em disco), aviso de "abaixo da media" e a venda em
# lotes de 400 ms -- conferindo no servidor itens zerados e o dinheiro certo.
#
# Resultados:
#   <user-dir>\probe_results.json  - um registro por checagem
#   <user-dir>\shots\*.png         - janela, aviso, blacklist, pos-venda
#
# Requisitos: stack docker local no ar (login 8088) e conta @test4/test.
# O talkaction zz_quicksell_e2e.lua e o NPC zz_e2e_trader.lua sao instalados
# no datapack e REMOVIDOS no final (dois restarts do otbr-server-1 -- use
# -SkipServerRestart se ja estiverem instalados de uma rodada anterior).
#
# Uso:  powershell -File tools\e2e\run_quicksell_probe.ps1

param(
    [switch]$SkipServerRestart,
    [switch]$KeepServerFiles
)

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_quicksell_probe'
$probeDst = Join-Path $client 'mods\zz_quicksell_probe'
$talkSrc = Join-Path $PSScriptRoot 'zz_quicksell_e2e.lua'
$talkDst = Join-Path $repo 'server\data\scripts\talkactions\player\zz_quicksell_e2e.lua'
$npcSrc = Join-Path $PSScriptRoot 'zz_e2e_trader.lua'
$npcDst = Join-Path $repo 'server\data-otservbr-global\npc\zz_e2e_trader.lua'
$userDir = Join-Path $env:TEMP ("quicksell_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

# ATENCAO: a porta 7172 nao serve de sonda -- o docker-proxy aceita a conexao
# no host mesmo com o Canary ainda carregando mapa/scripts. O sinal honesto e a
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
Copy-Item $npcSrc $npcDst -Force
Write-Host "talkaction em $talkDst"
Write-Host "npc em $npcDst"

if (-not $SkipServerRestart) {
    Write-Host "reiniciando otbr-server-1 para carregar talkaction + NPC..."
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

    $deadline = (Get-Date).AddMinutes(5)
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

    if (-not $KeepServerFiles) {
        Remove-Item $talkDst -Force -ErrorAction SilentlyContinue
        Remove-Item $npcDst -Force -ErrorAction SilentlyContinue
        Write-Host "talkaction e NPC removidos; reiniciando otbr-server-1..."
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
