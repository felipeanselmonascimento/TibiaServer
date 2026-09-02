# E2E das animacoes de auto-attack melee (port do oficial 15.12). Requer a stack
# docker local no ar e o client compilado com os binds g_client.*MeleeAttackAnimation*.
# Poe o Knight 2 (@test2, player 27) no grupo god so' durante o teste (o /ltask tppos
# e o /m sao talkactions de god), loga, invoca Trolls e confere que o servidor manda
# um efeito 304..309 por golpe basico (contador C++ no client). Antes disso valida a
# tabela gerada (gen_attack_anim_data.py) por amostragem.
# Uso:  powershell -File tools\e2e\run_atkanim_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_atkanim_probe'
$probeDst = Join-Path $client 'mods\zz_atkanim_probe'
$userDir = Join-Path $env:TEMP ("atkanim_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))
$playerId = 27
$falhas = 0

function Sql([string]$query) {
    $pw = (docker exec otbr-db-1 printenv MARIADB_ROOT_PASSWORD 2>$null)
    if (-not $pw) { $pw = (docker exec otbr-db-1 printenv MYSQL_ROOT_PASSWORD) }
    docker exec otbr-db-1 mariadb -uroot -p"$pw" canary -N -e $query
}

function Check([string]$name, [bool]$ok, [string]$detail) {
    $tag = if ($ok) { 'OK  ' } else { $script:falhas++; 'FAIL' }
    $color = if ($ok) { 'Green' } else { 'Red' }
    Write-Host ("[{0}] {1}  {2}" -f $tag, $name, $detail) -ForegroundColor $color
}

# ---- 1) tabela gerada: amostragem das 6 classes (regressao do gerador)
$dataLua = Join-Path $repo 'server\data-otservbr-global\lib\core\attack_animations_data.lua'
$checksTabela = @(
    @('espada 3264 -> 304', '[3264] = 304'),
    @('clava 3286 -> 305', '[3286] = 305'),
    @('machado 3276 -> 306', '[3276] = 306'),
    @('bastao 3289 (staff) -> 307', '[3289] = 307'),
    @('sai 10389 -> 308', '[10389] = 308'),
    @('punhos 17828 -> 309', '[17828] = 309')
)
$tabelaOk = Test-Path $dataLua
Check 'tabela/existe' $tabelaOk $dataLua
if ($tabelaOk) {
    foreach ($c in $checksTabela) {
        $hit = Select-String -Path $dataLua -SimpleMatch $c[1] -Quiet
        Check ("tabela/" + $c[0]) $hit $c[1]
    }
}

# ---- 2) rodada em jogo
for ($i = 0; $i -lt 30; $i++) {
    $on = (Sql "SELECT COUNT(*) FROM players_online WHERE player_id=$playerId;") | Select-Object -Last 1
    if ([int]$on -eq 0) { break }
    Start-Sleep -Seconds 3
}
Sql "UPDATE players SET group_id=6 WHERE id=$playerId;" | Out-Null
Sql "UPDATE accounts SET type=6 WHERE id=(SELECT account_id FROM players WHERE id=$playerId);" | Out-Null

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
        Start-Sleep -Seconds 5
        Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
    }
    Remove-Item $probeDst -Recurse -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 3
    Sql "UPDATE players SET group_id=1 WHERE id=$playerId;" | Out-Null
    Sql "UPDATE accounts SET type=1 WHERE id=(SELECT account_id FROM players WHERE id=$playerId);" | Out-Null
}

if (-not (Test-Path $results)) {
    Write-Host "FALHOU: sem probe_results.json em $userDir" -ForegroundColor Red
    exit 1
}

$json = Get-Content $results -Raw | ConvertFrom-Json
foreach ($r in $json) {
    if ($r.kind -eq 'done') { continue }
    Check ("$($r.kind)/$($r.name)") ([bool]$r.ok) "$($r.detail)"
}

$total = ($json | Where-Object { $_.kind -ne 'done' }).Count + 1 + $checksTabela.Count
Write-Host ""
if ($falhas -eq 0) {
    Write-Host "ATTACK ANIMATIONS E2E: $total/$total OK (shots em $userDir\shots)" -ForegroundColor Green
} else {
    Write-Host "ATTACK ANIMATIONS E2E: $falhas falha(s) de $total (shots em $userDir\shots)" -ForegroundColor Red
    exit 1
}
