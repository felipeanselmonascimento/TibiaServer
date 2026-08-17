# E2E da Exaltation Forge (ponte forgeData/onOpenForge/forgeResultData/
# onBrowseForgeHistory do rubinot_compat + mods/game_forge).
#
# O probe loga na @test3 (Knight 3), semeia via !forgetest (talkaction temporaria
# zz_forge_e2e.lua), e roda: conversoes (dust->slivers, slivers->core, aumento de
# limite), fusion t0 com improve/tierLoss, fusion t9->t10 (tier maximo do
# sanguine blade), transfer do t10 para o cudgel e a aba History. Resultados:
#   <user-dir>\probe_results.json  - um registro por teste
#   <user-dir>\shots\*.png         - screenshots de cada fase
#
# Requisitos: stack docker local no ar, talkaction zz_forge_e2e.lua carregada e
# forgeBaseSuccessRate = 100 no config-overrides (fusao determinista).
# Uso:  powershell -File tools\e2e\run_forge_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_forge_probe'
$probeDst = Join-Path $client 'mods\zz_forge_probe'
$userDir = Join-Path $env:TEMP ("forge_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force

$proc = $null
try {
    $env:TIBIASERVER_DEV = '1'
    $proc = Start-Process -FilePath (Join-Path $client 'otclient.exe') `
        -ArgumentList "--user-dir=$userDir" -WorkingDirectory $client -PassThru
    Write-Host "client PID $($proc.Id), user-dir $userDir"

    $results = Join-Path $userDir 'probe_results.json'
    $deadline = (Get-Date).AddMinutes(6)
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
