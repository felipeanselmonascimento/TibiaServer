# E2E do Soul/Cap do inventario (shim tokformat + centralizacao do valor).
#
# O probe loga na @test2 e valida: tokformat (bind do RubinOT recriado no
# rubinot_compat), capLabel preenchido no caminho normal e no caminho GM
# (free cap = maxu32/100, que antes estourava e deixava "Cap:" vazio).
# Screenshots do inventario nos dois estados para conferir a centralizacao.
#   <user-dir>\probe_results.json  - um registro por teste
#   <user-dir>\shots\*.png         - inventario normal e no valor de GM
#
# Requisitos: stack docker local no ar (login 8088) e conta @test2/test.
# Uso:  powershell -File tools\e2e\run_soulcap_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_soulcap_probe'
$probeDst = Join-Path $client 'mods\zz_soulcap_probe'
$userDir = Join-Path $env:TEMP ("soulcap_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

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
