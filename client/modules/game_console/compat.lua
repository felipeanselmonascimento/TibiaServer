-- Camada de compatibilidade do porte do RubinOT.
--
-- O client deles injeta 'm_interface' e 'm_settings' no sandbox de todo modulo; o
-- otclient do mehah so injeta 'modules' (= package.loaded), entao sem isto o init()
-- morre na primeira linha. Mesmo shim do game_helper/compat.lua.

-- ===== m_interface / m_settings =====
--
-- Resolucao preguicosa: o game_interface so preenche gameMapPanel e companhia no
-- init() dele.

m_interface = setmetatable({}, {
    __index = function(_, key)
        local interface = modules.game_interface
        return interface and interface[key]
    end
})

m_settings = setmetatable({}, {
    __index = function(_, key)
        local settings = modules.client_settings
        return settings and settings[key]
    end
})

-- ===== constantes do gamelib deles =====
--
-- Moram no gamelib/const.lua do RubinOT; o nosso nao tem. Sem elas o addTabMessages
-- recebe nome nil e o TabMessages.setup estoura no '#displayName'.

HELP_CHANNEL = 7
LOCAL_CHAT_NAME = 'Nearby Chat'
SERVER_LOG_NAME = 'Server Log'
NPC_NAME_CHAT = 'NPCs'
SPELL_CHANNEL_NAME = 'Spells'
SPELL_CHANNEL_ID = 65519
RAID_CHANNEL_NAME = 'Raids'
RAID_CHANNEL_ID = 65518
GroupTypes = {
    GroupNone = 0,
    GroupPlayer = 1,
    GroupTutor = 2,
    GroupSeniorTutor = 3,
    GroupGameMaster = 4,
    GroupCommunity = 5,
    GroupAdministrator = 6,
    GroupRecorder = 254
}

BALANCE_WIDGET = "[img src='/images/icons/icon-balance.png' offset='0 4' width='11' height='11'] "
STARGOLD_WIDGET = "[img src='/images/store/icon-star-gold.png' offset='0 3' width='9' height='10'] "

-- ===== g_app:isMobile() =====
--
-- La o isMobile pendura no g_app; aqui o binding e do g_platform (luafunctions.cpp).
-- Os bindings de singleton ignoram o self, entao o proxy nao atrapalha as outras
-- chamadas de g_app.

if not g_app.isMobile then
    local realApp = g_app

    g_app = setmetatable({
        isMobile = function()
            return g_platform.isMobile()
        end
    }, { __index = realApp })
end

-- ===== bindings de g_game que so existem no client deles =====
--
-- Sao extensoes de protocolo do RubinOT; o Canary nao responde a nenhuma, entao o que da
-- para resolver localmente resolve-se, e o resto e no-op. Bindings de singleton ignoram o
-- self, entao o proxy nao atrapalha as chamadas normais de g_game.

local realGame = g_game

local gameFallback = {
    -- envelopa lote de atualizacao na UI deles; aqui nao ha equivalente
    doThing = function() end,

    getWorldId = function()
        return 0
    end,

    isInCinematicView = function()
        return false
    end,

    getLocalPlayerName = function()
        local player = realGame.getLocalPlayer()
        return player and player:getName() or ''
    end,

    -- o 4o argumento e o 'statement' do sistema de report deles
    sendTalkChannel = function(mode, channelId, message)
        return realGame.talkChannel(mode, channelId, message)
    end,

    thanksForHelping = function() end,
    mutePlayer = function() end
}

-- Estes precisam ganhar do g_game real: existem aqui, mas com outra assinatura.
local gameOverrides = {
    -- o talkPrivate deles leva um worldId no fim que o nosso nao tem
    talkPrivate = function(mode, receiver, message)
        return realGame.talkPrivate(mode, receiver, message)
    end
}

g_game = setmetatable({}, {
    __index = function(_, key)
        local value = gameOverrides[key]

        if value ~= nil then
            return value
        end

        value = realGame[key]

        if value ~= nil then
            return value
        end

        return gameFallback[key]
    end
})

-- ===== switchChat(enabled) =====
--
-- O client_settings (dataset 'chatModeOn') chama modules.game_console.switchChat, que era
-- da versao antiga. Aqui o equivalente e o toggleChat, que alterna: com o chat ja no
-- estado pedido nao ha o que fazer. Late binding de proposito -- toggleChat/isChatEnabled
-- so existem depois que o console.lua roda.

function switchChat(enabled)
    enabled = enabled and true or false

    if isChatEnabled() == enabled then
        return
    end

    toggleChat()
end

-- ===== modulos que nao existem aqui =====
--
-- Nomes diferentes ou sem equivalente. Stub em vez de erro: nenhum deles impede o
-- chat de funcionar, mas todos estouram no clique/uso se ficarem nil.

local realModules = modules

local moduleOverrides = {
    -- la e 'game_walking' com WSAD proprio; aqui e o game_walk, que nao expoe nada
    -- disso (stopSmartWalk e local). Sem WSAD, nao ha o que ligar/desligar ao focar
    -- a caixa de texto.
    game_walking = {
        enableWSAD = function() end,
        disableWSAD = function() end,
        stopSmartWalk = function() end
    },

    -- barra lateral de canais deles; sem equivalente aqui
    game_sidebars = {
        getChannelOptions = function()
            return {}
        end,
        setChannelOptions = function() end
    },

    -- so usado para nomear o mundo em mensagem inter-server (Message.lua); nil faz o
    -- codigo cair no texto padrao ("unknown" / "Inter Server")
    client_login = {
        getWorldInfo = function()
            return nil
        end
    },

    -- report de statement/nome pelo menu do chat; aqui o report e o game_bugreport,
    -- que nao tem essas duas rotas
    game_report = {
        doReportStatement = function() end,
        doReportName = function() end
    },

    -- o exiva_option.lua original do modulo foi removido nesta copia
    game_exiva_options = {
        onRequestExivaOptions = function() end
    }
}

modules = setmetatable({}, {
    __index = function(_, name)
        return moduleOverrides[name] or realModules[name]
    end
})
