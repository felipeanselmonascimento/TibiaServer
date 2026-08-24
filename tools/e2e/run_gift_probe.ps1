# E2E da caixa de presente de level 15 (game_levelreward, layout RubinOT).
#
# O probe loga no "Sorcerer 2" da @test2, espera o botao-presente, abre a janela
# de escolha (replica da exerciseSelectionWindow), valida geometria/7 slots/
# Recommended/selecao, confirma e confere as 500 charges na backpack.
#   <user-dir>\probe_results.json  - um registro por teste
#   <user-dir>\shots\*.png         - botao no mapa, janela, selecao e claim
#
# Requisitos: stack docker local no ar (login 8088), conta @test2/test e o
# storage 45001 dos chars da @test2 limpo no banco:
#   docker exec otbr-db-1 mariadb -uroot -proot canary -e "DELETE ps FROM player_storage ps JOIN players p ON ps.player_id=p.id JOIN accounts a ON p.account_id=a.id WHERE a.email='@test2' AND ps.``key``=45001;"
# Uso:  powershell -File tools\e2e\run_gift_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_gift_probe'
$probeDst = Join-Path $client 'mods\zz_gift_probe'
$userDir = Join-Path $env:TEMP ("gift_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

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
