# E2E da lista de itens do quick loot (abas "skipped loot"/"accepted loot" da
# janela Manage Loot Containers).
#
# Fecha o bug de 2026-09-10: `g_game.updateLootWhiteList` nao existia e caia no
# auto-stub do rubinot_compat -- a lista ficava so' no JSON do personagem, o
# pacote 0x91 nunca saia e a auto loot recolhia TUDO mesmo com o item marcado
# como "skipped loot".
#
# Mede por comportamento: mata um rat de loot deterministico (1 gold + 1 rope,
# do talkaction !pouchtest, o MESMO do run_pouch_probe) e conta a rope que
# entrou no jogador em quatro configuracoes de lista.
#
# Resultados:
#   <user-dir>\probe_results.json  - um registro por checagem
#   <user-dir>\shots\*.png         - uma foto por fase
#
# Requisitos: stack docker local no ar (login 8088) e conta @test2/test.
# O talkaction zz_pouch_e2e.lua e instalado no datapack e REMOVIDO no final
# (dois restarts do otbr-server-1 -- use -SkipServerRestart se ele ja estiver
# instalado de uma rodada anterior, com -KeepTalkAction).
#
# Uso:  powershell -File tools\e2e\run_lootfilter_probe.ps1

param(
    [switch]$SkipServerRestart,
    [switch]$KeepTalkAction
)

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_lootfilter_probe'
$probeDst = Join-Path $client 'mods\zz_lootfilter_probe'
$talkSrc = Join-Path $PSScriptRoot 'zz_pouch_e2e.lua'
$talkDst = Join-Path $repo 'server\data\scripts\talkactions\player\zz_pouch_e2e.lua'
$userDir = Join-Path $env:TEMP ("lootfilter_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

# A porta 7172 nao serve de sonda de boot: o docker-proxy aceita a conexao com o
# Canary ainda carregando. O sinal honesto e a linha "server online!" no log.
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
