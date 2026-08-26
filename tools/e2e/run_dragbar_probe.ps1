# E2E do drag dos botoes da action bar (fix do onDragEnter sem return true).
#
# O probe loga no "Druid 2" da @test2, semeia um texto de magia num slot vazio
# e simula a sequencia do engine: onDragEnter (contrato do return true),
# onDragMove (seguir o mouse), drop invalido no mapa (botao restaurado, nada
# boiando) e drop valido noutro slot (acao migra).
#   <user-dir>\probe_results.json  - um registro por teste
#   <user-dir>\shots\*.png         - seed, apos drop invalido, apos drop valido
#
# Uso:  powershell -File tools\e2e\run_dragbar_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_dragbar_probe'
$probeDst = Join-Path $client 'mods\zz_dragbar_probe'
$userDir = Join-Path $env:TEMP ("dragbar_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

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
