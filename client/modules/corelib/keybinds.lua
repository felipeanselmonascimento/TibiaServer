-- KeyBinds / KeyBind: o motor de hotkeys nomeadas do modelo RubinOT.
--
-- Cada acao tem um `jsonName` -- e' com ele que a tecla e' gravada em
-- Options.hotkeySets[perfil][chatOn|chatOff], no clientoptions.json. O catalogo
-- abaixo e' a lista canonica de acoes (categoria + nome legivel + jsonName), a
-- mesma do client deles, com os callbacks apontando para os NOSSOS modulos.
--
-- Quem registra callback proprio (todo modulo que chamava Keybind.bind) continua
-- mandando: o keybind_compat injeta os callbacks do modulo por cima da entrada do
-- catalogo. As acoes que ninguem registra ficam com o callback daqui -- e as que
-- nosso client ainda nao faz ficam sem callback nenhum (aparecem na janela de
-- opcoes e nao fazem nada, em vez de quebrar).

KeyBinds = {}
KeyBind = {}

KeyBinds.Hotkeys = {}

-- keysequence -> { option = categoria, action = nome da acao }
local keysInUse = {}
local actionThrottle = 0

local DIAGONAL_ACTIONS = {
    ["Go North-East"] = true,
    ["Go North-West"] = true,
    ["Go South-East"] = true,
    ["Go South-West"] = true
}

-- guarda das acoes: so dispara com o painel do jogo focado (senao digitar no chat
-- executaria hotkey) e com um respiro de 10ms entre disparos
function canPerformAction(ignoreFocus)
    if not ignoreFocus then
        local gameRootPanel = rootWidget and rootWidget:getChildById("gameRootPanel")
        if not gameRootPanel or not gameRootPanel:isFocused() then
            return false
        end
    end

    if actionThrottle > g_clock.millis() then
        return false
    end

    actionThrottle = g_clock.millis() + 10
    return true
end

-- callback do catalogo: nunca deixa um modulo ausente derrubar o client, so vira
-- no-op registrado no log (o catalogo cobre acoes que nem todo servidor tem)
local function guarded(fn, ignoreFocus)
    return function(...)
        if not canPerformAction(ignoreFocus) then
            return
        end

        local ok, err = pcall(fn, ...)
        if not ok then
            g_logger.debug("[KeyBinds] acao falhou: " .. tostring(err))
        end
    end
end

-- atalho para as acoes que so ligam/desligam uma opcao do client
local function toggleOption(key)
    return function()
        local options = modules.client_options
        if options and options.getOption then
            options.setOption(key, not options.getOption(key))
        end
    end
end

-- foca uma aba do console, se ela existir. Nao usa addTab direto porque ele
-- INVENTA a aba quando ela nao existe -- sobraria uma aba solta, sem canal atras
local function selectConsoleTab(name)
    return function()
        local console = modules.game_console
        local label = tr(name)

        if console.getTab(label) then
            console.addTab(label, true)
        end
    end
end

-- uma das janelas do seletor de analisadores (game_analyser)
local function toggleAnalyser(buttonId)
    return function() modules.game_analyser.toggleAnalysers(buttonId) end
end

