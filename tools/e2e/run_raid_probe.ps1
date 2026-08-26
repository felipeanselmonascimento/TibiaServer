# E2E da aba Raids do console: announce de raid (MESSAGE_RAID_ANNOUNCEMENT=250)
# tem que chegar como MessageModes.Raid e aparecer na aba "Raids".
#
# Requisitos: stack docker local no ar com a imagem elysera/canary que tem o
# MESSAGE_RAID_ANNOUNCEMENT (rebuild de 2026-08-26) e client compilado com o
# mapeamento do modo 250 (protocolcodes.cpp).
#
# O script instala o talkaction !raidtest (so contas de teste), reinicia o
# server, roda o probe no client (@test2) e remove tudo no final.
# Uso:  powershell -File tools\e2e\run_raid_probe.ps1
#   -SkipServerRestart   talkaction ja carregada de uma rodada anterior
#   -KeepTalkAction      nao remover/reiniciar no final (para iterar)

param(
    [switch]$SkipServerRestart,
    [switch]$KeepTalkAction
)

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_raid_probe'
$probeDst = Join-Path $client 'mods\zz_raid_probe'
$talkSrc = Join-Path $PSScriptRoot 'zz_raid_e2e.lua'
$talkDst = Join-Path $repo 'server\data\scripts\talkactions\player\zz_raid_e2e.lua'
$userDir = Join-Path $env:TEMP ("raid_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force
Copy-Item $talkSrc $talkDst -Force
Write-Host "talkaction instalado em $talkDst"

if (-not $SkipServerRestart) {
    Write-Host "reiniciando otbr-server-1 para carregar o talkaction..."
    docker restart otbr-server-1 | Out-Null
    Start-Sleep -Seconds 45
}

$proc = $null
try {
    $env:TIBIASERVER_DEV = '1'
    $proc = Start-Process -FilePath (Join-Path $client 'otclient.exe') `
        -ArgumentList "--user-dir=$userDir" -WorkingDirectory $client -PassThru
    Write-Host "client PID $($proc.Id), user-dir $userDir"

    $results = Join-Path $userDir 'probe_results.json'
    $deadline = (Get-Date).AddMinutes(3)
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
        docker restart otbr-server-1 | Out-Null
    }
}

if (-not (Test-Path $results)) {
    Write-Error "probe nao produziu resultados em $results"
}

$data = Get-Content $results -Raw | ConvertFrom-Json
$fails = @($data | Where-Object { -not $_.ok })
Write-Host ("registros: {0}   falhas: {1}" -f $data.Count, $fails.Count)
foreach ($r in $data) {
    Write-Host ("  {0} ok={1} {2}" -f $r.name, $r.ok, $r.detail)
}
Write-Host "screenshots em $userDir\raid_probe_shots"
