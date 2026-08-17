# E2E da persistencia de aura entre relogins (fix no auras_login.lua do server:
# espelho do lookAura em kv "aura-active" via creatureOnChangeOutfit + re-attach
# no onLogin).
#
# O probe loga na @test2, aplica a aura 3 via g_game.changeOutfit, confirma o
# attach (0x34), desloga limpo, reloga e confirma que a aura voltou sozinha.
# Resultados:
#   <user-dir>\probe_results.json  - um registro por teste
#   <user-dir>\shots\*.png         - aura aplicada, aura pos-relog
#
# Requisitos: stack docker local no ar (login 8088) e conta @test2/test.
# Uso:  powershell -File tools\e2e\run_aura_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_aura_probe'
$probeDst = Join-Path $client 'mods\zz_aura_probe'
$userDir = Join-Path $env:TEMP ("aura_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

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
foreach ($r in $data) {
    Write-Host ("  [{0}] {1} ok={2} {3}" -f $r.kind, $r.name, $r.ok, $r.detail)
}
Write-Host "screenshots em $userDir\shots"
