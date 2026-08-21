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
#
# -SkipKeyRotate: NAO injeta a chave nova do asset-tier no .env do VPS nem recria
# o login-server. Use so se for gerir a rotacao a mao (o client publicado fica
# INDECIFRAVEL no asset-tier ate a chave certa chegar no login-server).

param([switch]$SkipKeyRotate)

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
# nunca publicar logs/simbolos nem os arquivos de repo (.gitignore/README.md
# de data/things e data/sounds) que vierem junto
Get-ChildItem $staging -Recurse -Force -Include *.log, *.pdb, .gitignore, README.md | Remove-Item -Force

# CAMADA 1c (2026-08-20): things/sounds TAMBEM sao cifrados. things (sprites .lzma,
# appearances/staticdata .dat) ja saiam cifrados porque sao restaurados ao staging
# ANTES do --encrypt (abaixo); os sons (.ogg) passaram a ser cifrados ao tirar .ogg
# da exclusao do runEncryption + soundfile.cpp lendo com cache(true). O detector de
# "assets instalados" (client_assets.lua) e por EXISTENCIA, entao o tamanho maior do
# arquivo cifrado nao quebra a deteccao; a leitura decifra via readFileContents/cache.
# O $hold abaixo so tira things/sounds pra fora durante o PACK dos .epk (eles nao vao
# nos containers); voltam ao staging antes do --encrypt e sao cifrados soltos.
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

# CAMADAS 1b/3: dois containers cifrados com o indice de arquivos escondido.
#   boot.epk   (chave EMBUTIDA)  — tudo que a tela de login precisa. Monta no boot.
#   assets.epk (chave REMOTA)    — os mods game_* de valor (as joias do RubinOT).
#     Cifrado com uma chave ALEATORIA por publish que NAO vai no pacote; o login
#     server a entrega apos autenticar (camada 3). Sem ela, indecifravel.
# Pack ANTES do --encrypt (os blobs sao selados a partir do PLAINTEXT); depois
# --encrypt so cifra os arquivos soltos (init.lua, otclientrc.lua). O atacante
# deixa de ver a arvore; o archiver decifra e serve pelos dois prefixos de mount.

# Modulos que vao pro asset-tier (chave remota). Os que game_sidebuttons
# referencia por icone no boot (cyclopedia, highscores) ficam no boot-tier.
$assetMods = "game_store,game_wheel,game_forge,game_taskboard,game_tibia_market,game_huntfinder"

