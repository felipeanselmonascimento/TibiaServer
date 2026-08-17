# E2E do login: senha em modo session + Google via gauth (dev fake).
#
# Requisitos: stack docker local no ar com o gauth em modo dev fake @test3:
#   cd server/docker
#   $env:GAUTH_DEV_FAKE_EMAIL='@test3'; docker compose up -d gauth
# (depois do teste, recriar o gauth SEM a env para desligar o fake)
#
# O probe loga na @test2 com senha (prova o sessionKey aleatorio no game
# server), desloga, e dispara EnterGame.onGoogleClick() — o navegador abre uma
# aba local do gauth (fecha sozinho nao: pode fechar a aba depois) e o client
# completa o login da @test3 via token.
#
# Uso:  powershell -File tools\e2e\run_gauth_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_gauth_probe'
$probeDst = Join-Path $client 'mods\zz_gauth_probe'
$userDir = Join-Path $env:TEMP ("gauth_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force

$proc = $null
try {
    $env:TIBIASERVER_DEV = '1'
    $proc = Start-Process -FilePath (Join-Path $client 'otclient.exe') `
        -ArgumentList "--user-dir=$userDir" -WorkingDirectory $client -PassThru
    Write-Host "client PID $($proc.Id), user-dir $userDir"

    $results = Join-Path $userDir 'probe_results.json'
    $deadline = (Get-Date).AddMinutes(4)
    while ((Get-Date) -lt $deadline) {
        if ((Test-Path $results) -and (Select-String -Path $results -Pattern '"done"' -Quiet)) { break }
        if ($proc.HasExited) { break }
        Start-Sleep -Seconds 3
    }
} finally {
    if ($proc -and -not $proc.HasExited) {
        Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
    }
    Remove-Item $probeDst -Recurse -Force -ErrorAction SilentlyContinue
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
