# E2E do Auto Training do game_helper com exercise dummy CUSTOM.
#
# O getExerciseDummy procurava o dummy por uma lista fechada de ids que veio do
# client do RubinOT (61621..65902) -- inexistentes no nosso datapack. Dummy custom
# comprado na loja (55100, 54993, ...) so' rendia 'No exercise dummy found.'.
# A lista agora sai do items.xml (tools/gen_helper_training_ids.py).
#
#   <user-dir>\probe_results.json  - um registro por teste
#   <user-dir>\shots\*.png         - dummy no chao e treino
#
# Requisitos: stack docker local no ar (login 8088) e o Druid 2 (@test2) no templo
# de Thais (32369,32241,7 -- PZ) com um rubini exercise dummy (55100) e exercise
# rods (28556) na backpack.
# Uso:  powershell -File tools\e2e\run_dummy_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_dummy_probe'
$probeDst = Join-Path $client 'mods\zz_dummy_probe'
$userDir = Join-Path $env:TEMP ("dummy_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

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
