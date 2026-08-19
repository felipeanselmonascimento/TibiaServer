# Teste da Camada 4 (anti-tamper): prova que patchar o .text do binario quebra a
# decifragem. O master do boot-tier = HKDF(segredo espalhado + hash do .text), e
# a decifragem usa esse master. Se um byte do codigo muda, o hash muda, o master
# muda e NADA decifra — nao e' um `if` que se NOPa, e' a chave que E' funcao do
# codigo.
#
# Fluxo:
#   1. sela uma pasta de teste com o binario BOM (--encrypt)
#   2. --verify-tree com o BOM  -> failed=0  (sanidade)
#   3. copia o binario, patcha 1 byte de PADDING do .text (ainda roda)
#   4. --verify-tree com o PATCHADO -> failed=sealed  (PROVA: nao decifra)
#
#   powershell -File tools\e2e\run_camada4_tamper.ps1

$ErrorActionPreference = "Stop"
$repo   = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$exe    = Join-Path $repo "client\otclient.exe"
$tmp    = Join-Path $env:TEMP "camada4-tamper"
$tExe   = Join-Path $tmp "tampered.exe"

if (-not (Test-Path $exe)) { Write-Error "client/otclient.exe nao existe (compile primeiro)"; exit 1 }

# ---------------------------------------------------------------- pasta de teste
if (Test-Path $tmp) { Remove-Item -Recurse -Force $tmp }
New-Item -ItemType Directory $tmp | Out-Null
New-Item -ItemType Directory (Join-Path $tmp "data") | Out-Null
"return { a = 1, b = 'elysera' }" | Set-Content -Path (Join-Path $tmp "data\one.lua") -Encoding ascii
"local x = 42" | Set-Content -Path (Join-Path $tmp "data\two.lua") -Encoding ascii
("z" * 5000) | Set-Content -Path (Join-Path $tmp "data\big.lua") -Encoding ascii

function Run-Exe($path, $arglist, $cwd) {
    $out = Join-Path $env:TEMP "c4out.txt"
    $env:TIBIASERVER_DEV = "1"   # fura a guarda + pula o MessageBox do --encrypt
    $p = Start-Process $path -ArgumentList $arglist -WorkingDirectory $cwd -NoNewWindow -Wait -PassThru -RedirectStandardOutput $out
    return @{ Exit = $p.ExitCode; Out = (Get-Content -Raw $out -ErrorAction SilentlyContinue) }
}

Write-Host "== 1. Selando a pasta com o binario BOM (--encrypt) =="
$r = Run-Exe $exe "--encrypt" $tmp
Write-Host ("   exit=" + $r.Exit)

Write-Host "== 2. --verify-tree com o binario BOM (esperado failed=0) =="
$r = Run-Exe $exe @("--verify-tree", $tmp) $repo
$goodLine = ($r.Out -split "`r?`n" | Where-Object { $_ -match 'verify-tree\] total' })
Write-Host ("   " + $goodLine)
if ($goodLine -notmatch 'failed=0' -or $goodLine -notmatch 'sealed=[1-9]') {
    Write-Error "sanidade falhou: o binario BOM deveria decifrar tudo (failed=0, sealed>0)"; exit 1
}

# ------------------------------------------------ 3. patcha 1 byte de padding do .text
Write-Host "== 3. Copiando e patchando 1 byte do .text (padding) =="
Copy-Item $exe $tExe
$bytes = [System.IO.File]::ReadAllBytes($tExe)
$peOff = [BitConverter]::ToInt32($bytes, 0x3C)
if ($bytes[$peOff] -ne 0x50 -or $bytes[$peOff+1] -ne 0x45) { Write-Error "PE invalido"; exit 1 }
$numSec  = [BitConverter]::ToUInt16($bytes, $peOff + 6)
$sizeOpt = [BitConverter]::ToUInt16($bytes, $peOff + 20)
$secTable = $peOff + 24 + $sizeOpt
$rawPtr = 0; $rawSize = 0
for ($i = 0; $i -lt $numSec; $i++) {
    $sh = $secTable + $i * 40
    $name = -join (0..4 | ForEach-Object { [char]$bytes[$sh + $_] })
    if ($name -eq ".text" -and $bytes[$sh + 5] -eq 0) {
        $rawSize = [BitConverter]::ToUInt32($bytes, $sh + 16)
        $rawPtr  = [BitConverter]::ToUInt32($bytes, $sh + 20)
        break
    }
}
if ($rawPtr -eq 0 -or $rawSize -eq 0) { Write-Error "secao .text nao encontrada"; exit 1 }
# procura um byte 0x00 de PADDING nos ultimos 1024 bytes do .text (nao afeta execucao)
$patchAt = -1
for ($off = $rawPtr + $rawSize - 1; $off -ge $rawPtr + $rawSize - 1024 -and $off -ge $rawPtr; $off--) {
    if ($bytes[$off] -eq 0) { $patchAt = $off; break }
}
if ($patchAt -lt 0) { $patchAt = $rawPtr + $rawSize - 1 }  # fallback: ultimo byte
$old = $bytes[$patchAt]
$bytes[$patchAt] = [byte](($old -bxor 0x01) -band 0xFF)
[System.IO.File]::WriteAllBytes($tExe, $bytes)
Write-Host ("   .text rawPtr=$rawPtr rawSize=$rawSize; patch em offset $patchAt ($old -> " + $bytes[$patchAt] + ")")

Write-Host "== 4. --verify-tree com o binario PATCHADO (esperado failed=sealed) =="
$r = Run-Exe $tExe @("--verify-tree", $tmp) $repo
$badLine = ($r.Out -split "`r?`n" | Where-Object { $_ -match 'verify-tree\] total' })
Write-Host ("   " + $badLine)

# veredito
$sealed = if ($badLine -match 'sealed=(\d+)') { [int]$Matches[1] } else { 0 }
$failed = if ($badLine -match 'failed=(\d+)') { [int]$Matches[1] } else { 0 }
if ($sealed -gt 0 -and $failed -eq $sealed) {
    Write-Host "== CAMADA 4 PASS: binario patchado NAO decifra, failed==sealed =="
    $code = 0
} else {
    Write-Host "== CAMADA 4 FAIL: o binario patchado ainda decifrou algo, anti-tamper furou =="
    $code = 1
}
Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
exit $code
