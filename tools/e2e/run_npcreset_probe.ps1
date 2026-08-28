# Regressao do "conversa zerada depois do yes" (promocao do King Tibianus etc.):
# resetNpc de StdModule NAO pode fechar a janela de dialogo — reset de topico nao
# e' fim de conversa. Reproduz com a Anna (o "no" da passage e' StdModule.say com
# reset=true, o mesmo desfecho do promotePlayer sem dinheiro): a janela tem que
# CONTINUAR aberta e a resposta atrasada entrar nela.
#
# Pre-requisito: "Sorcerer Noob 2" da @test2 ao lado da Anna em Newhaven
# (32551,32498,7). Como o yes teleporta, reposicionar antes com:
#   docker exec otbr-db-1 mariadb -ucanary -pcanary canary -e \
#     "UPDATE players SET posx=32551, posy=32498, posz=7 WHERE name='Sorcerer Noob 2'"
#
# Uso:  powershell -File tools\e2e\run_npcreset_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_npcreset_probe'
$probeDst = Join-Path $client 'mods\zz_npcreset_probe'
$userDir = Join-Path $env:TEMP ("npcreset_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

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

if (-not (Test-Path $results)) {
    Write-Error "probe nao produziu resultados em $results"
}

$data = Get-Content $results -Raw | ConvertFrom-Json
foreach ($r in $data) {
    Write-Host ("  [{0}] {1} ok={2} {3}" -f $r.kind, $r.name, $r.ok, $r.detail)
}
$failed = @($data | Where-Object { -not $_.ok -and $_.kind -ne 'poll' })
if ($failed.Count -gt 0) {
    Write-Error ("{0} check(s) falharam" -f $failed.Count)
}
Write-Host "screenshots em $userDir\shots"
