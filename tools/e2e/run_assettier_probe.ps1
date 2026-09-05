# E2E da Camada 3 (chave do asset-tier vem do login server) — IN-GAME REAL.
#
# Prova a cadeia inteira em jogo, com os containers .epk de verdade:
#   login @test1 no login-server local -> resposta traz `assetkey` (do .env) ->
#   client_login chama mountAssetTier(assetkey) -> assets.epk decifra e monta ->
#   os mods game_* de valor carregam -> entra no mundo -> abre a store.
#
# Monta um STAGING (copia do client) com boot.epk + assets.epk empacotados aqui
# (mesma receita do publish_client.ps1, sem bytecode/upload), poe a MESMA chave
# no server/docker/.env local, recria o login-server, e roda o client com um mod
# de autologin/probe que escreve o veredito no log. NAO seta TIBIASERVER_ASSET_KEY
# no processo do client de proposito: assim o mount SO pode vir do login real.
#
#   powershell -File tools\e2e\run_assettier_probe.ps1
#
# Idempotente e limpa atras de si (restaura o .env e recria o login-server).

$ErrorActionPreference = "Stop"
$repo    = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$client  = Join-Path $repo "client"
$staging = Join-Path $env:TEMP "elysera-assettier-e2e"
$dockerDir = Join-Path $repo "server\docker"
$envFile = Join-Path $dockerDir ".env"
# Chave de teste fixa (32 bytes -> hex 64). Reprodutivel; nao e' segredo de prod.
$testKey = "a1b2c3d4e5f60718293a4b5c6d7e8f90112233445566778899aabbccddeeff00"
$assetMods = "game_store,game_wheel,game_forge,game_taskboard,game_tibia_market,game_huntfinder"

function Recreate-LoginServer {
    # docker compose escreve progresso no stderr; no PS 5.1 isso vira ErrorRecord
    # e tripa o ErrorActionPreference=Stop. Isola com Continue + merge/descarte.
    Push-Location $dockerDir
    $old = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try { docker compose up -d --no-deps login-server 2>&1 | Out-Null }
    finally { $ErrorActionPreference = $old; Pop-Location }
}

# ------------------------------------------------------------------ salva .env
$envBackup = $null
if (Test-Path $envFile) { $envBackup = Get-Content -Raw -Path $envFile }

