-- settings.lua da build de BROWSER (fase 1, 2026-09-05).
--
-- O settings.lua do desktop e' bytecode LuaJIT do RubinOT (sem fonte; os dois
-- descompiladores do acervo falham nele) e o Lua 5.1 puro do browser nao o le.
-- Esta versao reimplementa a API que os outros modulos consomem (getOption,
-- setOption, setTempOption, resetAction, loadedWindows, toggle...) em cima das
-- classes que JA sao texto (classes/GameOptions.lua, TempOptions.lua,
-- dataset.lua, conditions.lua, custom-hotkeys.lua, actionbar-hotkeys.lua).
-- A JANELA de opcoes (settings.otui + options/*.otui) fica desligada: toggle()
-- so avisa. Quando a UI mobile entrar, ela ganha uma janela propria.
--
-- Referencia do comportamento: RubinOT-Assets/_decompiled/mods/client_settings/settings.lua
-- (saida do LJD com upvalues nao resolvidos — serviu de mapa, nao de codigo).

loadedWindows = {}
optionsWindow = nil
optionsButton = nil
HotKeys = {}
CustomHotkeys = CustomHotkeys or {}

local extras = {}
local actionsToReset = {}
local generalKeybinds = {}

local function safe(tag, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then
        g_logger.warning("[client_settings/web] " .. tag .. ": " .. tostring(err))
    end
    return ok
end

-- ------------------------------------------------------------------ opcoes --
function getOption(key)
    return GameOptions:getOption(key)
end

function getTmpOption(key)
    return TempOptions:getOption(key)
end

function setOption(key, value, _force)
    if extras[key] ~= nil then
        g_extras.set(key, value)
        g_settings.set("extras_" .. key, value)
        return
    end
    if not GameOptions:getDataSet(key) then
        g_logger.warning("[client_settings/web] setOption: opcao desconhecida " .. tostring(key))
        return
    end
    GameOptions:setOption(key, value)
end

function setTempOption(key, value)
    TempOptions:setOption(key, value)
end

function resetAction(key)
    actionsToReset[key] = true
end

function getLoadedWindows()
    return loadedWindows
end

-- ------------------------------------------------- janela (desligada no web) --
function toggle()
    g_logger.info("[client_settings/web] janela de opcoes ainda nao disponivel no browser")
end

function openOptions() toggle() end
function closeOptions() end
function toggleHotkeys() toggle() end
function toggleShortcuts() toggle() end
function toggleOption(_) toggle() end
function setup() end
function setupOkButton() end
function onApplyOptions() end
function onSelectionChange() end
function recursiveButton() end
function onClickOptionButton() end
function onClickChildOptionButton() end
function onHKFocusChange() end
function onCFocusChange() end
function updateActionWidget() end
function onChooseItemMouseRelease() return false end
function removeCustomHotkey() end
function resetHotkeys() end
function resetHotkey() end
function onTextChange() end
function onSearchHotkey() end
function clearSearch() end
function configureGeneralHotkeys() end
function getGeneralHotkeyWidget() return nil end
function autoSwitchHotkey() end
function onSetupProfile() end
function onChangeProfile() end
function onChatOnCheck() end
function onChatOffCheck() end
function setHotkeyChatMode() end
function setupProfile() end
function toggleNextPreset() end
function togglePreviousPreset() end
function onCreateProfile() end
function onCopyProfile() end
function onRenameProfile() end
function onRemoveProfile() end
function displayControlButtons() end
function onControlActiveChange() end
function onControlInactiveChange() end
function onMoveControlButton() end
function onHideControlButton() end
function onDisplayControlButton() end
function checkRotateOptions() end
function onApplyControlButtons() end
function resetControl() end
function resetControls() end
function resetInterface() end
function resetHud() end
function resetGraphics() end
function resetGameWindow() end
function resetEffects() end
function resetConsole() end
function resetActionBars() end
function onHungryChange(...)
    if ConditionsHUD and ConditionsHUD.notifierHungryChange then safe("onHungryChange", ConditionsHUD.notifierHungryChange, ConditionsHUD, ...) end
end
function onRestingAreaState(...)
    if ConditionsHUD and ConditionsHUD.notifierRestingAreaState then safe("onRestingAreaState", ConditionsHUD.notifierRestingAreaState, ConditionsHUD, ...) end
end
function Import() end
function harmonyArcSide(_) end
function handleTmpActionBarShow() end
function removeGeneralUsedHotkey() return false end

function hotkeyIsUsed(_)
    return false
end

function repairButton(_)
    -- no desktop apaga config.otml/settings/ e reinicia; no browser nao faz sentido
end

function takeScreenshot()
    -- ScreenShot.lua so tem o onScreenShot (pos-captura); a captura e do engine
end

function onScreenShot(...)
    if ScreenShot and ScreenShot.onScreenShot then
        safe("onScreenShot", ScreenShot.onScreenShot, ScreenShot, ...)
    end
end

-- os 4 toggles de display (nomes/barras) do atalho de teclado do desktop
local displayMode = 0
function toggleDisplays()
    local map = m_interface and m_interface.getMapPanel and m_interface.getMapPanel()
    if not map then return end
    displayMode = (displayMode + 1) % 4
    local names, bars = true, true
    if displayMode == 1 then bars = false
    elseif displayMode == 2 then names = false
    elseif displayMode == 3 then names, bars = false, false end
    map:setDrawNames(names)
    map:setDrawHealthBars(bars)
    map:setDrawManaBar(bars)
    map:setDrawOwnName(names)
end

-- ------------------------------------------------------------- ciclo de vida --
local function onStatesChange(...)
    if ConditionsHUD and ConditionsHUD.notifierStatesChange then safe("onStatesChange", ConditionsHUD.notifierStatesChange, ConditionsHUD, ...) end
end
local function onTaintsChange(...)
    if ConditionsHUD and ConditionsHUD.notifierTaintsChange then safe("onTaintsChange", ConditionsHUD.notifierTaintsChange, ConditionsHUD, ...) end
end
local function onSkullChange(...)
    if ConditionsHUD and ConditionsHUD.notifierSkullChange then safe("onSkullChange", ConditionsHUD.notifierSkullChange, ConditionsHUD, ...) end
end
local function onEmblemChange(...)
    if ConditionsHUD and ConditionsHUD.notifierEmblemChange then safe("onEmblemChange", ConditionsHUD.notifierEmblemChange, ConditionsHUD, ...) end
end

function online()
    actionsToReset = {}
    safe("setSmooth", function() g_app.setSmooth(GameOptions:getOption("antialiasing") == 2) end)
    if KeyBinds and KeyBinds.setupAndReset and Options then
        safe("KeyBinds:setupAndReset", function()
            KeyBinds:setupAndReset(Options.currentHotkeySetName, Options.isChatOnEnabled and "chatOn" or "chatOff")
        end)
    end
    if ActionHotkey and ActionHotkey.configureActionBarHotkeys then
        safe("configureActionBarHotkeys", ActionHotkey.configureActionBarHotkeys)
    end
    if ConditionsHUD and ConditionsHUD.onGameStart then
        safe("ConditionsHUD:onGameStart", ConditionsHUD.onGameStart, ConditionsHUD)
    end
end

function offline()
    if ConditionsHUD and ConditionsHUD.onGameEnd then
        safe("ConditionsHUD:onGameEnd", ConditionsHUD.onGameEnd, ConditionsHUD)
    end
end

function init()
    g_logger.info("Client Build: " .. tostring(CLIENT_VERSION) .. " (web settings)")

    for _, name in ipairs(g_extras.getAll()) do
        extras[name] = g_extras.get(name)
        g_settings.setDefault("extras_" .. name, extras[name])
    end

    GameOptions:setLoadedWindow(loadedWindows)
    -- CustomHotkeys.createList (classes/custom-hotkeys.lua) reconstroi a lista da
    -- janela de Custom Hotkeys e e' chamado pelo game_actionbar.switchChatMode a cada
    -- Chat On/Off. Sem a janela ele estourava em `loadedWindows.customHotkeys` e o
    -- erro abortava o toggleChat do console ANTES do enableWSAD: o botao dizia
    -- "Chat Off" e o W/A/S/D continuava morto. Sem janela nao ha' lista a montar.
    if CustomHotkeys and CustomHotkeys.createList then
        local createList = CustomHotkeys.createList
        CustomHotkeys.createList = function(...)
            if not loadedWindows.customHotkeys then
                return
            end
            return createList(...)
        end
    end
    -- varios `apply` do dataset.lua atualizam labels da janela de opcoes
    -- (GameOptions:getLoadedWindow("effects"):recursiveGetChildById(...)) e falham sem
    -- janela — por isso o loop abaixo aplica cada opcao em pcall proprio. (Um widget-nulo
    -- como getLoadedWindow foi tentado e quebra o ConditionsHUD:configure, que passa o
    -- retorno a bindings C++.)
    GameOptions:setupStart()
    -- como o setup() do original: so' depois de TODOS os modulos carregarem, porque os
    -- `apply` do dataset.lua tocam game_actionbar, game_interface etc. Cada opcao em
    -- pcall proprio: uma que falhe nao pode abortar as demais (o loadSettings da classe
    -- e' um loop unico).
    addEvent(function()
        if not g_settings.exists("arcsDefaultApplied") then
            g_settings.set("showHealthManaCircle", true)
            g_settings.set("sizeBox", 1)
            g_settings.set("distanceArc", 10)
            g_settings.set("opacityArc", 100)
            g_settings.set("arcsDefaultApplied", true)
        end
        for key, opt in pairs(GameOptions:getOptions()) do
            local value = opt.value
            if g_settings.exists(key) then
                if type(opt.value) == "boolean" then value = g_settings.getBoolean(key)
                elseif type(opt.value) == "number" then value = g_settings.getNumber(key)
                elseif type(opt.value) == "string" then value = g_settings.getString(key) end
            end
            safe("loadSettings[" .. key .. "]", GameOptions.setOption, GameOptions, key, value)
        end
        if GameOptions:getDataSet("classicControl") and GameOptions:getOption("classicControl") == 0 then
            GameOptions:setOption("classicControl", 1)
        end
        g_logger.info("[client_settings/web] opcoes locais aplicadas")
    end)

    if ConditionsHUD and ConditionsHUD.configure then
        safe("ConditionsHUD:configure", ConditionsHUD.configure, ConditionsHUD)
    end

    connect(g_game, { onGameStart = online, onGameEnd = offline, onRestingAreaState = onRestingAreaState })
    connect(LocalPlayer, { onTakeScreenshot = onScreenShot, onStatesChange = onStatesChange,
                           onTaintsChange = onTaintsChange, onSkullChange = onSkullChange })
    connect(Creature, { onEmblemChange = onEmblemChange })
end

function terminate()
    if ConditionsHUD and ConditionsHUD.save then safe("ConditionsHUD:save", ConditionsHUD.save, ConditionsHUD) end
    disconnect(g_game, { onGameStart = online, onGameEnd = offline, onRestingAreaState = onRestingAreaState })
    disconnect(LocalPlayer, { onTakeScreenshot = onScreenShot, onStatesChange = onStatesChange,
                              onTaintsChange = onTaintsChange, onSkullChange = onSkullChange })
    disconnect(Creature, { onEmblemChange = onEmblemChange })
    loadedWindows = {}
end
