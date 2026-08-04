# Publica o client COMPLETO (incluindo otclient.exe e assets nao versionados
# como data/things e data/sounds) na pasta client-dist do VPS.
#
# Uso normal (mudou so Lua/OTUI/imagem versionada): botao "Deploy client" no
# GitHub Actions. Este script e para quando o exe ou os assets mudam.
#
#   powershell -File tools\publish_client.ps1

$ErrorActionPreference = "Stop"
$repo = Split-Path $PSScriptRoot -Parent
$vps = "root@179.198.108.111"
$tar = Join-Path $env:TEMP "client-dist.tar"

Write-Host "== Gerando manifest =="
python (Join-Path $PSScriptRoot "make_manifest.py")
if ($LASTEXITCODE -ne 0) { exit 1 }

Write-Host "== Empacotando =="
tar -C (Join-Path $repo "client") -cf $tar otclient.exe init.lua otclientrc.lua data modules mods manifest.json
if ($LASTEXITCODE -ne 0) { exit 1 }
"{0:N0} MB" -f ((Get-Item $tar).Length / 1MB)

Write-Host "== Enviando para o VPS (pode demorar) =="
scp $tar "${vps}:/root/client-dist.tar"
if ($LASTEXITCODE -ne 0) { exit 1 }

Write-Host "== Instalando no client-dist =="
ssh $vps "tar -C /opt/tibiaserver/client-dist -xf /root/client-dist.tar && rm /root/client-dist.tar && du -sh /opt/tibiaserver/client-dist"
Remove-Item $tar
Write-Host "== Publicado =="
