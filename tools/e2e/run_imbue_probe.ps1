# E2E do sistema de Imbuement (mods/game_tibia_imbui + protocolo 0xB2/0xEB).
#
# O probe loga na @test3 (Sorcerer 3), semeia via !imbuetest (talkaction
# temporaria zz_imbue_e2e.lua) e roda: janela do shrine, selecao de item,
# catalogo por categoria (basic/intricate/powerful), apply + clear de
# Vampirism, criacao de scroll imbuido a partir do blank scroll e uso do
# scroll no item.
#
# Requisitos: stack docker local no ar, zz_imbue_e2e.lua carregada e
# percent="100" nas 3 bases de server/data/XML/imbuements.xml.
# Uso:  powershell -File tools\e2e\run_imbue_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_imbue_probe'
$probeDst = Join-Path $client 'mods\zz_imbue_probe'
$userDir = Join-Path $env:TEMP ("imbue_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

function Sql([string]$query) {
    $pw = (docker exec otbr-db-1 printenv MARIADB_ROOT_PASSWORD 2>$null)
    if (-not $pw) { $pw = (docker exec otbr-db-1 printenv MYSQL_ROOT_PASSWORD) }
    docker exec otbr-db-1 mariadb -uroot -p"$pw" canary -N -e $query
}

# o !imbuetest e' talkaction de god: eleva a conta do Sorcerer 3 so' durante o teste
$playerId = [int](Sql "SELECT id FROM players WHERE name='Sorcerer 3';")
Sql "UPDATE players SET group_id=6 WHERE id=$playerId;" | Out-Null
Sql "UPDATE accounts SET type=6 WHERE id=(SELECT account_id FROM players WHERE id=$playerId);" | Out-Null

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
    Start-Sleep -Seconds 3
    Sql "UPDATE players SET group_id=1 WHERE id=$playerId;" | Out-Null
    Sql "UPDATE accounts SET type=1 WHERE id=(SELECT account_id FROM players WHERE id=$playerId);" | Out-Null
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
