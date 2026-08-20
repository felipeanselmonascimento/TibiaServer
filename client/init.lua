-- this is the first file executed when the application starts
-- we have to load the first modules form here

-- updater
Services = {
    -- usados pela tela de login (client_login do RubinOT): botoes
    -- "Forgot password" e "Create account" abrem o site no navegador
    -- reset de senha via Google (gauth /recover) — o Account Lost do site
    -- encaminha para o mesmo lugar
    recoveryPassword = "https://login.elysera.online/webservices/gauth/recover",
    createAccount = "https://elysera.online/index.php/account/create",
    --updater = "http://localhost/api/updater.php", --./updater
    --status = "http://localhost/login.php", --./client_entergame | ./client_topmenu
    --websites = "http://localhost/?subtopic=accountmanagement", --./client_entergame "Forgot password and/or email"
    --createAccount = "http://localhost/clientcreateaccount.php", --./client_entergame -- createAccount.lua
    --getCoinsUrl = "http://localhost/?subtopic=shop&step=terms", --./game_market
    clientAssets = {
        enabled = true,
        repository = "dudantas/tibia-client",
        installSounds = true,
        strictManifestSha256 = true,
        allowRawFallbackHashMismatch = false,
        allowMissingPackedRawFallback = true,
        preferArchive = true,
        fallbackToArchiveOnManifestFailure = false,
        installArchiveExtras = true,
        archiveExtraPrefixes = { "bin" },
        installPackagedFiles = true
    }, -- ./client_assets
}

--- Enables or disables the entire server configuration block.
-- Set to `false` to disable all configuration below.
local ENABLE_SERVERS = true

---
-- @module Servers_init
-- Configuration table for all servers used by the system.
--
-- This entire block is conditionally enabled based on ENABLE_SERVERS.
-- When ENABLE_SERVERS == false, everything is ignored/disabled.
--

---
-- Server configuration system for multi-server or multi-world clients.
--
-- This structure allows a single client build to connect to multiple servers
-- without requiring duplicate client folders.
--
-- A server that hosts several worlds, or that provides a separate test environment,
-- can simply define additional entries inside this configuration table.
--
-- Instead of maintaining multiple client installations (one per world/server),
-- the client can switch between servers by selecting the desired configuration entry.
-- This simplifies testing, avoids redundant directories, and centralizes connection settings.
--
-- The ENABLE_SERVERS flag allows the entire configuration block to be enabled or disabled
-- without deleting or commenting out individual entries.
--

-- Base do servidor de arquivos (o mesmo nginx que serve o manifest do launcher).
-- Dali vem o pacote de minimapa do mundo, que o Map View baixa pelo botao
-- "Download Map" -- ver tools/minimap/make_minimap_pack.py. O launcher passa
-- TIBIASERVER_UPDATE_URL quando aponta para producao.
TIBIASERVER_UPDATES_URL = os.getenv('TIBIASERVER_UPDATE_URL') or "http://127.0.0.1:8090"

Servers_init = {}

