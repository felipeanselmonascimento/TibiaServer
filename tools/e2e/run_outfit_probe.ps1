# E2E: os looktypes custom instalados pelo tools/outfits/add_outfit.py.
#
# Abre o client (sem logar -- a checagem e do lado do client), confere thingtype
# e padroes de cada looktype e tira um screenshot do mural de UICreature.
#   otclient.log  -> linhas OUTFIT-PROBE]
#   %TEMP%\outfit_probe_<data>\outfit_mural.png
#
# Uso:  powershell -File tools\e2e\run_outfit_probe.ps1

$ErrorActionPreference = 'Stop'

$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client = Join-Path $repo 'client'
$probeSrc = Join-Path $PSScriptRoot 'zz_outfit_probe'
$probeDst = Join-Path $client 'mods\zz_outfit_probe'
$userDir = Join-Path $env:TEMP ("outfit_probe_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))
$log = Join-Path $client 'otclient.log'

New-Item -ItemType Directory -Force $userDir | Out-Null
Copy-Item $probeSrc $probeDst -Recurse -Force

$proc = $null
$shot = Join-Path $userDir 'outfit_mural.png'
try {
    $env:TIBIASERVER_DEV = '1'
    $proc = Start-Process -FilePath (Join-Path $client 'otclient.exe') `
        -ArgumentList "--user-dir=$userDir" -WorkingDirectory $client -PassThru
    Write-Host "client PID $($proc.Id), user-dir $userDir"

    for ($i = 0; $i -lt 60; $i++) {
        Start-Sleep -Seconds 1
        if ($proc.HasExited) { break }
        if ((Test-Path $log) -and (Select-String -Path $log -Pattern 'OUTFIT-PROBE\] DONE' -Quiet -ErrorAction SilentlyContinue)) {
            Start-Sleep -Milliseconds 1500; break
        }
    }

    # screenshot (PrintWindow PW_RENDERFULLCONTENT)
    try {
        Add-Type -Namespace E2E -Name Win -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool PrintWindow(System.IntPtr h, System.IntPtr dc, uint f);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool GetWindowRect(System.IntPtr h, out System.Drawing.Rectangle r);
'@ -ReferencedAssemblies System.Drawing
        $h = $proc.MainWindowHandle
        if ($h -ne [System.IntPtr]::Zero) {
            $r = New-Object System.Drawing.Rectangle
            [void][E2E.Win]::GetWindowRect($h, [ref]$r)
            $w = $r.Width - $r.X; $ht = $r.Height - $r.Y
            if ($w -gt 0 -and $ht -gt 0) {
                $bmp = New-Object System.Drawing.Bitmap $w, $ht
                $g = [System.Drawing.Graphics]::FromImage($bmp)
                [void][E2E.Win]::PrintWindow($h, $g.GetHdc(), 2)
                $g.ReleaseHdc(); $g.Dispose()
                $bmp.Save($shot, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
            }
        }
    } catch { Write-Host "   (screenshot falhou: $($_.Exception.Message))" }
} finally {
    if ($proc -and -not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
    Remove-Item $probeDst -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "== Veredito =="
if (Test-Path $log) {
    Select-String -Path $log -Pattern 'OUTFIT-PROBE' | ForEach-Object { Write-Host ("   " + $_.Line) }
} else { Write-Host "   NAO achei $log" }
if (Test-Path $shot) { Write-Host "== screenshot: $shot ==" }