# Chave aleatoria do asset-tier (32 bytes -> hex 64 chars).
$akBytes = New-Object byte[] 32
[System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($akBytes)
$assetKey = ($akBytes | ForEach-Object { $_.ToString('x2') }) -join ''

Write-Host "== Empacotando boot.epk (camada 1b, chave embutida) =="
$bootEpk = Join-Path $staging "boot.epk"
$p = Start-Process (Join-Path $staging "otclient.exe") -ArgumentList @("--pack", $staging, $bootEpk, "boot", $assetMods) -WorkingDirectory $staging -Wait -PassThru
if ($p.ExitCode -ne 0 -or -not (Test-Path $bootEpk)) { Write-Error "pack boot falhou"; exit 1 }

Write-Host "== Empacotando assets.epk (camada 3, chave remota) =="
$assetEpk = Join-Path $staging "assets.epk"
$env:TIBIASERVER_ASSET_KEY = $assetKey
# (sem -Environment: e' PowerShell 7.3+; o 5.1 nao tem. O $env: acima ja e'
# herdado pelo filho — e o Remove-Item abaixo limpa depois do pack.)
$p = Start-Process (Join-Path $staging "otclient.exe") -ArgumentList @("--pack", $staging, $assetEpk, "asset", $assetMods) -WorkingDirectory $staging -Wait -PassThru
Remove-Item Env:\TIBIASERVER_ASSET_KEY -ErrorAction SilentlyContinue
if ($p.ExitCode -ne 0 -or -not (Test-Path $assetEpk)) { Write-Error "pack asset falhou"; exit 1 }

# apaga as pastas empacotadas; things/sounds voltam soltos em data/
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

# --encrypt agora so pega os arquivos soltos (init.lua, otclientrc.lua); os .epk
# sao pulados (extensao excluida) por ja serem auto-cifrados.
Write-Host "== Cifrando arquivos soltos (init.lua, otclientrc.lua) =="
$p = Start-Process (Join-Path $staging "otclient.exe") -ArgumentList "--encrypt" -WorkingDirectory $staging -Wait -PassThru
if ($p.ExitCode -ne 0) { Write-Error "encrypt falhou (exit $($p.ExitCode))"; exit 1 }

# A chave do asset-tier precisa chegar ao login server. Grava num arquivo local
# (gitignored) como registro/fallback; a injecao no VPS e' automatica mais abaixo
# (a menos de -SkipKeyRotate), depois que o dist novo ja estiver instalado.
$keyFile = Join-Path $repo "server\docker\asset-key.txt"
Set-Content -Path $keyFile -Value $assetKey -Encoding ascii -NoNewline
Write-Host "== CHAVE DO ASSET-TIER (camada 3) =="
Write-Host "   $assetKey"
Write-Host "   -> gravada em $keyFile"

# sanidade: o init.lua cifrado precisa comecar com o header (nao ser texto)
$firstBytes = [System.IO.File]::ReadAllText((Join-Path $staging "init.lua")).Substring(0, 20)
if ($firstBytes.StartsWith("-- this is the first")) { Write-Error "init.lua NAO foi cifrado"; exit 1 }
Write-Host "init.lua cifrado OK"

# O binario do jogo nao vai como .exe: vira Elysera.bin, executado apenas pelo
# launcher (dois cliques no Explorer nem oferecem executar). Renomeia DEPOIS do
# --encrypt, que pula .exe justamente para nao corromper o proprio binario.
Write-Host "== Renomeando binario do jogo =="
Rename-Item (Join-Path $staging "otclient.exe") "Elysera.bin"

# Feed das patch notes: o mod game_patch_notes busca data/changelog/*.json por
# HTTP do updates server. Entra DEPOIS do --encrypt (o .json nao esta na lista
# de exclusao do cifrador) e fica FORA do manifest (make_manifest exclui a
# pasta; prune_dist a preserva) — assim da para editar o JSON direto no VPS e
# atualizar as notas de todo mundo sem publish.
Write-Host "== Copiando feed das patch notes (em claro) =="
New-Item -ItemType Directory (Join-Path $staging "data\changelog") -Force | Out-Null
Copy-Item (Join-Path $client "data\changelog\*.json") (Join-Path $staging "data\changelog")

Write-Host "== Gerando manifest (dos arquivos cifrados) =="
python (Join-Path $PSScriptRoot "make_manifest.py") --client $staging
if ($LASTEXITCODE -ne 0) { exit 1 }

Write-Host "== Empacotando =="
# modules/ e mods/ vivem dentro dos containers; data/ so tem things/sounds.
tar -C $staging -cf $tar Elysera.bin init.lua otclientrc.lua boot.epk assets.epk data manifest.json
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

# CAMADA 3 — rotacao da chave do asset-tier (automatica). O dist novo (com o
# assets.epk cifrado por ESTA chave) ja esta instalado; agora injetamos a mesma
# chave no login-server para que ele a entregue ao client apos autenticar. Sem
# isso o asset-tier do client novo fica INDECIFRAVEL (store/wheel/forge nao
# abrem). Feito por ULTIMO de proposito: minimiza a janela em que o login-server
# entrega a chave nova enquanto um client ainda baixa o assets.epk antigo.
#
# Idempotente: remove qualquer linha TIBIASERVER_ASSET_KEY= do .env e re-anexa a
# nova. `up -d --no-deps login-server` RECRIA so o login-server com a env nova
# (um `docker restart` NAO recarrega variaveis de ambiente).
if ($SkipKeyRotate) {
    Write-Host "== -SkipKeyRotate: injete a chave a mao =="
    Write-Host "   ssh $vps `"cd /opt/tibiaserver/server/docker && sed -i '/^TIBIASERVER_ASSET_KEY=/d' .env && echo TIBIASERVER_ASSET_KEY=$assetKey >> .env && docker compose up -d --no-deps login-server`""
} else {
    Write-Host "== Rotacionando a chave do asset-tier no login-server (VPS) =="
    $envPath = "/opt/tibiaserver/server/docker/.env"
    $remote = "set -e; cd /opt/tibiaserver/server/docker; touch '$envPath'; " +
              "sed -i '/^TIBIASERVER_ASSET_KEY=/d' '$envPath'; " +
              "printf 'TIBIASERVER_ASSET_KEY=%s\n' '$assetKey' >> '$envPath'; " +
              "docker compose up -d --no-deps login-server; " +
              "echo ASSET_KEY_ROTATED_OK"
    # 2>&1 + EAP Continue: o docker compose escreve progresso no STDERR e o
    # PowerShell 5.1 com ErrorActionPreference=Stop transforma a 1a linha de
    # stderr de comando nativo em excecao — matou a rotacao no meio em
    # 2026-08-20 (container removido e nao recriado). O veredito e' pelo
    # $LASTEXITCODE + marcador, nao pelo stderr.
    $eapBackup = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $out = ssh $vps $remote 2>&1 | ForEach-Object { "$_" }
    $ErrorActionPreference = $eapBackup
    if ($LASTEXITCODE -ne 0 -or ($out -notcontains "ASSET_KEY_ROTATED_OK")) {
        Write-Error ("rotacao da chave do asset-tier FALHOU. O login-server ainda entrega a " +
                     "chave ANTIGA e o client novo nao decifra o asset-tier. Injete a mao:`n" +
                     "  ssh $vps `"cd /opt/tibiaserver/server/docker && sed -i '/^TIBIASERVER_ASSET_KEY=/d' .env && echo TIBIASERVER_ASSET_KEY=$assetKey >> .env && docker compose up -d --no-deps login-server`"")
        exit 1
    }
    Write-Host "   login-server recriado com a chave nova."
}

Remove-Item -Recurse -Force $staging
Write-Host "== Publicado (dist cifrado) =="
