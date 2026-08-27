# E2E do overlay "Weekly Progress" do Task Board (escolha de dificuldade).
# Limpa o kv do taskboard da conta @test4 no banco (reproduz a PRIMEIRA
# abertura), reinicia o server (kv tem cache em memoria) e confere no client:
# overlay aberto sem linhas de resultado, fundo weekly-choice-bg + dither,
# janela 320x345 com banda de titulo, tooltips do RubinOT e o fechamento ao
# escolher Beginner. Screenshots em <user-dir>\shots.
# Requisitos: stack docker local no ar.
# Uso:  powershell -File tools\e2e\run_weeklychoice_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_weeklychoice_probe'
$probeDst = Join-Path $client 'mods\zz_weeklychoice_probe'
$userDir = Join-Path $env:TEMP ("weeklychoice_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force

# limpa o kv do taskboard dos chars da @test4 (players 38..47). Ordem
# importa: PARAR o server primeiro (o shutdown salva sessoes penduradas e
# reescreveria o kv por cima do DELETE), limpar com ele parado, subir
docker stop otbr-server-1 | Out-Null
docker exec otbr-db-1 mariadb -ucanary -pcanary canary -e "DELETE FROM kv_store WHERE key_name REGEXP 'player\\.(38|39|4[0-7])\\.taskboard';" | Out-Null
docker start otbr-server-1 | Out-Null
Write-Host "kv limpo; aguardando o server subir..."
Start-Sleep -Seconds 25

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
Write-Host "shots: $userDir\shots"
if ($fails.Count -gt 0) { exit 1 }
