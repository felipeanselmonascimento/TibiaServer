# E2E da janela de Options (client_settings).
#
# Copia o mod zz_options_probe para client/mods, abre o client com user-dir
# isolado, loga na @test2, exercita a janela inteira (paineis, widgets, applies,
# resets, Ok/Apply/Cancel, prova visual dos toggles de HUD) e grava:
#   <user-dir>\probe_results.json  - um registro por teste
#   <user-dir>\probe_log.txt       - warnings/erros capturados via setOnLog
#   <user-dir>\shots\*.png         - screenshot de cada painel + hud on/off
# Ao final REMOVE o mod de client/mods (nunca pode ir num publish) e mata o
# client pelo PID (g_app.exit() nao derruba o processo neste client).
#
# Requisitos: stack docker local no ar (login 8088) e conta @test2/test.
# Uso:  powershell -File tools\e2e\run_options_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_options_probe'
$probeDst = Join-Path $client 'mods\zz_options_probe'
$userDir = Join-Path $env:TEMP ("options_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force

$proc = $null
try {
    $env:TIBIASERVER_DEV = '1'
    $proc = Start-Process -FilePath (Join-Path $client 'otclient.exe') `
        -ArgumentList "--user-dir=$userDir" -WorkingDirectory $client -PassThru
    Write-Host "client PID $($proc.Id), user-dir $userDir"

    $results = Join-Path $userDir 'probe_results.json'
    $deadline = (Get-Date).AddMinutes(5)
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
foreach ($f in $fails) {
    Write-Host ("  [{0}] {1} :: {2}" -f $f.kind, $f.name, $f.detail)
}
Write-Host "screenshots em $userDir\shots"
