# Empacota o ElyseraLauncher.zip a partir do build release do launcher.
$ErrorActionPreference = 'Stop'
$repo = 'c:\Users\felip\Desktop\Tibia'
$exe = Join-Path $repo 'launcher\src-tauri\target\release\tibiaserver-launcher.exe'
$stage = Join-Path $env:TEMP 'elysera-launcher-zip'
$zip = Join-Path $env:TEMP 'ElyseraLauncher.zip'

if (-not (Test-Path $exe)) { throw "build release nao encontrado: $exe" }
if (Test-Path $stage) { Remove-Item -Recurse -Force $stage }
New-Item -ItemType Directory $stage | Out-Null

Copy-Item $exe (Join-Path $stage 'Elysera Launcher.exe')
Set-Content -Path (Join-Path $stage 'launcher.json') -Encoding ascii -NoNewline -Value '{"login_url":"https://login.elysera.online/login","update_url":"https://updates.elysera.online"}'
$leiaMe = @(
    'Elysera - coloque esta pasta onde quiser e abra o Elysera Launcher.exe'
    "Se o Windows avisar 'PC protegido', clique em 'Mais informacoes' e depois 'Executar assim mesmo'."
    'Na primeira vez ele baixa o jogo (~700 MB). Crie sua conta em https://elysera.online'
) -join "`r`n"
Set-Content -Path (Join-Path $stage 'LEIA-ME.txt') -Encoding ascii -Value $leiaMe

if (Test-Path $zip) { Remove-Item -Force $zip }
Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip
Get-Item $zip | Select-Object FullName, Length
