-- Aba Screenshot: o print manual (hotkey) e os 17 eventos de print automatico.
--
-- O evento vem do SERVIDOR: opcode 117 (GameServerTakeScreenshot) -> LocalPlayer
-- dispara onTakeScreenshot(type) (src/client/localplayer.cpp). Aqui a gente so'
-- decide se aquele tipo esta' ligado nas opcoes e tira o print.
--
-- Isto substitui a injecao do game_notifications/controllers/screenshot.lua, que
-- guardava as opcoes soltas no g_settings ("LevelUp", "DeathPvE"...) e montava
-- uma aba na janela velha. Agora as chaves sao as do clientoptions.json.

ScreenShot = ScreenShot or {}

-- Os valores sao os do NOSSO protocolo (protocolcodes.h / gamelib/protocol.lua).
-- O RubinOT usa -99 para VALUABLE_LOOT porque o servidor deles manda assim; o
-- Canary manda 17.
ScreenShot.ScreenshotType = {
    NONE = 0,
    ACHIEVEMENT = 1,
    BESTIARY_ENTRY_COMPLETED = 2,
    BESTIARY_ENTRY_UNLOCKED = 3,
    BOSS_DEFEATED = 4,
    DEATH_PVE = 5,
    DEATH_PVP = 6,
    LEVEL_UP = 7,
    PLAYER_KILL_ASSIST = 8,
    PLAYER_KILL = 9,
    PLAYER_ATTACKING = 10,
    TREASURE_FOUND = 11,
    SKILL_UP = 12,
    HIGHEST_DAMAGE_DEALT = 13,
    HIGHEST_HEALING_DONE = 14,
    LOW_HEALTH = 15,
    GIFT_OF_LIFE_TRIGGERED = 16,
    VALUABLE_LOOT = 17
}

-- tipo do servidor -> chave da opcao (o id da CheckBox em options/screenshot.otui)
local T = ScreenShot.ScreenshotType
ScreenShot.AutoScreenshotEvents = {
    [T.LEVEL_UP] = { settingKey = "screenshotLevelUp", label = "Level Up" },
    [T.SKILL_UP] = { settingKey = "screenshotSkillUp", label = "Skill Up" },
    [T.ACHIEVEMENT] = { settingKey = "screenshotAchievement", label = "Achievement" },
    [T.BESTIARY_ENTRY_UNLOCKED] = { settingKey = "screenshotBestiaryUnlocked", label = "Bestiary Entry Unlocked" },
    [T.BESTIARY_ENTRY_COMPLETED] = { settingKey = "screenshotBestiaryComplete", label = "Bestiary Entry Completed" },
    [T.TREASURE_FOUND] = { settingKey = "screenshotTreasure", label = "Treasure Found" },
    [T.VALUABLE_LOOT] = { settingKey = "screenshotValuableLoot", label = "Valuable Loot" },
    [T.BOSS_DEFEATED] = { settingKey = "screenshotBossDefeated", label = "Boss Defeated" },
    [T.DEATH_PVE] = { settingKey = "screenshotDeathPve", label = "Death PvE" },
    [T.DEATH_PVP] = { settingKey = "screenshotDeathPvp", label = "Death PvP" },
    [T.PLAYER_KILL] = { settingKey = "screenshotPlayerKill", label = "Player Kill" },
    [T.PLAYER_KILL_ASSIST] = { settingKey = "screenshotPlayerKillAssist", label = "Player Kill Assist" },
    [T.PLAYER_ATTACKING] = { settingKey = "screenshotPlayerAttacking", label = "Player Attacking" },
    [T.HIGHEST_DAMAGE_DEALT] = { settingKey = "screenshotHighestDamage", label = "Highest Damage Dealt" },
    [T.HIGHEST_HEALING_DONE] = { settingKey = "screenshotHighestHealing", label = "Highest Healing Done" },
    [T.LOW_HEALTH] = { settingKey = "screenshotLowHealth", label = "Low Health" },
    [T.GIFT_OF_LIFE_TRIGGERED] = { settingKey = "screenshotGiftOfLife", label = "Gift of Life Triggered" }
}

