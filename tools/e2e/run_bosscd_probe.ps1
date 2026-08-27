# E2E do widget Boss Cooldowns (0xBD + ponte do analyser + staticdata).
# Instala um seed no servidor (setBossCooldown de Drume +1h para o char de
# teste via login event), reinicia o server, loga @test2 e confere:
# 4 Nemesis fixos "No Cooldown" + Drume com cooldown real. Remove o seed e
# reinicia o server de novo no fim.
# Requisitos: stack docker local no ar.
# Uso:  powershell -File tools\e2e\run_bosscd_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_bosscd_probe'
$probeDst = Join-Path $client 'mods\zz_bosscd_probe'
$userDir = Join-Path $env:TEMP ("bosscd_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force
Remove-Item (Join-Path $probeDst 'seed_server.lua') -ErrorAction SilentlyContinue

# seed no servidor (bind mount) + restart
$seedDst = Join-Path $repo 'server\data-otservbr-global\scripts\zz_bosscd_seed.lua'
Copy-Item (Join-Path $probeSrc 'seed_server.lua') $seedDst -Force
docker restart otbr-server-1 | Out-Null
Write-Host "aguardando o server subir com o seed..."
Start-Sleep -Seconds 25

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
    Remove-Item $seedDst -Force -ErrorAction SilentlyContinue
    docker restart otbr-server-1 | Out-Null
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
