# E2E do arco de vida/mana vs. mudancas de janela (relato 2026-08-26: "quando
# minimizo a tela o arco sai de posicao"). O probe loga com @test2 e mede a
# geometria dos arcos a cada passo; este runner mexe na janela de verdade:
#   passo 1: janela estreita/alta (como no print do relato)
#   passo 2: maximizada
#   passo 3: minimizar e restaurar (a partir de maximizada)
#   passo 4: restaurar para 1600x1000
# Uso:  powershell -File tools\e2e\run_arc_probe.ps1

$ErrorActionPreference = 'Stop'

Add-Type -Name Win -Namespace U32 -MemberDefinition @'
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
[DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hWnd, IntPtr a, int x, int y, int cx, int cy, uint flags);
'@

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_arc_probe'
$probeDst = Join-Path $client 'mods\zz_arc_probe'
$userDir = Join-Path $env:TEMP ("arc_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force

$proc = $null
$results = Join-Path $userDir 'probe_results.json'

function WaitPattern($pattern, $minutes) {
    $deadline = (Get-Date).AddMinutes($minutes)
    while ((Get-Date) -lt $deadline) {
        if ((Test-Path $results) -and (Select-String -Path $results -Pattern $pattern -Quiet)) { return $true }
        if ($script:proc.HasExited) { return $false }
        Start-Sleep -Seconds 2
    }
    return $false
}

try {
    $env:TIBIASERVER_DEV = '1'
    $proc = Start-Process -FilePath (Join-Path $client 'otclient.exe') `
        -ArgumentList "--user-dir=$userDir" -WorkingDirectory $client -PassThru
    Write-Host "client PID $($proc.Id), user-dir $userDir"

    if (-not (WaitPattern '"ready"' 3)) { throw "probe nao chegou no ready" }
    $proc.Refresh()
    $hwnd = $proc.MainWindowHandle
    if ($hwnd -eq 0) { throw "sem MainWindowHandle" }

    # passo 1: janela estreita e alta
    Write-Host "passo 1: 900x1300"
    [U32.Win]::SetWindowPos($hwnd, [IntPtr]::Zero, 50, 20, 900, 1300, 0x0004) | Out-Null  # SWP_NOZORDER
    Start-Sleep -Seconds 2
    Set-Content (Join-Path $userDir 'go_1.txt') 'go'
    if (-not (WaitPattern '"step1"' 2)) { throw "passo 1 sem resposta" }

    # passo 2: maximizada
    Write-Host "passo 2: maximizar"
    [U32.Win]::ShowWindow($hwnd, 3) | Out-Null   # SW_MAXIMIZE
    Start-Sleep -Seconds 2
    Set-Content (Join-Path $userDir 'go_2.txt') 'go'
    if (-not (WaitPattern '"step2"' 2)) { throw "passo 2 sem resposta" }

    # passo 3: minimizar e restaurar (a partir de maximizada)
    Write-Host "passo 3: minimizar + restaurar"
    [U32.Win]::ShowWindow($hwnd, 6) | Out-Null   # SW_MINIMIZE
    Start-Sleep -Seconds 4
    [U32.Win]::ShowWindow($hwnd, 9) | Out-Null   # SW_RESTORE
    Start-Sleep -Seconds 2
    Set-Content (Join-Path $userDir 'go_3.txt') 'go'
    if (-not (WaitPattern '"step3"' 2)) { throw "passo 3 sem resposta" }

    # passo 4: volta ao tamanho normal
    Write-Host "passo 4: restaurar 1600x1000"
    [U32.Win]::ShowWindow($hwnd, 9) | Out-Null   # SW_RESTORE (sai do maximizado)
    Start-Sleep -Seconds 1
    [U32.Win]::SetWindowPos($hwnd, [IntPtr]::Zero, 100, 50, 1600, 1000, 0x0004) | Out-Null
    Start-Sleep -Seconds 2
    Set-Content (Join-Path $userDir 'go_4.txt') 'go'
    WaitPattern '"done"' 2 | Out-Null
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
