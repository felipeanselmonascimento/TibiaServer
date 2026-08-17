# E2E da janela de morte (respawn 0x0F nos botoes Ok/Store + m_dead limpo no
# processEnterGame).
#
# Requisitos: stack docker local no ar e o talkaction !e2edie no datapack:
#   Copy-Item tools\e2e\zz_e2e_die.lua server\data\scripts\talkactions\player\
#   docker restart otbr-server-1
# (remover o arquivo e reiniciar de novo ao terminar — ele mata o proprio char
# de qualquer conta cujo nome termine em numero)
# Uso:  powershell -File tools\e2e\run_death_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_death_probe'
$probeDst = Join-Path $client 'mods\zz_death_probe'
$userDir = Join-Path $env:TEMP ("death_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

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
    Start-Sleep -Seconds 3   # logout limpo antes do kill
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
    Write-Host ("  {0} ok={1} {2}" -f $r.name, $r.ok, $r.detail)
}
Write-Host "screenshots em $userDir\death_probe_shots"
