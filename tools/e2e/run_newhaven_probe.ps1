# E2E do nascimento na Newhaven (a ilha de iniciante do 15.12, que aposentou a
# Dawnport).
#
# Valida o que o jogador ve ao entrar com um personagem recem-criado: acorda na
# praia (32534,32513,7), sem vocacao, level 1 e de maos vazias — o kit so vem
# depois de escolher a classe no altar da ilha.
#   <user-dir>\probe_results.json  - um registro por teste
#   <user-dir>\shots\*.png         - a tela do nascimento
#
# Requisitos: stack docker local no ar (login 8088) e a conta @newhaven/test com
# um personagem copiado do "Newhaven Sample" (level 1, vocacao 0, town 33). Para
# repetir do zero, apague o personagem — depois do primeiro login ele ja tem a
# storage de morador e nao e mais teleportado.
# Uso:  powershell -File tools\e2e\run_newhaven_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_newhaven_probe'
$probeDst = Join-Path $client 'mods\zz_newhaven_probe'
$userDir = Join-Path $env:TEMP ("newhaven_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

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
