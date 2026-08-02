# Monta os sprite sheets 384x384 (BMP 32bpp) a partir de um manifest JSON.
# Chamado por add_outfit.py — cada entrada do manifest diz qual PNG vai em qual
# célula de qual sheet. Usa System.Drawing porque o Python do sistema não tem Pillow.
param(
    [Parameter(Mandatory = $true)][string]$Manifest,
    [Parameter(Mandatory = $true)][string]$OutDir
)

Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = 'Stop'

$data = Get-Content $Manifest -Raw | ConvertFrom-Json
$sheetSize = [int]$data.sheetSize
$cell = [int]$data.cell
$columns = $sheetSize / $cell

if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Force $OutDir | Out-Null }

# agrupa as entradas por sheet
$bySheet = @{}
foreach ($e in $data.sprites) {
    $idx = [int]$e.sheet
    if (-not $bySheet.ContainsKey($idx)) { $bySheet[$idx] = @() }
    $bySheet[$idx] += $e
}

foreach ($sheetIndex in ($bySheet.Keys | Sort-Object)) {
    $bmp = New-Object System.Drawing.Bitmap($sheetSize, $sheetSize, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    # fundo magenta transparente: é o preenchimento que o client trata como vazio
    $g.Clear([System.Drawing.Color]::FromArgb(0, 255, 0, 255))
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy

    foreach ($e in $bySheet[$sheetIndex]) {
        $slot = [int]$e.slot
        $col = $slot % $columns
        $row = [math]::Floor($slot / $columns)
        $src = [System.Drawing.Image]::FromFile($e.png)
        $rect = New-Object System.Drawing.Rectangle(($col * $cell), ($row * $cell), $cell, $cell)
        $g.DrawImage($src, $rect)
        $src.Dispose()
    }

    $g.Dispose()
    $out = Join-Path $OutDir ("sheet_{0}.bmp" -f $sheetIndex)
    $bmp.Save($out, [System.Drawing.Imaging.ImageFormat]::Bmp)
    $bmp.Dispose()
    Write-Output "sheet $sheetIndex -> $out ($($bySheet[$sheetIndex].Count) sprites)"
}
