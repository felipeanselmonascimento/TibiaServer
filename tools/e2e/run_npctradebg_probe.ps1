# Screenshot da lista de trade do npcdialog (fundo de slot nas linhas/currency).
# Uso:  powershell -File tools\e2e\run_npctradebg_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_npctradebg_probe'
$probeDst = Join-Path $client 'mods\zz_npctradebg_probe'
$userDir = Join-Path $env:TEMP ("npctradebg_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force

$proc = $null
$results = Join-Path $userDir 'probe_results.json'
try {
    $env:TIBIASERVER_DEV = '1'
    $proc = Start-Process -FilePath (Join-Path $client 'otclient.exe') `
        -ArgumentList "--user-dir=$userDir" -WorkingDirectory $client -PassThru
    Write-Host "client PID $($proc.Id), user-dir $userDir"

    $deadline = (Get-Date).AddMinutes(3)
    while ((Get-Date) -lt $deadline) {
        if ((Test-Path $results) -and (Select-String -Path $results -Pattern '"done"' -Quiet)) { break }
        if ($proc.HasExited) { break }
        Start-Sleep -Seconds 3
    }
} finally {
    if ($proc -and -not $proc.HasExited) {
        Start-Sleep -Seconds 3
        Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
    }
    Remove-Item $probeDst -Recurse -Force -ErrorAction SilentlyContinue
}

if (Test-Path $results) {
    $json = Get-Content $results -Raw | ConvertFrom-Json
    foreach ($r in $json) {
        $ok = if ($r.ok) { 'True' } else { 'False' }
        Write-Host ("  [{0}] {1} ok={2} {3}" -f $r.kind, $r.name, $ok, $r.detail)
    }
} else {
    Write-Host "sem probe_results.json em $userDir"
}
Write-Host "screenshots em $userDir\shots"