local SCREENSHOT_DIR = "screenshots"

local pendingEvent = nil
local connected = false

--------------------------------------------------------------------------------
-- arquivo
--------------------------------------------------------------------------------

local function ensureDir()
    if not g_resources.directoryExists(SCREENSHOT_DIR) then
        g_resources.makeDir(SCREENSHOT_DIR)
    end
end

-- nunca sobrescreve: dois prints no mesmo segundo viram _0, _1...
local function freeName(base)
    local path = SCREENSHOT_DIR .. "/" .. base .. ".png"
    local n = 0

    while g_resources.fileExists(path) do
        path = SCREENSHOT_DIR .. "/" .. base .. "_" .. n .. ".png"
        n = n + 1
    end

    return path
end

local function baseName()
    local player = g_game.getLocalPlayer()
    if not player then
        return string.format("screenshot_%s", os.date("%Y-%m-%d_%H-%M-%S"))
    end

    return string.format("%s_%d_%s", player:getName() or "player",
        player:getLevel() or 1, os.date("%Y-%m-%d_%H-%M-%S"))
end

local function announce(path, event)
    local dir = (g_resources.getRealDir() or ""):gsub("\\", "/")
    local message = string.format("Screenshot for event %s has been saved to location '%s/%s'.",
        event or "Hotkey", dir, path)

    if modules.game_console then
        modules.game_console.addText(message, MessageModes.ChannelManagement, tr("Server Log"))
    end

    return message
end

-- O print tem que sair no frame SEGUINTE: quem dispara e' um clique ou uma tecla,
-- e o widget que ainda esta' com o mouse em cima (ou o menu que acabou de fechar)
-- apareceria na imagem. O RubinOT usa os mesmos 50 ms.
local function shoot(mapOnly, event)
    ensureDir()

    if pendingEvent then
        removeEvent(pendingEvent)
    end

    local path = freeName(baseName())

    pendingEvent = scheduleEvent(function()
        pendingEvent = nil

        if mapOnly then
            g_app.doMapScreenshot(path)
        else
            g_app.doScreenshot(path)
        end

        local message = announce(path, event)

        if event and modules.game_textmessage and modules.game_textmessage.displayStatusMessage then
            modules.game_textmessage.displayStatusMessage(message)
        end
    end, 50)
end

--------------------------------------------------------------------------------
-- API
--------------------------------------------------------------------------------

-- hotkey "Take Screenshot" / "Take Map Screenshot". Sem argumento, respeita a
-- opcao "gameWindowScreen" (recortar so' a janela do jogo).
function ScreenShot.take(mapOnly)
    if not g_game.isOnline() then
        return
    end

    if mapOnly == nil then
        mapOnly = getOption("gameWindowScreen") and true or false
    end

    shoot(mapOnly, nil)
end

function ScreenShot.onTakeScreenshot(_, screenshotType)
    if not getOption("autoScreenshot") or not g_game.isOnline() then
        return
    end

    local event = ScreenShot.AutoScreenshotEvents[screenshotType]
    if not event or not getOption(event.settingKey) then
        return
    end

    shoot(getOption("gameWindowScreen") and true or false, event.label)
end

function ScreenShot.openFolder()
    ensureDir()
    g_platform.openDir(g_resources.getWriteDir() .. "/" .. SCREENSHOT_DIR)
end

-- (o botao Reset da aba nao passa por aqui: o resetWindow("screenshot") generico
-- do settings.lua ja' devolve ao padrao toda chave cujo id aparece na janela)

function ScreenShot.setup()
    if connected then
        return
    end

    connected = true
    connect(LocalPlayer, { onTakeScreenshot = ScreenShot.onTakeScreenshot })
end

function ScreenShot.terminate()
    if pendingEvent then
        removeEvent(pendingEvent)
        pendingEvent = nil
    end

    if connected then
        connected = false
        disconnect(LocalPlayer, { onTakeScreenshot = ScreenShot.onTakeScreenshot })
    end
end
