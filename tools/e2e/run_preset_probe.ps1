# E2E do botao de Equipment Preset da action bar.
#
# O clique chama `g_game.sendEquipmentPreset` (actionbar.lua:2235) -- bind de C++ do
# client do RubinOT que aqui caia no auto-stub do rubinot_compat: clique sem erro e
# sem efeito. O compat passou a implementar a chamada como uma sequencia de
# `equipItemId`, resolvida pelo Game::playerEquipItem do Canary.
#
#   <user-dir>\probe_results.json  - um registro por teste
#   <user-dir>\shots\*.png         - antes e depois do preset
#
# Requisitos: stack docker local no ar (login 8088) e leather helmet (3355), chain
# legs (3558) e steel boots (3554) na backpack do Druid 2 (@test2) -- INSERT em
# player_items com o char offline serve (pid = sid da backpack, attributes = '').
# Uso:  powershell -File tools\e2e\run_preset_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_preset_probe'
$probeDst = Join-Path $client 'mods\zz_preset_probe'
$userDir = Join-Path $env:TEMP ("preset_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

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