if ENABLE_SERVERS then

    -- URL do login server: o launcher passa TIBIASERVER_LOGIN_URL para apontar
    -- ao servidor de producao; sem a env (rodando o client direto), usa o local.
    local loginUrl = os.getenv('TIBIASERVER_LOGIN_URL') or "http://127.0.0.1:8088/login"
    -- httpLogin=true forca requisicao em HTTP puro (LoginHttp::loginHttpJson);
    -- com https e preciso false, senao ele monta http://host:porta e trava.
    local isHttps = loginUrl:match('^https://') ~= nil
    local loginPort = tonumber(loginUrl:match('^https?://[^/:]+:(%d+)'))
        or (isHttps and 443 or 8088)

    ---
    -- List of servers and their configuration parameters.
    -- Each entry defines port, protocol, and authentication options.
    -- @table Servers_init
    --
    Servers_init = {
        [loginUrl] = {
            port = loginPort,
            protocol = 1525,
            httpLogin = not isHttps,
            useAuthenticator = false
        }
    }

    -- Base do login social (servico gauth/): o client abre o navegador em
    -- <googleLogin>/webservices/gauth/login e polla o /check. Em producao o
    -- gauth mora no MESMO host do login (Caddy roteia /webservices/gauth/*),
    -- entao a base sai do loginUrl sem o sufixo /login; local, o gauth e um
    -- container proprio na 8093. TIBIASERVER_GAUTH_URL vence se vier setada.
    local gauthUrl = os.getenv('TIBIASERVER_GAUTH_URL')
    if not gauthUrl or gauthUrl == '' then
        gauthUrl = loginUrl:gsub('/login$', '')
        if gauthUrl:match('^http://127%.0%.0%.1:8088') then
            gauthUrl = 'http://127.0.0.1:8093'
        end
    end

    -- formato que o client_login do RubinOT consome (getSelectedServerInfo):
    -- loginLink e' o POST JSON do login; googleLogin e' a base do gauth
    Servers = {
        {
            name = 'Elysera',
            loginLink = loginUrl,
            googleLogin = gauthUrl,
            worldHost = ''
        }
    }
end

-- versao do pacote que o login/updater deles mandam no payload
APP_VERSION = 1525

g_app.setName("Elysera OtServer");
g_app.setCompactName("otclient");
g_app.setOrganizationName("otcr");

g_app.hasUpdater = function()
    return (Services.updater and Services.updater ~= "" and g_modules.getModule("updater"))
end

-- setup logger
-- No PACOTE PUBLICADO (tem boot.epk) o log muda de lugar e de nivel:
--   * sai da pasta do jogo -> %LOCALAPPDATA%/Elysera/client.log. Em texto puro ao
--     lado do client ele contradizia o container cifrado: vazava caminho de
--     modulo (/game_memorial/memorial.lua...), que e' justo o que o .epk esconde.
--   * so error/fatal. O warning "Attempt to destroy widget ... two times" sozinho
--     encheu 2,4 MB / 60 mil linhas num unico boot.
-- Build com ENABLE_ENCRYPTION ja descarta info/debug (s_ignoreLogs no logger.cpp),
-- entao o log sempre foi warning+error; aqui cai so mais um degrau.
-- TIBIASERVER_LOG_VERBOSE=1 devolve os warnings no pacote (suporte).
-- Em desenvolvimento nada muda: otclient.log ao lado do binario.
local isPackagedClient = g_resources.fileExists('/boot.epk')
local verboseLog = os.getenv('TIBIASERVER_LOG_VERBOSE') == '1'
local logFile = g_resources.getWorkDir() .. g_app.getCompactName() .. '.log'
if isPackagedClient then
    local localAppData = os.getenv('LOCALAPPDATA')
    if localAppData and localAppData ~= '' then
        -- string.char(92) = barra invertida (evita escape na fonte); o spdlog cria
        -- a pasta Elysera sozinho (os::create_dir e' recursivo)
        logFile = localAppData:gsub(string.char(92), '/') .. '/Elysera/client.log'
    else
        -- fora do Windows: perfil do usuario que o PhysFS ja resolve
        logFile = g_resources.getUserDir() .. 'client.log'
    end
end
g_logger.setLogFile(logFile)
if isPackagedClient then
    -- apaga o log que as versoes anteriores deixavam na pasta do jogo: o updater
    -- preserva .log de proposito, entao sem isso ele ficaria la pra sempre com a
    -- arvore de modulos em texto puro
    pcall(os.remove, g_resources.getWorkDir() .. g_app.getCompactName() .. '.log')
    if not verboseLog then
        -- numero cru: corelib/const.lua ainda nao carregou (Fw::LogError == 4)
        g_logger.setLevel(4)
    end
end
g_logger.info("Operating system: " .. g_platform.getOSName())

-- print first terminal message
g_logger.info(g_app.getName() .. ' ' .. g_app.getVersion() .. ' rev ' .. g_app.getBuildRevision() .. ' (' ..
    g_app.getBuildCommit() .. ') built on ' .. g_app.getBuildDate() .. ' for arch ' ..
    g_app.getBuildArch())

-- setup lua debugger
if os.getenv("LOCAL_LUA_DEBUGGER_VSCODE") == "1" then
    require("lldebugger").start()
    g_logger.debug("Started LUA debugger.")
else
    g_logger.debug("LUA debugger not started (not launched with VSCode local-lua).")
end

-- Proteção camadas 1b/3: em produção os assets vêm de containers cifrados com o
-- índice de arquivos escondido. Dois tiers:
--   boot.epk   (chave EMBUTIDA)  — corelib, client_*, game_* core, data/ (UI):
--              o que a tela de login precisa. Montado AGORA.
--   assets.epk (chave REMOTA)    — os mods game_* de valor (store, wheel, forge,
--              cyclopedia...). A chave vem do login server; montado só APÓS o
--              login, via mountAssetTier(). No boot ele NÃO é montado, então os
--              mods de asset-tier simplesmente não carregam ainda.
-- O archiver serve cada arquivo pelos dois prefixos que os mounts de pasta davam
-- (data/<x> E <x>). things/sounds ficam soltos; init.lua/otclientrc.lua soltos.
-- Sem os .epk (desenvolvimento), monta as pastas soltas como antes.
local workDir = g_resources.getWorkDir()
if g_resources.fileExists('/boot.epk') then
    if not g_resources.addSearchPath(workDir .. 'boot.epk', true) then
        g_logger.fatal('Unable to mount boot.epk')
    end
    -- things/sounds (e o que mais ficar solto em data/)
    g_resources.addSearchPath(workDir .. 'data', true)
    -- raiz de trabalho: init.lua, otclientrc.lua e /data/<x> == /<x>
    if not g_resources.addSearchPath(workDir, true) then
        g_logger.fatal('Unable to add work directory to the search path.')
    end
    -- O g_gameConfig.init() do C++ rodou ANTES deste mount e não achou o
    -- /data/setup.otml (ele vive DENTRO do boot.epk) — ficava tudo nos defaults,
    -- e o viewport 8x6 contra o aware range 22x18 do servidor desalinhava o
    -- parse do mapa inteiro (Thais "escorrendo" em diagonal no live). Relê agora
    -- que o container está montado. (guarda: binário antigo sem o bind não pode
    -- virar fatal do init.lua — sem o reload ele só fica como estava)
    if g_gameConfig.reload then g_gameConfig.reload() end
else
    -- add data directory to the search path
    if not g_resources.addSearchPath(workDir .. 'data', true) then
        g_logger.fatal('Unable to add data directory to the search path.')
    end

    -- o client do RubinOT monta os assets em / E em /data (os modulos deles usam os dois
    -- prefixos: listDirectoryFiles('/data/styles') + importStyle('/styles/...')). Montar a
    -- raiz de trabalho como search path faz /data/<x> resolver igual /<x>
    if not g_resources.addSearchPath(workDir, true) then
        g_logger.fatal('Unable to add work directory to the search path.')
    end

    -- add modules directory to the search path
    if not g_resources.addSearchPath(workDir .. 'modules', true) then
        g_logger.fatal('Unable to add modules directory to the search path.')
    end
end

g_html.addGlobalStyle('/data/styles/html.css')
g_html.addGlobalStyle('/data/styles/custom.css')

-- try to add mods path too
g_resources.addSearchPath(g_resources.getWorkDir() .. 'mods', true)

-- Camada 3: monta o asset-tier (assets.epk) com a chave que o login server
-- entregou e carrega os mods game_* de valor que foram adiados no boot. Chamada
-- pelo fluxo de login (client_login) assim que a chave chega, antes de entrar no
-- jogo. Idempotente. Em desenvolvimento (sem assets.epk, mods soltos) so guarda
-- a chave — os mods ja carregaram das pastas.
function mountAssetTier(assetKeyHex)
    if not g_resources.setAssetTierKey then return true end -- build sem AEAD
    if g_resources.hasAssetTierKey() then return true end   -- ja montado
    if not assetKeyHex or assetKeyHex == '' then return false end
    g_resources.setAssetTierKey(assetKeyHex)

    local workDir = g_resources.getWorkDir()
    if not g_resources.fileExists('/assets.epk') then
        -- dev: sem container; os mods asset-tier ja vieram das pastas soltas
        return true
    end
    if not g_resources.addSearchPath(workDir .. 'assets.epk', true) then
        g_logger.error('mountAssetTier: falha ao montar assets.epk (chave errada?)')
        g_resources.clearAssetTierKey()
        return false
    end
    -- carrega SO os modulos que apareceram agora (os do asset-tier). Snapshot dos
    -- ja conhecidos antes de re-descobrir; os novos sao os do assets.epk. Assim
    -- nao mexemos em modulos boot-tier que ficaram sem carregar de proposito
    -- (ex.: os que tem condicao propria). Os asset-mods sao 'load-later' do
    -- game_interface (que ja rodou sem eles); carregar aqui, antes de entrar no
    -- jogo, e' no tempo certo (eles engancham no onGameStart).
    local before = {}
    for _, m in ipairs(g_modules.getModules()) do before[m:getName()] = true end
    g_modules.discoverModules()
    local loaded = 0
    for _, mod in ipairs(g_modules.getModules()) do
        if not before[mod:getName()] and not mod:isLoaded() then
            pcall(function() mod:load() end)
            if mod:isLoaded() then loaded = loaded + 1 end
        end
    end
    g_logger.info('mountAssetTier: asset-tier montado, ' .. loaded .. ' modulos novos carregados')
    return true
end

-- setup directory for saving configurations
g_resources.setupUserWriteDir(('%s/'):format(g_app.getCompactName()))

-- search all packages
g_resources.searchAndAddPackages('/', '.otpkg', true)

-- load settings
g_configs.loadSettings('/config.otml')

g_modules.discoverModules()

-- lacunas de engine para a arvore do RubinOT, ANTES de qualquer modulo: o proprio
-- corelib deles usa insertLuaCall e g_resources.getLayout ja no load
dofile('/rubinot_compat')

-- tabela de areas/subareas do mapa (cyclopedia -> aba Map): id -> nome/tipo/filhos.
-- GERADA do map.dat do RubinOT (tools/mapareas). Precisa vir antes do compat definir
-- os getters g_things.getAreaById/getAreaNameById/getSubAreaById que a leem.
dofile('/rubinot_areas')

-- retangulos clicaveis das 175 subareas (aba Map da cyclopedia). RealMap.load()
-- registra cada um no g_realMinimap com o areaId da subarea correspondente.
dofile('/rubinot_regions')

-- catalogo estatico das casas (aba Houses da cyclopedia): clientid -> nome,
-- aluguel, camas, sqm, guildhall, entry. GERADO por tools/gen_house_catalog.py
-- do otservbr-house.xml; o compat le em g_things.getHouseList.
dofile('/rubinot_houses')

-- libraries modules 0-99
-- corelib antes do lote: o client_styles do RubinOT tem autoload-priority 9 e usa
-- g_resources.getLayout, que sai do compat acima
g_modules.ensureModuleLoaded('corelib')
-- stubs que o corelib deles apagaria se viessem antes (g_keyboard = {})
dofile('/rubinot_compat_post')
-- ponte da Cyclopedia (bestiary/charms): renomeia envio e eventos para a API deles.
-- depois do corelib de proposito -- os adaptadores usam signalcall
dofile('/rubinot_compat_cyclopedia')
-- aba Character da mesma janela (base info, inspecao, mortes, achievements,
-- item summary, appearances, titulos e offence/defence/misc)
dofile('/rubinot_compat_cyclopedia_character')
g_modules.autoLoadModules(99)
g_modules.ensureModuleLoaded('gamelib')
-- o const.lua do RubinOT numera as features pelo enum do engine DELES; este
-- arquivo (gerado, ver cabecalho) impoe os numeros do nosso const.h por cima
dofile('/rubinot_compat_features')
g_modules.ensureModuleLoaded('modulelib')
g_modules.ensureModuleLoaded("startup")

g_modules.autoLoadModules(999)
g_modules.ensureModuleLoaded('game_shaders') -- pre load

local function loadModules()
    -- client modules 100-499
    g_modules.autoLoadModules(499)
    g_modules.ensureModuleLoaded('client')

    -- eram dependencias do client_entergame (aposentado no port do RubinOT) e
    -- ninguem mais os garante: game_features aplica o set canonico de features do
    -- 15.25 no setClientVersion (sem ele o primeiro pacote sai com layout errado e
    -- o Canary recusa com "RSA Decrypt Failed") e game_things carrega os
    -- appearances (sem ele toda criatura e' invisivel). Depois do 'client' de
    -- proposito: o client_assets (que configura os paths dos assets 15.25) mora
    -- nesse lote -- antes dele o game_things cai no loader de .dat antigo
    g_modules.ensureModuleLoaded('game_features')
    g_modules.ensureModuleLoaded('game_things')

    -- game modules 500-999
    g_modules.autoLoadModules(999)
    g_modules.ensureModuleLoaded('game_interface')

    -- mods 1000-9999
    g_modules.autoLoadModules(9999)
    g_modules.ensureModuleLoaded('client_mods')

    -- Camada 3 (dev/teste): se a chave do asset-tier vier no ambiente, monta o
    -- asset-tier e carrega os mods adiados JA no boot. Em produção quem chama
    -- mountAssetTier é o fluxo de login (client_login), com a chave do server.
    local ak = os.getenv('TIBIASERVER_ASSET_KEY')
    if ak and ak ~= '' then
        mountAssetTier(ak)
    end

    local script = '/' .. g_app.getCompactName() .. 'rc.lua'

    if g_resources.fileExists(script) then
        dofile(script)
    end

    -- uncomment the line below so that modules are reloaded when modified. (Note: Use only mod dev)
    -- g_modules.enableAutoReload()
end

-- run updater, must use data.zip
if g_app.hasUpdater() then
    g_modules.ensureModuleLoaded("updater")
    return Updater.init(loadModules)
end

loadModules()