-- pula para o perfil de hotkeys seguinte/anterior, na ordem do combo da janela
local function cycleHotkeyPreset(step)
    return function()
        local presets = Keybind and Keybind.presets or {}
        if #presets < 2 then
            return
        end

        local current = 1
        for index, name in ipairs(presets) do
            if name == Keybind.currentPreset then
                current = index
                break
            end
        end

        modules.client_settings.Hotkeys.changeProfile(presets[(current - 1 + step) % #presets + 1])
    end
end

-- o buffer de mensagens da aba aberta no console
local function currentConsoleBuffer()
    local tab = modules.game_console.getCurrentTab()
    return tab and tab.tabPanel and tab.tabPanel:getChildById("consoleBuffer")
end

--------------------------------------------------------------------------------
-- catalogo
--------------------------------------------------------------------------------

local CATALOG = {
    -- Action Bar ------------------------------------------------------------
    { "Action Bar", "Show/hide Bottom Action Bar 1", "ToggleActionBar1", down = toggleOption("actionBarShowBottom1") },
    { "Action Bar", "Show/hide Bottom Action Bar 2", "ToggleActionBar2", down = toggleOption("actionBarShowBottom2") },
    { "Action Bar", "Show/hide Bottom Action Bar 3", "ToggleActionBar3", down = toggleOption("actionBarShowBottom3") },
    { "Action Bar", "Show/hide Bottom Action Bars", "ToggleBottomActionBars", down = toggleOption("allActionBar13") },
    { "Action Bar", "Show/hide Left Action Bar 1", "ToggleLeftActionBar1", down = toggleOption("actionBarShowLeft1") },
    { "Action Bar", "Show/hide Left Action Bar 2", "ToggleLeftActionBar2", down = toggleOption("actionBarShowLeft2") },
    { "Action Bar", "Show/hide Left Action Bar 3", "ToggleLeftActionBar3", down = toggleOption("actionBarShowLeft3") },
    { "Action Bar", "Show/hide Left Action Bars", "ToggleLeftActionBars", down = toggleOption("allActionBar46") },
    { "Action Bar", "Show/hide Right Bar 1", "ToggleRightActionBar1", down = toggleOption("actionBarShowRight1") },
    { "Action Bar", "Show/hide Right Bar 2", "ToggleRightActionBar2", down = toggleOption("actionBarShowRight2") },
    { "Action Bar", "Show/hide Right Bar 3", "ToggleRightActionBar3", down = toggleOption("actionBarShowRight3") },
    { "Action Bar", "Show/hide Right Bars", "ToggleRightActionBars", down = toggleOption("allActionBar79") },

    -- Battle List -----------------------------------------------------------
    { "Battle List", "Attack First Target", "AttackFirstTarget",
      down = function() modules.game_battle.chooseFirstCreature() end },
    { "Battle List", "Attack Next Target", "AttackNextTarget",
      down = function() modules.game_battle.chooseNextCreature() end },
    { "Battle List", "Attack Previous Target", "AttackPreviousTarget",
      down = function() modules.game_battle.choosePrevCreature() end },

    -- Chat Channel ----------------------------------------------------------
    { "Chat Channel", "Close Current Channel", "CloseCurrentChannel",
      down = function() modules.game_console.removeCurrentTab() end },
    { "Chat Channel", "Next Channel", "NextChannel" },
    { "Chat Channel", "Previous Channel", "PreviousChannel" },
    { "Chat Channel", "Open Channel List", "OpenChannelList",
      down = function() g_game.requestChannels() end },
    { "Chat Channel", "Open Help Channel", "OpenHelpChannel",
      down = function() modules.game_console.openHelp() end },
    { "Chat Channel", "Show Default Channel", "ShowDefaultChannel",
      down = function() modules.game_console.selectDefault() end },
    { "Chat Channel", "Open Loot Channel", "OpenLootChannel",
      down = selectConsoleTab("Loot") },
    { "Chat Channel", "Open NPC Channel", "OpenNPCChannel",
      down = selectConsoleTab("NPCs") },
    { "Chat Channel", "Open Server Channel", "OpenServerChannel",
      down = selectConsoleTab("Server Log") },

    -- Chat ------------------------------------------------------------------
    { "Chat", "Send current chat line", "PressEnterInChat",
      down = function() modules.game_console.sendCurrentMessage() end },
    -- filtro de mensagem de servidor por canal: o nosso console so tem o global
    { "Chat", "Show/hide Show Server messages in current channel", "ToggleShowServermessagesInCurrentChannel" },

    -- Chat Mode -------------------------------------------------------------
    { "Chat Mode", "Set To Chat Off", "ChatModeOff",
      down = function() modules.game_console.switchChat(false) end },
    { "Chat Mode", "Set To Chat On", "ChatModeOn",
      down = function() modules.game_console.switchChat(true) end },
    -- chat on temporario (volta sozinho ao mandar a linha): nao existe aqui
    { "Chat Mode", "Set To Chat On*", "ChatModeTemporaryOnEnter" },

    -- Chat Text ---------------------------------------------------------------
    -- ignoreFocus: sao acoes do chat, valem com o campo de texto focado
    { "Chat Text", "Copy to clipboard", "Copy", ignoreFocus = true,
      down = function()
          local buffer = currentConsoleBuffer()
          if buffer and buffer.selectionText then
              g_window.setClipboardText(buffer.selectionText)
          end
      end },
    { "Chat Text", "Select All", "SelectAll", ignoreFocus = true,
      down = function()
          local buffer = currentConsoleBuffer()
          if buffer then
              modules.game_console.selectAll(buffer)
          end
      end },

    -- Combat ----------------------------------------------------------------
    { "Combat", "Toggle Chase Mode", "ToggleChaseOpponents",
      down = function()
          g_game.setChaseMode(g_game.getChaseMode() == ChaseOpponent and DontChase or ChaseOpponent)
      end },
    { "Combat", "Toggle Secure Mode", "ToggleSecureMode",
      down = function() g_game.setSafeFight(not g_game.isSafeFight()) end },

    -- Containers ------------------------------------------------------------
    { "Containers", "Toggle Manual Sort Mode", "ToggleManualSortMode",
      down = function() modules.game_containers.toggleManualSort() end },

    -- Dialogs ---------------------------------------------------------------
    { "Dialogs", "Open Bugreport", "Bugreport",
      down = function() modules.game_bugreport.show(nil, 3) end },
    { "Dialogs", "Open Cyclopedia - Bestiary", "ShowBestiary",
      down = function() modules.game_cyclopedia.toggleRedirect("Bestiary") end },
    { "Dialogs", "Open Cyclopedia - Character", "ShowCharacterInfo",
      down = function() modules.game_cyclopedia.toggleRedirect("Character") end },
    { "Dialogs", "Open Cyclopedia - Charms", "ShowCharms",
      down = function() modules.game_cyclopedia.toggleRedirect("Charm") end },
    { "Dialogs", "Open Cyclopedia - Items", "ShowItemInformation",
      down = function() modules.game_cyclopedia.toggleRedirect("Items") end },
    { "Dialogs", "Open Cyclopedia - Map", "ShowCyclopediaMap",
      down = function() modules.game_cyclopedia.toggleRedirect("Map") end },
    { "Dialogs", "Open Exaltation Forge", "OpenExaltationForgeDialog",
      down = function() modules.game_forge:toggle() end },
    { "Dialogs", "Open Options", "ShowOptions",
      down = function() modules.client_options.toggle() end },
    { "Dialogs", "Open Prey Dialog", "ShowPrey",
      down = function() modules.game_prey:show() end },
    { "Dialogs", "Open Questlog", "ShowQuestlog",
      down = function() modules.game_questlog:toggle() end },
    { "Dialogs", "Open Reward Wall", "OpenRewardWall",
      down = function() g_game.openDailyReward() end },
    { "Dialogs", "Open Wheel of Destiny", "OpenOwnSkillWheel",
      down = function() modules.game_wheel:toggle() end },
    { "Dialogs", "Open Ignore List", "ShowIgnorelist",
      down = function() modules.game_console.onClickIgnoreButton() end },
    { "Dialogs", "Open Manage Containers", "OpenManageLootContainer",
      down = function() modules.game_quickloot.QuickLoot.toggle() end },
    { "Dialogs", "Open Options - Custom Hotkeys", "ShowOptionsHotkeys",
      down = function() modules.client_settings.openCategory("controls", "customHotkeys") end },
    -- Compendium, Exiva e o menu Social sao features do servidor deles
    { "Dialogs", "Open Compendium", "ShowCompendium" },
    { "Dialogs", "Open Exiva Options", "ShowExivaOptions" },
    { "Dialogs", "Open Social - Assemble Team", "AssembleTeam" },
    { "Dialogs", "Open Social - Badges", "Badges" },
    { "Dialogs", "Open Social - Friend List", "FriendList" },
    { "Dialogs", "Open Social - Friend Config", "FriendsConfiguration" },
    { "Dialogs", "Open Social - Friend Invitations", "FriendInvites" },
    { "Dialogs", "Open Social - Friend Search", "AccountSearch" },
    { "Dialogs", "Open Social - Join Team", "JoinTeam" },

    -- Loot ------------------------------------------------------------------
    { "Loot", "Quick Loot Nearby Corpses", "QuickLootAreaAtPlayer",
      down = function() g_game.quickLootArea() end },

    -- Minimap ---------------------------------------------------------------
    { "Minimap", "Center", "MinimapCenter",
      down = function() modules.game_minimap.minimapWidget:center() end },
    { "Minimap", "One Floor Down", "MinimapFloorDown",
      down = function() modules.game_minimap.minimapWidget:floorDown(1) end },
    { "Minimap", "One Floor Up", "MinimapFloorUp",
      down = function() modules.game_minimap.minimapWidget:floorUp(1) end },
    { "Minimap", "Scroll East", "MinimapScrollEast",
      press = function() modules.game_minimap.minimapWidget:move(-1, 0) end },
    { "Minimap", "Scroll North", "MinimapScrollNorth",
      press = function() modules.game_minimap.minimapWidget:move(0, 1) end },
    { "Minimap", "Scroll South", "MinimapScrollSouth",
      press = function() modules.game_minimap.minimapWidget:move(0, -1) end },
    { "Minimap", "Scroll West", "MinimapScrollWest",
      press = function() modules.game_minimap.minimapWidget:move(1, 0) end },
    { "Minimap", "Zoom In", "MinimapZoomIn",
      down = function() modules.game_minimap.minimapWidget:zoomIn() end },
    { "Minimap", "Zoom Out", "MinimapZoomOut",
      down = function() modules.game_minimap.minimapWidget:zoomOut() end },
    { "Minimap", "Show", "MinimapShow",
      down = function() modules.game_minimap:toggle() end },

    -- Helper (nosso modulo portado do RubinOT) -------------------------------
    { "Helper", "Show Helper", "ShowHelper",
      down = function() modules.game_helper.toggle() end },
    { "Helper", "Enable/Disable Helper", "HelperStatus",
      down = function() modules.game_helper:botStatus() end },
    { "Helper", "Enable/Disable Auto Target", "HelperTarget",
      down = function() modules.game_helper.toggleAutoTarget() end },
    { "Helper", "Enable/Disable Magic Shooter", "HelperShooter",
      down = function() modules.game_helper.toggleMagicShooter() end },
    { "Helper", "Enable/Disable Target and Magic Shooter", "HelperTargetShooter",
      down = function()
          modules.game_helper.toggleAutoTarget()
          modules.game_helper.toggleMagicShooter()
      end },
    { "Helper", "Change Shooter Preset", "HelperPreset",
      down = function() modules.game_helper.toggleShooterPreset() end },

    -- Misc. -----------------------------------------------------------------
    { "Misc.", "Change Character", "ChangeCharacter",
      down = function() modules.client_entergame.EnterGame.show() end },
    { "Misc.", "Clear oldest message from Game Window", "ClearOldestMessage",
      down = function()
          g_map.cleanTexts()
          modules.game_textmessage.clearMessages()
      end },
    { "Misc.", "Customise Character", "RequestOutfitsFromServer",
      down = function() g_game.requestOutfit(0) end },
    { "Misc.", "Logout", "Logout",
      down = function() modules.game_interface.tryLogout(false) end },
    { "Misc.", "Take Screenshot", "TakeScreenshot", ignoreFocus = true,
      down = function() modules.client_settings.ScreenShot.take(false) end },
    { "Misc.", "Next Hotkey Preset", "NextHotkeyPreset", down = cycleHotkeyPreset(1) },
    { "Misc.", "Previous Hotkey Preset", "PreviousHotkeyPreset", down = cycleHotkeyPreset(-1) },
    { "Misc.", "Take Map Screenshot", "TakeMapScreenshot", ignoreFocus = true,
      down = function() modules.client_settings.ScreenShot.take(true) end },
    -- Lenshelp e o Exiva sao features do servidor deles

    { "Misc.", "Activate Lenshelp", "ShowLenshelp" },
    { "Misc.", "Allow/disallow all character to Exiva me", "ToggleExiaAllowAll" },

    -- Movement --------------------------------------------------------------
    { "Movement", "Mount/dismount", "ToggleMounted",
      down = function() modules.game_playermount.toggleMount() end },
    { "Movement", "Stop All Actions", "StopPlayer",
      down = function() modules.game_interface.cancelAll() end },
    -- as direcoes usam os tres callbacks das setas (o press e' o que repete o
    -- passo). North e cia sao globais do gamelib: so' podem ser lidos em runtime,
    -- que e' por isso que estao dentro das funcoes e nao num parametro
    { "Movement", "Go North", "GoNorth", dontBindChatoff = true,
      down = function() modules.game_walk.walkKeyDown(North) end,
      up = function() modules.game_walk.walkKeyUp(North) end,
      press = function() modules.game_walk.walkKeyPress(North) end },
    { "Movement", "Go East", "GoEast", dontBindChatoff = true,
      down = function() modules.game_walk.walkKeyDown(East) end,
      up = function() modules.game_walk.walkKeyUp(East) end,
      press = function() modules.game_walk.walkKeyPress(East) end },
    { "Movement", "Go South", "GoSouth", dontBindChatoff = true,
      down = function() modules.game_walk.walkKeyDown(South) end,
      up = function() modules.game_walk.walkKeyUp(South) end,
      press = function() modules.game_walk.walkKeyPress(South) end },
    { "Movement", "Go West", "GoWest", dontBindChatoff = true,
      down = function() modules.game_walk.walkKeyDown(West) end,
      up = function() modules.game_walk.walkKeyUp(West) end,
      press = function() modules.game_walk.walkKeyPress(West) end },
    { "Movement", "Go North-East", "GoNorthEast", dontBindChatoff = true,
      down = function() modules.game_walk.walkKeyDown(NorthEast) end,
      up = function() modules.game_walk.walkKeyUp(NorthEast) end,
      press = function() modules.game_walk.walkKeyPress(NorthEast) end },
    { "Movement", "Go North-West", "GoNorthWest", dontBindChatoff = true,
      down = function() modules.game_walk.walkKeyDown(NorthWest) end,
      up = function() modules.game_walk.walkKeyUp(NorthWest) end,
      press = function() modules.game_walk.walkKeyPress(NorthWest) end },
    { "Movement", "Go South-East", "GoSouthEast", dontBindChatoff = true,
      down = function() modules.game_walk.walkKeyDown(SouthEast) end,
      up = function() modules.game_walk.walkKeyUp(SouthEast) end,
      press = function() modules.game_walk.walkKeyPress(SouthEast) end },
    { "Movement", "Go South-West", "GoSouthWest", dontBindChatoff = true,
      down = function() modules.game_walk.walkKeyDown(SouthWest) end,
      up = function() modules.game_walk.walkKeyUp(SouthWest) end,
      press = function() modules.game_walk.walkKeyPress(SouthWest) end },

    -- PvP Mode ----------------------------------------------------------------
    -- o setPVPMode ja' se cala sozinho quando o servidor nao tem GamePVPMode
    { "PvP Mode", "Set to Dove", "SetPvPModeDove",
      down = function() g_game.setPVPMode(PVPWhiteDove) end },
    { "PvP Mode", "Set to White Hand", "SetPvPModeWhiteHand",
      down = function() g_game.setPVPMode(PVPWhiteHand) end },
    { "PvP Mode", "Set to Yellow Hand", "SetPvPModeYellowHand",
      down = function() g_game.setPVPMode(PVPYellowHand) end },
    { "PvP Mode", "Set to Red Fist", "SetPvPModeRedFist",
      down = function() g_game.setPVPMode(PVPRedFist) end },

    -- Sound -----------------------------------------------------------------
    { "Sound", "Mute/unmute", "ToggleSound",
      down = function()
          local enabled = modules.client_options.getOption("enableAudio")
          modules.client_options.setOption("enableAudio", not enabled)
      end },

    -- UI --------------------------------------------------------------------
    -- uma tecla so' para as duas opcoes, como no oficial: quem manda e' o estado
    -- da primeira (nomes), e as barras seguem junto
    { "UI", "Show/hide Creature Names and Bars", "ToggleCreatureHudsVisible",
      down = function()
          local options = modules.client_options
          local show = not options.getOption("displayNames")
          options.setOption("displayNames", show)
          options.setOption("displayHealth", show)
      end },
    -- o nosso separa FPS e ping em duas opcoes; a acao deles e' uma so'
    { "UI", "Show/hide FPS / Lag indicator", "ToggleFPSLagIndicator",
      down = function()
          local options = modules.client_options
          local show = not options.getOption("showFps")
          options.setOption("showFps", show)
          options.setOption("showPing", show)
      end },
    { "UI", "Toggle Fullscreen", "ToggleFullscreen", ignoreFocus = true,
      down = function()
          local fullscreen = not g_window.isFullscreen()
          g_window.setBorderless(false)
          g_window.setFullscreen(fullscreen)
      end },
    { "UI", "Toggle Top Menu", "ToggleTopMenu" },
    { "UI", "Clear All Texts", "ClearAllTexts" },

    -- Windows ---------------------------------------------------------------
    { "Windows", "Show/hide battle list", "ToggleBattlelist" },
    { "Windows", "Show/hide VIP list", "ToggleVipWidget" },
    { "Windows", "Show/hide skills window", "ToggleSkillsWidget" },
    { "Windows", "Show/hide spell list", "ToggleSpellListWidget" },
    { "Windows", "Show/hide quest tracker", "ToggleQuestTrackerWidget",
      down = function() modules.game_questlog.toggleQuestTracker() end },
    { "Windows", "Show/hide prey window", "TogglePreyWidget",
      down = function() modules.game_prey:toggleTracker() end },
    { "Windows", "Open secondary battle list", "OpenSecondaryBattleList",
      down = function() modules.game_battle:addBattleWindow() end },
    { "Windows", "Show/hide imbuement tracker", "ImbuementTrackerWidget",
      down = function() modules.game_imbuementtracker.toggle() end },
    { "Windows", "Show/hide XP analyser", "ToggleXPAnalyserWidget",
      down = function() modules.game_analyser.toggleAnalysers("xpButton") end },
    { "Windows", "Show/hide hunting analyser", "ToggleHuntingSessionAnalyserWidget",
      down = function() modules.game_analyser.toggleAnalysers("huntingButton") end },
    { "Windows", "Show/hide loot analyser", "ToggleLootAnalyserWidget",
      down = function() modules.game_analyser.toggleAnalysers("lootButton") end },
    { "Windows", "Show/hide supply analyser", "ToggleSupplyAnalyserWidget",
      down = function() modules.game_analyser.toggleAnalysers("supplyButton") end },
    { "Windows", "Show/hide impact analyser", "ToggleImpactAnalyserWidget",
      down = function() modules.game_analyser.toggleAnalysers("impactButton") end },
    { "Windows", "Show/hide input analyser", "ToggleDamageInputAnalyserWidget",
      down = toggleAnalyser("damageButton") },
    { "Windows", "Show/hide drop tracker", "ToggleLootTrackerWidget",
      down = toggleAnalyser("dropButton") },
    { "Windows", "Show/hide party hunt analyser", "PartyHuntAnalyserWidget",
      down = toggleAnalyser("partyButton") },
    { "Windows", "Show/hide boss cooldowns", "ToggleBossCooldownsWidget",
      down = toggleAnalyser("bossButton") },
    { "Windows", "Show/hide analytics selector", "ToggleAnalyticsSelectorWidget",
      down = function() modules.game_analyser.toggle() end },
    -- os dois trackers do cyclopedia ja' chegam com callback proprio pelo
    -- Keybind.new do modulo (o keybind_compat casa os nomes pelo ACTION_ALIAS)
    { "Windows", "Show/hide bestiary tracker", "ToggleBestiaryTrackerWidget" },
    { "Windows", "Show/hide bosstiary tracker", "ToggleBosstiaryTrackerWidget" },
    -- battle list so' da party: o nosso game_battle nao filtra por party
    { "Windows", "Show/hide party list", "TogglePartyBattlelist" },

    -- Recorder Viewer ---------------------------------------------------------
    -- sem engine de gravacao/replay no nosso client (as quatro so' guardam tecla)
    { "Recorder Viewer", "Pause/Play", "PausePlayCamViewerSpeed" },
    { "Recorder Viewer", "Increase speed", "IncreaseCamViewerSpeed" },
    { "Recorder Viewer", "Decrease speed", "DecreaseCamViewerSpeed" },
    { "Recorder Viewer", "Save Clip", "SaveClip" }
}

--------------------------------------------------------------------------------
-- registro
--------------------------------------------------------------------------------

local jsonIndex = {}

local function indexEntry(category, action, entry)
    if entry.jsonName then
        jsonIndex[entry.jsonName] = { option = category, action = action, entry = entry }
    end
end

-- cria (ou devolve) a entrada do catalogo; e' por aqui que o keybind_compat
-- registra acao de modulo que nao existe na lista do RubinOT
function KeyBinds.registerAction(category, action, jsonName, opts)
    opts = opts or {}

    KeyBinds.Hotkeys[category] = KeyBinds.Hotkeys[category] or {}

    local entry = KeyBinds.Hotkeys[category][action]
    if not entry then
        entry = {
            jsonName = jsonName,
            firstKey = "",
            secondKey = ""
        }
        KeyBinds.Hotkeys[category][action] = entry
    end

    if jsonName then
        entry.jsonName = jsonName
    end

    if opts.bindKeyDown then entry.bindKeyDown = opts.bindKeyDown end
    if opts.bindKeyUp then entry.bindKeyUp = opts.bindKeyUp end
    if opts.bindKeyPress then entry.bindKeyPress = opts.bindKeyPress end
    if opts.callbacks then entry.callbacks = opts.callbacks end
    if opts.widget ~= nil then entry.widget = opts.widget end
    if opts.dontBindChatoff ~= nil then entry.dontBindChatoff = opts.dontBindChatoff end
    if opts.alone ~= nil then entry.alone = opts.alone end

    indexEntry(category, action, entry)
    return entry
end

for _, def in ipairs(CATALOG) do
    local category, action, jsonName = def[1], def[2], def[3]
    KeyBinds.registerAction(category, action, jsonName, {
        bindKeyDown = def.down and guarded(def.down, def.ignoreFocus) or nil,
        bindKeyUp = def.up and guarded(def.up, def.ignoreFocus) or nil,
        bindKeyPress = def.press and guarded(def.press, def.ignoreFocus) or nil,
        dontBindChatoff = def.dontBindChatoff
    })
end

function KeyBinds.getOptionType(_, jsonName)
    local found = jsonIndex[jsonName]
    return found and found.option or nil
end

function KeyBinds.getActionName(_, jsonName)
    local found = jsonIndex[jsonName]
    return found and found.action or nil
end

function KeyBinds.getBindFunction(_, jsonName)
    local found = jsonIndex[jsonName]
    return found and found.entry or nil
end

function KeyBinds.getEntry(category, action)
    local categoryTable = KeyBinds.Hotkeys[category]
    return categoryTable and categoryTable[action] or nil
end

function KeyBinds.getJsonName(category, action)
    local entry = KeyBinds.getEntry(category, action)
    return entry and entry.jsonName or nil
end

--------------------------------------------------------------------------------
-- ligar / desligar teclas
--------------------------------------------------------------------------------

-- quem tem callbacks (registrados por modulo nosso) manda; senao valem os
-- bindKeyDown/Up/Press do catalogo
local function eachBinding(entry, fn)
    if entry.callbacks then
        for _, callback in ipairs(entry.callbacks) do
            fn(callback.type, callback.callback, callback.alone)
        end
        return
    end

    if entry.bindKeyDown then fn(KEY_DOWN, entry.bindKeyDown, entry.alone) end
    if entry.bindKeyUp then fn(KEY_UP, entry.bindKeyUp, entry.alone) end
    if entry.bindKeyPress then fn(KEY_PRESS, entry.bindKeyPress, entry.alone) end
end

local function bindKey(entry, key)
    if not key or key == "" then
        return
    end

    eachBinding(entry, function(kind, callback, alone)
        if kind == KEY_UP then
            g_keyboard.bindKeyUp(key, callback, entry.widget, alone)
        elseif kind == KEY_PRESS then
            g_keyboard.bindKeyPress(key, callback, entry.widget)
        else
            g_keyboard.bindKeyDown(key, callback, entry.widget, alone)
        end
    end)
end

local function unbindKey(entry, key)
    if not key or key == "" then
        return
    end

    eachBinding(entry, function(kind, callback, _)
        if kind == KEY_UP then
            g_keyboard.unbindKeyUp(key, callback, entry.widget)
        elseif kind == KEY_PRESS then
            g_keyboard.unbindKeyPress(key, callback, entry.widget)
        else
            g_keyboard.unbindKeyDown(key, callback, entry.widget)
        end
    end)
end

KeyBinds.bindKey = bindKey
KeyBinds.unbindKey = unbindKey

function KeyBinds.reset()
    for _, categoryTable in pairs(KeyBinds.Hotkeys) do
        for _, entry in pairs(categoryTable) do
            if entry.bound then
                unbindKey(entry, entry.firstKey)
                unbindKey(entry, entry.secondKey)
                entry.bound = false
            end
            entry.firstKey = ""
            entry.secondKey = ""
        end
    end

    keysInUse = {}
end

-- le o hotkey set do perfil e religa tudo: e' o unico caminho que aplica teclas
-- (troca de perfil, troca de chat mode, cancelar a janela de opcoes)
function KeyBinds.setupAndReset(_, setName, chatKey)
    KeyBinds.reset()

    setName = setName or Options.currentHotkeySetName
    chatKey = chatKey or Options.getCurrentChatKey()

    local entries = Options.getHotkeyEntries(chatKey, setName)
    if not entries then
        return
    end

    for _, data in ipairs(entries) do
        local setting = data["actionsetting"]
        local jsonName = setting and setting["action"]
        local keysequence = Options.translateKeySequence(data["keysequence"])

        if jsonName and keysequence and keysequence ~= "" then
            local found = jsonIndex[jsonName]
            if found then
                local entry = found.entry

                if data.secondary == true then
                    entry.secondKey = keysequence
                else
                    entry.firstKey = keysequence
                end

                keysInUse[keysequence] = { option = found.option, action = found.action }

                local skip = entry.dontBindChatoff and chatKey == "chatOff"
                if not skip then
                    bindKey(entry, keysequence)
                    entry.bound = true
                end
            end
        end
    end
end

function KeyBinds.setup(self)
    return KeyBinds.setupAndReset(self)
end

function KeyBinds.offline()
    -- os binds vivem no gameRootPanel; nada a fazer ao sair do jogo
end

function KeyBinds.hotkeyIsUsed(_, keysequence)
    return keysInUse[keysequence] ~= nil
end

function KeyBinds.isUsedHotkey(self, keysequence)
    if KeyBinds.hotkeyIsUsed(self, keysequence) then
        return true
    end

    if modules.game_actionbar and modules.game_actionbar.isHotkeyUsed then
        if modules.game_actionbar.isHotkeyUsed(keysequence) then
            return true
        end
    end

    return false
end

function KeyBinds.getHotkeyByName(_, jsonName)
    local found = jsonIndex[jsonName]
    return found and found.entry.firstKey or nil
end

function KeyBinds.removeHotkey(_, keysequence)
    local used = keysInUse[keysequence]
    if not used then
        return
    end

    local bind = KeyBind:getKeyBind(used.option, used.action)
    if bind then
        if bind.firstKey == keysequence then
            bind:setFirstKey("")
        end
        if bind.secondKey == keysequence then
            bind:setSecondKey("")
        end
    end
end

function KeyBinds.getKeysInUse()
    return keysInUse
end

--------------------------------------------------------------------------------
-- KeyBind: a entrada vista como objeto (e' o que a janela de opcoes manipula)
--------------------------------------------------------------------------------

function KeyBind.getKeyBind(_, category, action)
    local entry = KeyBinds.getEntry(category, action)
    if not entry then
        return false
    end

    entry.option = category
    entry.action = action

    return setmetatable(entry, { __index = KeyBind })
end

function KeyBind.getKeyBindByHotkey(_, keysequence)
    local used = keysInUse[keysequence]
    if not used then
        return false
    end

    return KeyBind:getKeyBind(used.option, used.action)
end

function KeyBind.getKeyBindBySecondHotkey(_, keysequence)
    for category, categoryTable in pairs(KeyBinds.Hotkeys) do
        for action, entry in pairs(categoryTable) do
            if entry.secondKey and entry.secondKey == keysequence then
                return KeyBind:getKeyBind(category, action)
            end
        end
    end

    return false
end

function KeyBind.getbindKeyDown(self)
    return self.bindKeyDown
end

function KeyBind.getFirstKey(self)
    return self.firstKey
end

function KeyBind.getSecondKey(self)
    return self.secondKey
end

local function replaceKey(self, field, keysequence)
    keysequence = keysequence or ""

    local oldKey = self[field]
    if oldKey and oldKey ~= "" then
        if self.bound then
            unbindKey(self, oldKey)
        end
        if keysInUse[oldKey] and keysInUse[oldKey].action == self.action then
            keysInUse[oldKey] = nil
        end
    end

    self[field] = keysequence

    if keysequence ~= "" then
        keysInUse[keysequence] = { option = self.option, action = self.action }
        if self.bound then
            bindKey(self, keysequence)
        end
    end

    -- grava no perfil atual (chave primaria e secundaria sao entradas distintas)
    if self.jsonName then
        Options.updateGeneralHotkey(nil, self.jsonName, keysequence, field == "secondKey")
    end
end

function KeyBind.setFirstKey(self, keysequence)
    replaceKey(self, "firstKey", keysequence)
end

function KeyBind.setSecondKey(self, keysequence)
    replaceKey(self, "secondKey", keysequence)
end

function KeyBind.active(self, widget, repeatable)
    if widget then
        self.widget = widget
    end

    if repeatable ~= nil then
        self.repeatable = repeatable
    end

    if self.bound then
        return
    end

    self.bound = true
    bindKey(self, self.firstKey)
    bindKey(self, self.secondKey)
end

function KeyBind.deactive(self)
    if not self.bound then
        return
    end

    self.bound = false
    unbindKey(self, self.firstKey)
    unbindKey(self, self.secondKey)
end

function KeyBind.isDiagonal(self)
    return DIAGONAL_ACTIONS[self.action] == true
end
