# Publica o client no VPS — agora com CRIPTOGRAFIA (estilo RubinOT):
# monta uma pasta de staging, roda `otclient.exe --encrypt` nela (cifra Lua,
# OTUI, imagens e assets; .ogg/.xml/.exe/.dll ficam de fora por design do
# otclient), gera o manifest a partir dos arquivos JA cifrados e sobe tudo.
#
# Este e O UNICO caminho de publicacao do client — o antigo botao
# "Deploy client" do GitHub Actions foi aposentado porque sincronizava os
# .lua em texto puro por cima dos cifrados.
#
#   powershell -File tools\publish_client.ps1

$ErrorActionPreference = "Stop"
$repo = Split-Path $PSScriptRoot -Parent
$client = Join-Path $repo "client"
$staging = Join-Path $env:TEMP "elysera-client-staging"
$vps = "root@179.198.108.111"
$tar = Join-Path $env:TEMP "client-dist.tar"

Write-Host "== Montando staging =="
if (Test-Path $staging) { Remove-Item -Recurse -Force $staging }
New-Item -ItemType Directory $staging | Out-Null
Copy-Item (Join-Path $client "otclient.exe") $staging
Copy-Item (Join-Path $client "init.lua") $staging
Copy-Item (Join-Path $client "otclientrc.lua") $staging
foreach ($d in "data", "modules", "mods") {
    Copy-Item -Recurse (Join-Path $client $d) (Join-Path $staging $d)
}
# nunca publicar logs/simbolos que vierem junto
Get-ChildItem $staging -Recurse -Include *.log, *.pdb | Remove-Item -Force

# Os assets do jogo (data/things, data/sounds) NAO podem ser cifrados: eles sao
# lidos por caminhos de streaming que nao passam pelo decrypt, e o client acusa
# "Assets for client 15.25 are not installed". O que interessa proteger e o
# codigo (Lua/OTUI) e a UI — esses sim vao cifrados.
Write-Host "== Cifrando (otclient --encrypt) =="
$hold = Join-Path $env:TEMP "elysera-assets-hold"
if (Test-Path $hold) { Remove-Item -Recurse -Force $hold }
New-Item -ItemType Directory $hold | Out-Null
foreach ($a in "things", "sounds") {
    $src = Join-Path $staging "data\$a"
    if (Test-Path $src) { Move-Item $src (Join-Path $hold $a) }
}

# CAMADA 2 da protecao: compila todo .lua do staging para BYTECODE LuaJIT ANTES
# de cifrar. Distribui bytecode stripped (sem nomes de local/upvalue nem linha),
# nunca fonte — unluac/luadec nem miram LuaJIT e os decompiladores dele sao
# imaturos. O runtime carrega bytecode transparente (luaL_loadbuffer le o header
# \x1bLJ). --strict: se QUALQUER arquivo falhar, aborta o publish (nada de fonte
# vazando junto do bytecode em producao).
Write-Host "== Compilando Lua -> bytecode (camada 2) =="
python (Join-Path $PSScriptRoot "compile_bytecode.py") --staging $staging --strict
if ($LASTEXITCODE -ne 0) { Write-Error "compile_bytecode falhou"; exit 1 }

$p = Start-Process (Join-Path $staging "otclient.exe") -ArgumentList "--encrypt" -WorkingDirectory $staging -Wait -PassThru
if ($p.ExitCode -ne 0) { Write-Error "encrypt falhou (exit $($p.ExitCode))"; exit 1 }

# CAMADA 1b: empacota data/ modules/ mods/ (cifrados, SEM things/sounds que estao
# em hold) num container unico assets.epk com o indice de arquivos cifrado. O
# atacante deixa de ver a arvore (nomes/tamanhos); o archiver .epk do client
# decifra e serve cada arquivo pelos dois prefixos que os mounts davam. Depois
# apaga as pastas empacotadas -- so o container e os arquivos soltos (init.lua,
# otclientrc.lua) sobem. things/sounds voltam soltos em data/ (nao cifrados).
Write-Host "== Empacotando assets no container .epk (camada 1b) =="
$epk = Join-Path $staging "assets.epk"
$p = Start-Process (Join-Path $staging "otclient.exe") -ArgumentList @("--pack", $staging, $epk) -WorkingDirectory $staging -Wait -PassThru
if ($p.ExitCode -ne 0) { Write-Error "pack falhou (exit $($p.ExitCode))"; exit 1 }
if (-not (Test-Path $epk)) { Write-Error "assets.epk nao foi gerado"; exit 1 }

foreach ($d in "data", "modules", "mods") {
    $dir = Join-Path $staging $d
    if (Test-Path $dir) { Remove-Item -Recurse -Force $dir }
}
New-Item -ItemType Directory (Join-Path $staging "data") | Out-Null
foreach ($a in "things", "sounds") {
    $src = Join-Path $hold $a
    if (Test-Path $src) { Move-Item $src (Join-Path $staging "data\$a") }
}
Remove-Item -Recurse -Force $hold

# sanidade: o init.lua cifrado precisa comecar com o header (nao ser texto)
$firstBytes = [System.IO.File]::ReadAllText((Join-Path $staging "init.lua")).Substring(0, 20)
if ($firstBytes.StartsWith("-- this is the first")) { Write-Error "init.lua NAO foi cifrado"; exit 1 }
Write-Host "init.lua cifrado OK"

# O binario do jogo nao vai como .exe: vira Elysera.bin, executado apenas pelo
# launcher (dois cliques no Explorer nem oferecem executar). Renomeia DEPOIS do
# --encrypt, que pula .exe justamente para nao corromper o proprio binario.
Write-Host "== Renomeando binario do jogo =="
Rename-Item (Join-Path $staging "otclient.exe") "Elysera.bin"

Write-Host "== Gerando manifest (dos arquivos cifrados) =="
python (Join-Path $PSScriptRoot "make_manifest.py") --client $staging
if ($LASTEXITCODE -ne 0) { exit 1 }

Write-Host "== Empacotando =="
# modules/ e mods/ agora vivem dentro do assets.epk; data/ so tem things/sounds.
tar -C $staging -cf $tar Elysera.bin init.lua otclientrc.lua assets.epk data manifest.json
if ($LASTEXITCODE -ne 0) { exit 1 }
"{0:N0} MB" -f ((Get-Item $tar).Length / 1MB)

Write-Host "== Enviando para o VPS (pode demorar) =="
scp $tar "${vps}:/root/client-dist.tar"
if ($LASTEXITCODE -ne 0) { exit 1 }

# Extrai POR CIMA da pasta servida (nao trocar a pasta com mv: o bind mount
# do nginx segura o inode antigo e continuaria servindo a versao velha) e
# entao REMOVE tudo que nao esta no manifest — sobra de publicacao anterior
# (ex.: um binario antigo sem as protecoes) continuaria publica e utilizavel.
Write-Host "== Instalando no client-dist =="
scp (Join-Path $PSScriptRoot "prune_dist.py") "${vps}:/root/prune_dist.py"
if ($LASTEXITCODE -ne 0) { exit 1 }
ssh $vps "tar -C /opt/tibiaserver/client-dist -xf /root/client-dist.tar && rm /root/client-dist.tar && python3 /root/prune_dist.py /opt/tibiaserver/client-dist && du -sh /opt/tibiaserver/client-dist"
if ($LASTEXITCODE -ne 0) { Write-Error "instalacao no VPS falhou"; exit 1 }
Remove-Item $tar
Remove-Item -Recurse -Force $staging
Write-Host "== Publicado (dist cifrado) =="
