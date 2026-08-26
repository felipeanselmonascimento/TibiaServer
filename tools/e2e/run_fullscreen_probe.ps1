# E2E do Ctrl+F / Toggle Fullscreen (relato 2026-08-27).
# Fase A (probe sozinho): alterna g_window.setFullscreen pelo caminho do keybind.
# Fase B (este runner): foca a janela e manda Ctrl+F DE VERDADE via SendInput.
# Uso:  powershell -File tools\e2e\run_fullscreen_probe.ps1

$ErrorActionPreference = 'Stop'

Add-Type -Name Win -Namespace U32 -MemberDefinition @'
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
[DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr dwExtraInfo);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT r);
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[DllImport("user32.dll")] public static extern void mouse_event(uint dwFlags, uint dx, uint dy, uint dwData, UIntPtr dwExtraInfo);
public struct RECT { public int Left, Top, Right, Bottom; }
'@

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_fullscreen_probe'
$probeDst = Join-Path $client 'mods\zz_fullscreen_probe'
$userDir = Join-Path $env:TEMP ("fs_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))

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

    if (-not (WaitPattern '"pronto-pro-ctrlf"' 4)) { throw "fase A nao terminou" }

    $proc.Refresh()
    $hwnd = $proc.MainWindowHandle
    if ($hwnd -eq 0) { throw "sem MainWindowHandle" }
    Write-Host "mandando Ctrl+F real"
    [U32.Win]::SetForegroundWindow($hwnd) | Out-Null
    Start-Sleep -Milliseconds 400
    # clique no meio da janela para garantir foco de teclado
    $r = New-Object U32.Win+RECT
    [U32.Win]::GetWindowRect($hwnd, [ref]$r) | Out-Null
    $cx = [int](($r.Left + $r.Right) / 2); $cy = [int](($r.Top + $r.Bottom) / 2)
    [U32.Win]::SetCursorPos($cx, $cy) | Out-Null
    Start-Sleep -Milliseconds 120
    [U32.Win]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero)   # LEFTDOWN
    Start-Sleep -Milliseconds 60
    [U32.Win]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)   # LEFTUP
    Start-Sleep -Milliseconds 400
    # VK_CONTROL=0x11, F=0x46; KEYEVENTF_KEYUP=2
    [U32.Win]::keybd_event(0x11, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 60
    [U32.Win]::keybd_event(0x46, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 60
    [U32.Win]::keybd_event(0x46, 0, 2, [UIntPtr]::Zero)
    [U32.Win]::keybd_event(0x11, 0, 2, [UIntPtr]::Zero)
    Set-Content (Join-Path $userDir 'go_ctrlf.txt') 'go'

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
