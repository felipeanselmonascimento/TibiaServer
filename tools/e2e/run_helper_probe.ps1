# E2E do Change Gold e do Auto Reconnect do game_helper.
#
# Change Gold: `Helper.changeGold()` (helper.lua:2879) apontava para um singleton de
# C++ do client do RubinOT que nao existe aqui -- erro de Lua a cada ciclo e nenhuma
# moeda trocada. Auto Reconnect: so' o onConnectionError agendava a reconexao, e o
# engine do mehah nao o emite em EOF limpo (server save/kick/restart).
#
#   <user-dir>\probe_results.json  - um registro por teste
#   <user-dir>\shots\*.png         - antes e depois da troca
#
# Requisitos: stack docker local no ar (login 8088) e uma pilha de 100 gold + uma de
# 100 platinum na backpack do Druid 2 (@test2) -- INSERT em player_items com o char
# offline serve (pid = sid da backpack, attributes = UNHEX('0F64')).
# Uso:  powershell -File tools\e2e\run_helper_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_helper_probe'
$probeDst = Join-Path $client 'mods\zz_helper_probe'
$userDir = Join-Path $env:TEMP ("helper_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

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