try {
    Write-Host "== Montando staging (copia do client) =="
    if (Test-Path $staging) { Remove-Item -Recurse -Force $staging }
    New-Item -ItemType Directory $staging | Out-Null
    Copy-Item (Join-Path $client "otclient.exe") $staging
    Copy-Item (Join-Path $client "init.lua") $staging
    Copy-Item (Join-Path $client "otclientrc.lua") $staging
    foreach ($d in "data", "modules", "mods") {
        Copy-Item -Recurse (Join-Path $client $d) (Join-Path $staging $d)
    }
    Get-ChildItem $staging -Recurse -Include *.log, *.pdb | Remove-Item -Force

    # -------------------------------------------------------------- probe mod
    Write-Host "== Injetando mod de autologin/probe =="
    $probeDir = Join-Path $staging "mods\zz_assettier_probe"
    New-Item -ItemType Directory $probeDir | Out-Null
    @'
Module
  name: zz_assettier_probe
  description: E2E Camada 3 - autologin + verifica asset-tier em jogo
  author: elysera
  sandboxed: false
  autoload: true
  autoload-priority: 1000
  scripts: [ probe ]
  @onLoad: init()
  @onUnload: terminate()
'@ | Set-Content -Path (Join-Path $probeDir "zz_assettier_probe.otmod") -Encoding ascii

    @'
-- E2E Camada 3: login REAL @test1, entra no mundo, confere o asset-tier.
-- Escreve tudo no otclient.log via g_logger.error ([ASSETTIER-PROBE]).
local function say(m) g_logger.error('[ASSETTIER-PROBE] ' .. tostring(m)) end
local checked = false

local mods = { 'game_store', 'game_wheel', 'game_forge',
               'game_taskboard', 'game_tibia_market', 'game_huntfinder' }

-- O asset-tier monta na RESPOSTA do login (client_login -> mountAssetTier),
-- ANTES de escolher personagem. Confere cedo pra provar a Camada 3 mesmo que a
-- entrada no mundo tropece.
local function checkMount(tag)
  local hasKey = g_resources.hasAssetTierKey and g_resources.hasAssetTierKey() or false
  say(tag .. ' hasAssetTierKey=' .. tostring(hasKey))
  local allLoaded = true
  for _, name in ipairs(mods) do
    local mod = g_modules.getModule(name)
    local loaded = (mod ~= nil) and mod:isLoaded() or false
    if not loaded then allLoaded = false end
    say(tag .. ' mod ' .. name .. ' loaded=' .. tostring(loaded))
  end
  return hasKey, allLoaded
end

local function checkInGame()
  if checked then return end
  checked = true
  local hasKey, allLoaded = checkMount('ingame')
  local store = modules.game_store
  local ok, err = pcall(function()
    if store and store.showStoreWindow then store.showStoreWindow() end
  end)
  say('showStoreWindow ok=' .. tostring(ok) .. (err and (' err=' .. tostring(err)) or ''))
  say('VERDICT ' .. ((hasKey and allLoaded and ok) and 'PASS' or 'FAIL'))
  say('DONE')
end

local function enterWorld()
  local L = modules.client_login
  local chars = rootWidget and rootWidget:recursiveGetChildById('characters')
  if chars and chars:getChildCount() > 0 then
    local first = chars:getChildByIndex(1)
    pcall(function() chars:focusChild(first, ActiveFocusReason) end)
    L.CharacterList.exitLagLoaded = true
    local ok, err = pcall(function() L.CharacterList.doLogin() end)
    say('enterWorld chars=' .. chars:getChildCount() .. ' doLogin ok=' .. tostring(ok) ..
        (err and (' err=' .. tostring(err)) or ''))
    return true
  end
  return false
end

local function tryLogin()
  local L = modules.client_login
  if not L or not L.EnterGame then say('client_login ausente'); return end
  say('login @test1 ...')
  pcall(function()
    if L.CharacterList then L.CharacterList.exitLagLoaded = true end
    L.EnterGame.doLogin('@test1', 'test')
  end)
end

local function loop(tries)
  tries = tries or 0
  if g_game.isOnline() then
    say('online! aguardando onGameStart assentar')
    scheduleEvent(checkInGame, 4000)
    return
  end
  -- ainda na tela de login: se a lista de personagens apareceu, entra no mundo
  pcall(enterWorld)
  if tries == 3 then checkMount('postlogin') end  -- prova o mount ~3s apos login
  if tries < 70 then
    scheduleEvent(function() loop(tries + 1) end, 1000)
  else
    say('nunca ficou online (entrada no mundo falhou)')
    checkInGame()  -- ainda registra hasAssetTierKey/mods + verdict
  end
end

function init()
  say('probe carregado')
  scheduleEvent(tryLogin, 8000)
  scheduleEvent(function() loop(0) end, 12000)
end

function terminate() end
'@ | Set-Content -Path (Join-Path $probeDir "probe.lua") -Encoding ascii

    # -------------------------------------------------- pack boot.epk / assets.epk
    Write-Host "== Empacotando containers (things/sounds ficam soltos) =="
    $hold = Join-Path $env:TEMP "elysera-e2e-hold"
    if (Test-Path $hold) { Remove-Item -Recurse -Force $hold }
    New-Item -ItemType Directory $hold | Out-Null
    foreach ($a in "things", "sounds") {
        $src = Join-Path $staging "data\$a"
        if (Test-Path $src) { Move-Item $src (Join-Path $hold $a) }
    }

    $bootEpk  = Join-Path $staging "boot.epk"
    $assetEpk = Join-Path $staging "assets.epk"
    $exe = Join-Path $staging "otclient.exe"
    Remove-Item Env:\TIBIASERVER_ASSET_KEY -ErrorAction SilentlyContinue
    $p = Start-Process $exe -ArgumentList @("--pack", $staging, $bootEpk, "boot", $assetMods) -WorkingDirectory $staging -Wait -PassThru
    if ($p.ExitCode -ne 0 -or -not (Test-Path $bootEpk)) { throw "pack boot falhou" }
    $env:TIBIASERVER_ASSET_KEY = $testKey  # o pack asset le a chave do ambiente
    $p = Start-Process $exe -ArgumentList @("--pack", $staging, $assetEpk, "asset", $assetMods) -WorkingDirectory $staging -Wait -PassThru
    Remove-Item Env:\TIBIASERVER_ASSET_KEY -ErrorAction SilentlyContinue
    if ($p.ExitCode -ne 0 -or -not (Test-Path $assetEpk)) { throw "pack asset falhou" }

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

    # ------------------------------------------------ chave no .env + login-server
    Write-Host "== Injetando chave de teste no .env local e recriando login-server =="
    $lines = @()
    if ($envBackup) { $lines = $envBackup -split "`r?`n" | Where-Object { $_ -notmatch '^TIBIASERVER_ASSET_KEY=' } }
    $lines += "TIBIASERVER_ASSET_KEY=$testKey"
    ($lines -join "`n") | Set-Content -Path $envFile -Encoding ascii
    Recreate-LoginServer
    Start-Sleep -Seconds 3

    # -------------------------------------------------------------- roda o client
    Write-Host "== Rodando o client (login real, sem env de chave) =="
    # o pacote empacotado loga em %LOCALAPPDATA%\Elysera\client.log (nao no
    # otclient.log do staging) — ver CLAUDE.md, "ARMADILHA do pacote publicado"
    $clientLog = Join-Path $env:LOCALAPPDATA "Elysera\client.log"
    if (Test-Path $clientLog) { Remove-Item -Force $clientLog }
    # TIBIASERVER_DEV=1 fura a guarda do launcher. NAO setar TIBIASERVER_ASSET_KEY:
    # o mount so pode vir do login real (client_login).
    Remove-Item Env:\TIBIASERVER_ASSET_KEY -ErrorAction SilentlyContinue
    $env:TIBIASERVER_DEV = "1"
    $cp = Start-Process $exe -WorkingDirectory $staging -PassThru
    Write-Host "   client PID $($cp.Id); aguardando ate ~90s pelo veredito"

    $verdict = $null
    for ($i = 0; $i -lt 90; $i++) {
        Start-Sleep -Seconds 1
        if (Test-Path $clientLog) {
            $hit = Select-String -Path $clientLog -Pattern 'ASSETTIER-PROBE\] DONE' -Quiet -ErrorAction SilentlyContinue
            if ($hit) { Start-Sleep -Milliseconds 500; break }
        }
    }

    # screenshot best-effort (PrintWindow PW_RENDERFULLCONTENT)
    $shot = Join-Path $staging "assettier_shot.png"
    try {
        Add-Type -Namespace E2E -Name Win -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool PrintWindow(System.IntPtr h, System.IntPtr dc, uint f);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool GetWindowRect(System.IntPtr h, out System.Drawing.Rectangle r);
'@ -ReferencedAssemblies System.Drawing
        $h = $cp.MainWindowHandle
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

    Start-Sleep -Seconds 1
    if (-not $cp.HasExited) { Stop-Process -Id $cp.Id -Force -ErrorAction SilentlyContinue }

    Write-Host "== Veredito (do otclient.log) =="
    if (Test-Path $clientLog) {
        Select-String -Path $clientLog -Pattern 'ASSETTIER-PROBE' |
            ForEach-Object { $_.Line } | ForEach-Object { Write-Host "   $_" }
    } else {
        Write-Host "   NAO achei $clientLog"
    }
    if (Test-Path $shot) { Write-Host "== screenshot: $shot ==" }
}
finally {
    # ---------------------------------------------------------- restaura o .env
    Write-Host "== Restaurando .env e recriando login-server =="
    if ($null -ne $envBackup) {
        Set-Content -Path $envFile -Value $envBackup -Encoding ascii -NoNewline
    } elseif (Test-Path $envFile) {
        Remove-Item -Force $envFile
    }
    try { Recreate-LoginServer } catch { Write-Host "   (falha ao recriar login-server: $($_.Exception.Message))" }
    Write-Host "== Fim =="
}
