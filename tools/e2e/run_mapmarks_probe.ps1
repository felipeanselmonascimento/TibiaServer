# E2E do mapa marcado como o do RubinOT: os ~5900 marcadores deles
# (RealMap.addWorldMarkers) + os nomes das areas do map.dat (setAreaLabels),
# no Map View, no huntfinder e no mapa da Cyclopedia.
# Loga com @test2 e roda os checks do zz_mapmarks_probe.
# Uso:  powershell -File tools\e2e\run_mapmarks_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_mapmarks_probe'
$probeDst = Join-Path $client 'mods\zz_mapmarks_probe'
$userDir = Join-Path $env:TEMP ("mapmarks_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force

# pacote de minimapa no user-dir: o raster colorido aparece nos screenshots
# (sem ele o Map View fica preto e so da para conferir label/icone, nao o visual)
$pack = Join-Path $client 'minimap-pack\minimap.otmm'
if (Test-Path $pack) { Copy-Item $pack (Join-Path $userDir 'minimap.otmm') }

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
        Start-Sleep -Seconds 2
    }
} finally {
    if ($proc -and -not $proc.HasExited) {
        Start-Sleep -Seconds 4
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
