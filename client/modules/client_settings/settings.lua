-- A janela de opcoes (porte da do RubinOT).
--
-- Escrita do zero: o settings.lua deles so' existe numa decompilacao que nao roda.
-- O fluxo abaixo e' o mesmo, reconstruido a partir dela e do que os .otui esperam.
--
-- Como funciona o vinculo controle -> opcao: o *id do widget e' a chave da opcao*.
-- Nenhum codigo aqui liga handler em controle nenhum -- os estilos SettingsCheckBox
-- e SettingsHorizontalScrollBar (settings.otui) chamam setTempOption(self:getId()).
--
-- E o Ok/Apply/Cancel: mexer num controle so' escreve no TempOptions (previa);
-- Apply empurra tudo para o GameOptions; Cancel joga fora e o RollbackConfig
-- desfaz o que a previa ja' tinha mexido no jogo.

-- {id, style, parent?, children?}
--   id      -> options/<id>.otui, id do botao e a arte /images/optionstab/<id>
--   style   -> nome do estilo raiz dentro daquele .otui
--   parent  -> e' sub-aba (nao ganha botao no menu)
--   children-> categoria que abre em sub-abas
local TABS = {
    { id = "controls", style = "ControlsWindow", children = { "generalHotkeys", "actionsHotkeys", "customHotkeys" } },
    { id = "generalHotkeys", style = "HotkeysWindow", parent = "controls" },
    { id = "actionsHotkeys", style = "HotkeysWindow", parent = "controls" },
    { id = "customHotkeys", style = "HotkeysWindow", parent = "controls" },

    { id = "interface", style = "InterfaceWindow", children = { "hud", "console", "gameWindow", "actionsBars", "controlButtons" } },
    { id = "hud", style = "HudWindow", parent = "interface" },
    { id = "console", style = "ConsoleWindow", parent = "interface" },
    { id = "gameWindow", style = "GameWindow", parent = "interface" },
    { id = "actionsBars", style = "ActionsWindow", parent = "interface" },
    { id = "controlButtons", style = "ControlsButtonsWindow", parent = "interface" },

    { id = "graphics", style = "GraphicsWindow", children = { "effects" } },
    { id = "effects", style = "EffectsWindow", parent = "graphics" },

    { id = "sound", style = "SoundWindow" },

    { id = "misc", style = "MiscWindow", children = { "gameplay", "screenshot" } },
    { id = "gameplay", style = "GameplayWindow", parent = "misc" },
    { id = "screenshot", style = "ScreenshotWindow", parent = "misc" }
}

local EXTRA_STYLES = {
    "styles/hotkey", "styles/assingobjectwindow", "styles/assingtextwindow",
    "styles/spell", "styles/text", "styles/object", "styles/keyedit",
    "options/hotkeyPreset"
}

local SUBTAB_HEIGHT = 20

optionsWindow = nil
loadedWindows = {}
buttons = {}

local selectedButton = nil
local selectedWindow = nil
local optionsButton = nil
local logoutButton = nil
local mainButton = nil

-- global: o apply de enableAudio troca o icone deste botao
audioButton = nil
local dynamicTabs = {}
local tabById = {}
local firstOpen = true

--------------------------------------------------------------------------------
-- opcoes (as tres pontes que os .otui usam)
--------------------------------------------------------------------------------

function setOption(key, value, force)
    GameOptions:setOption(key, value, force)
end

function getOption(key)
    return GameOptions:getOption(key)
end

function setTempOption(key, value)
    TempOptions:setOption(key, value)
end

function getTmpOption(key)
    local value = TempOptions:getOption(key)
    if value ~= nil then
        return value
    end

    return GameOptions:getOption(key)
end

function toggleOption(key)
    setOption(key, not getOption(key))
end

-- O combo de loot da aba Controls so' vale no Classic Controls: o game_interface
-- so' consulta lootControlMode dentro daquele ramo. Chamado pelo combo do preset
-- (troca na mao) e pelo updateWidget de mouseControlMode (Apply/Cancel/Reset).
function updateLootControlState(parent, mode)
    if not parent then
        return
    end

    local combo = parent:recursiveGetChildById("lootControlMode")
    if combo then
        combo:setEnabled(mode == 1)
    end
end

--------------------------------------------------------------------------------
-- navegacao
--------------------------------------------------------------------------------

local function collapse(button)
    if not button then
        return
    end

    button.button:setOn(false)
    button.extraButton:destroyChildren()
    button.extraButton:setHeight(0)
    button.extraButton:setVisible(false)
    button:setHeight(22)
end

local function showWindow(id)
    local window = loadedWindows[id]
    if not window then
        return false
    end

    if selectedWindow and selectedWindow ~= window then
        selectedWindow:hide()
    end

    selectedWindow = window
    window:show()

    if id == "generalHotkeys" then
        Hotkeys.setup()
    elseif id == "actionsHotkeys" then
        ActionHotkey.setup()
    elseif id == "customHotkeys" then
        CustomHotkeys.setup()
    elseif id == "controlButtons" then
        -- o motor esta' no game_mainpanel; ele preenche as duas listas desta aba
        if modules.game_mainpanel and modules.game_mainpanel.initControlButtons then
            modules.game_mainpanel.initControlButtons()
        end
    elseif id == "hud" then
        -- a lista de condicoes e' montada pelo ConditionsHUD (game_healthcircle);
        -- no boot ele tenta com retry, mas se a aba abre antes de tudo carregar a
        -- lista fica vazia -- remontar aqui e' o que garante que ela sempre aparece
        if ConditionsHUD and ConditionsHUD.setupHudList then
            ConditionsHUD.setupHudList()
        end
    end

    RollbackConfig:registerWindow(id)
    return true
end

function onClickChildOptionButton(childButton)
    local parentButton = childButton:getParent():getParent()

    for _, other in pairs(parentButton.extraButton:getChildren()) do
        other.button:setOn(other == childButton)
    end

    showWindow(childButton:getId())
end

-- abre a categoria e, quando ela tem filhas, desenha os sub-botoes por baixo
function onClickOptionButton(button, subId)
    if not button then
        return
    end

    local id = button:getId()

    if selectedButton and selectedButton ~= button then
        collapse(selectedButton)
    end

    selectedButton = button
    button.button:setOn(true)

    showWindow(id)

    local tab = tabById[id]
    local children = {}

    if tab and tab.children then
        for _, childId in ipairs(tab.children) do
            table.insert(children, { id = childId, text = nil })
        end
    end

    for _, dynamic in ipairs(dynamicTabs[id] or {}) do
        table.insert(children, dynamic)
    end

    if #children == 0 then
        return
    end

    button.extraButton:destroyChildren()
    button.extraButton:setVisible(true)
    button.extraButton:setHeight(SUBTAB_HEIGHT * #children)
    button:setHeight(22 + SUBTAB_HEIGHT * #children)

    for _, child in ipairs(children) do
        local childButton = g_ui.createWidget("NOptionButton", button.extraButton)
        childButton:setId(child.id)

        if child.text then
            childButton.button:setText(child.text)
        else
            childButton.button:setImageSource("/modules/client_settings/images/optionstab/" .. child.id)
        end

        childButton.button.onClick = function()
            onClickChildOptionButton(childButton)
            if child.callback then
                child.callback()
            end
        end
    end

    if subId then
        for _, childButton in pairs(button.extraButton:getChildren()) do
            if childButton:getId() == subId then
                scheduleEvent(function() onClickChildOptionButton(childButton) end, 100)
                break
            end
        end
    end
end

function openCategory(categoryId, subText)
    openOptions()

    local button = buttons[categoryId]
    if not button then
        return false
    end

    local subId = nil
    if subText then
        for _, dynamic in ipairs(dynamicTabs[categoryId] or {}) do
            if dynamic.text == subText then
                subId = dynamic.id
                break
            end
        end
        subId = subId or subText
    end

    onClickOptionButton(button, subId)
    return true
end

--------------------------------------------------------------------------------
-- abrir / aplicar / fechar
--------------------------------------------------------------------------------

function openOptions()
    if not optionsWindow then
        return
    end

    optionsWindow:show()
    optionsWindow:raise()
    optionsWindow:focus()

    RollbackConfig:startRecording()

    if firstOpen then
        firstOpen = false
        onClickOptionButton(buttons.controls)
    elseif selectedButton then
        RollbackConfig:registerWindow(selectedButton:getId())
    end

    if optionsButton then
        optionsButton:setOn(true)
    end
    if mainButton then
        mainButton:setOn(true)
    end
end

-- some com a janela sem cancelar nada: usado quando um dialogo abre por cima
function closeOptionsWindowOnly()
    if optionsWindow then
        optionsWindow:hide()
    end
end

function closeOptions()
    if not optionsWindow then
        return
    end

    -- Cancel: descarta o buffer e desfaz o que a previa ja' mexeu
    TempOptions:resetAllOptions()
    Hotkeys.discardPending()
    ActionHotkey.discardPending()
    RollbackConfig:apply()
    RollbackConfig:reset()

    optionsWindow:hide()

    if optionsButton then
        optionsButton:setOn(false)
    end
    if mainButton then
        mainButton:setOn(false)
    end
end

function onApplyOptions()
    TempOptions:applyOptions()
    Hotkeys.applyPending()
    ActionHotkey.applyPending()
    RollbackConfig:reset()
    RollbackConfig:startRecording()

    if selectedButton then
        RollbackConfig:registerWindow(selectedButton:getId())
    end

    g_settings.save()
end

function setupOkButton()
    onApplyOptions()
    RollbackConfig:reset()

    optionsWindow:hide()

    if optionsButton then
        optionsButton:setOn(false)
    end
    if mainButton then
        mainButton:setOn(false)
    end
end

function toggle()
    if not optionsWindow then
        return
    end

    if optionsWindow:isVisible() then
        closeOptions()
    else
        openOptions()
    end
end

function repairButton()
    displayGeneralBox(tr("Repair"), tr(
        "Importing the settings of the official client is not available in this client yet."),
        { { text = tr("Ok"), callback = function(box) box:destroy() end } })
end

--------------------------------------------------------------------------------
-- botao Reset de cada aba: devolve as opcoes daquela aba ao valor de fabrica
--------------------------------------------------------------------------------

local function resetWindow(id)
    local window = loadedWindows[id]
    if not window then
        return
    end

    for _, child in pairs(window:recursiveGetChildren()) do
        local key = child:getId()
        if key and GameOptions:getDataSet(key) then
            local default = GameOptions:getDefault(key)
            if default ~= nil then
                TempOptions:resetOption(key)
                GameOptions:setOption(key, default)
            end
        end
    end

    g_settings.save()
end

function resetControls() resetWindow("controls") end
function resetInterface() resetWindow("interface") end
function resetHud() resetWindow("hud") end
function resetConsole() resetWindow("console") end
function resetGameWindow() resetWindow("gameWindow") end
function resetActionBars() resetWindow("actionsBars") end
-- a disposicao dos botoes nao e' opcao do dataset (mora no g_settings), entao o
-- resetWindow generico nao a alcanca: quem devolve ao padrao e' o game_mainpanel
function resetControl()
    resetWindow("controlButtons")
    if modules.game_mainpanel and modules.game_mainpanel.resetButtonConfig then
        modules.game_mainpanel.resetButtonConfig()
    end
end
function resetGraphics() resetWindow("graphics") end
function resetEffects() resetWindow("effects") end
function resetGameplay() resetWindow("gameplay") end
function resetSound() resetWindow("sound") end
function resetScreenshotOptions() resetWindow("screenshot") end

--------------------------------------------------------------------------------
-- ainda nao implementados: as abas ja' existem e chamam estas funcoes, mas o
-- conteudo delas vem nos marcos seguintes (hotkeys, control buttons, screenshot)
--------------------------------------------------------------------------------

local function pending(name)
    return function()
        g_logger.debug("[client_settings] " .. name .. " ainda nao foi portado")
    end
end

-- hotkeys: a aba General Hotkeys ja' e' de verdade (classes/hotkeys.lua)
function onSetupProfile(combo) Hotkeys.setupProfileCombo(combo) end
function onChangeProfile(name) Hotkeys.changeProfile(name) end
function onCreateProfile() Hotkeys.createProfile() end
function onCopyProfile() Hotkeys.copyProfile() end
function onRenameProfile() Hotkeys.renameProfile() end
function onRemoveProfile() Hotkeys.removeProfile() end
-- Chat On/Off nao e' opcao gravada: e' qual dos dois conjuntos de teclas a janela
-- esta' editando. Vale para as tres abas de hotkey, entao as duas listas seguem
-- juntas -- cada uma ignora a chamada se a aba dela nao estiver carregada.
function onChatOnCheck()
    Hotkeys.setChatMode(true)
    ActionHotkey.setChatMode(true)
end

function onChatOffCheck()
    Hotkeys.setChatMode(false)
    ActionHotkey.setChatMode(false)
end
-- a mesma busca serve as duas abas; o segundo parametro diz qual e'
function onSearchHotkey(widget, tab)
    if tab == "customHotkeys" then
        CustomHotkeys.onSearch(widget)
    else
        Hotkeys.onSearch(widget)
    end
end

function clearSearch(tab)
    if tab == "customHotkeys" then
        CustomHotkeys.clearSearch()
    elseif tab == "actionHotkeys" then
        ActionHotkey.clearSearch()
    else
        Hotkeys.clearSearch()
    end
end
function resetHotkey() CustomHotkeys.reset() end
onTextChange = pending("onTextChange")
onCFocusChange = pending("onCFocusChange")
resetAction = pending("resetAction")

-- Control Buttons: a tela e' desta aba, mas o motor (config, ordem, visibilidade)
-- continua no game_mainpanel, que e' quem tem os botoes. Antes ele injetava um
-- painel proprio na janela velha; agora so' preenche as listas daqui.
local function mainpanel()
    return modules.game_mainpanel
end

function onMoveControlButton(direction)
    local mod = mainpanel()
    if not mod then
        return
    end

    if direction < 0 then
        mod.moveButtonUp()
    else
        mod.moveButtonDown()
    end
end

function onHideControlButton()
    local mod = mainpanel()
    if mod then
        mod.moveToAvailable()
    end
end

function onDisplayControlButton()
    local mod = mainpanel()
    if mod then
        mod.moveToDisplayed()
    end
end

-- screenshot: o .otui chama com dois-pontos (modules.client_settings:openScreenshotFolder()),
-- entao o primeiro argumento e' o proprio modulo -- por isso a funcao ignora argumento
function openScreenshotFolder() ScreenShot.openFolder() end

-- HUD: por qual metade do arco a harmonia do monge aparece. Fica inerte -- a arte
-- dos slots so' existe do lado esquerdo e nao temos bind para espelhar imagem.
function harmonyArcSide() end

-- classes que ainda nao foram portadas (as abas so' as tocam quando abertas).
-- NAO stubar classe ja' portada aqui: o .otmod carrega classes/* ANTES de settings,
-- entao o stub sobrescreve a tabela real e todo metodo vira no-op silencioso -- o
-- clique chega no botao, a chamada roda, nao da erro e nao faz nada.
Import13 = setmetatable({}, { __index = function() return function() end end })

--------------------------------------------------------------------------------
-- API para os modulos de fora (via client_options)
--------------------------------------------------------------------------------

function getWindow(id)
    return loadedWindows[id]
end

function getContentPanel()
    return optionsWindow and optionsWindow.option or nil
end

function getPanelName(panel)
    for id, window in pairs(loadedWindows) do
        if window == panel then
            return id
        end
    end
end

-- painel que um modulo de fora carregou com g_ui.loadUI(..., getContentPanel())
function addDynamicTab(categoryId, text, panel, callback)
    if not panel then
        return
    end

    local id = "dynamic_" .. categoryId .. "_" .. text:gsub("%W", "")

    panel:setId(id)
    panel:hide()
    loadedWindows[id] = panel

    dynamicTabs[categoryId] = dynamicTabs[categoryId] or {}
    for _, existing in ipairs(dynamicTabs[categoryId]) do
        if existing.id == id then
            return
        end
    end

    table.insert(dynamicTabs[categoryId], { id = id, text = text, callback = callback })

    -- a categoria ja' esta' aberta: redesenha para o botao novo aparecer
    if selectedButton and selectedButton:getId() == categoryId then
        onClickOptionButton(selectedButton)
    end
end

function removeDynamicTab(categoryId, text)
    local list = dynamicTabs[categoryId]
    if not list then
        return
    end

    for index, entry in ipairs(list) do
        if entry.text == text then
            loadedWindows[entry.id] = nil
            table.remove(list, index)
            break
        end
    end

    if selectedButton and selectedButton:getId() == categoryId then
        onClickOptionButton(selectedButton)
    end
end

function setupMainButton()
    if mainButton or not modules.game_mainpanel then
        return
    end

    mainButton = modules.game_mainpanel.addSpecialToggleButton("optionsMainButton", tr("Options"),
        "/images/options/button_options", toggle, false, 1)
end

--------------------------------------------------------------------------------
-- ciclo de vida
--------------------------------------------------------------------------------

-- reaplica tudo que esta' em g_settings depois que os modulos de jogo existem
local function setup()
    GameOptions:loadSettings()
    TempOptions:resetAllOptions()
end

function init()
    optionsWindow = g_ui.displayUI("settings")
    optionsWindow:hide()

    -- importStyle e createWidget INTERCALADOS de proposito: tres abas de hotkey
    -- definem o mesmo estilo HotkeysWindow, e cada uma sobrescreve a anterior.
    for _, tab in ipairs(TABS) do
        tabById[tab.id] = tab

        g_ui.importStyle("options/" .. tab.id)

        local window = g_ui.createWidget(tab.style, optionsWindow.option)
        window:setId(tab.id)
        window:hide()

        loadedWindows[tab.id] = window
    end

    GameOptions:setLoadedWindow(loadedWindows)
    GameOptions:setupStart()

    for _, style in ipairs(EXTRA_STYLES) do
        g_ui.importStyle(style)
    end

    for _, tab in ipairs(TABS) do
        if not tab.parent then
            local button = g_ui.createWidget("OptionButton", optionsWindow.options)
            button:setId(tab.id)
            button.button:setImageSource("/modules/client_settings/images/optionstab/" .. tab.id)
            buttons[tab.id] = button
        end
    end

    -- os tres botoes do canto superior direito (o de audio e o de sair vinham da
    -- janela antiga; a janela mudou, eles continuam)
    audioButton = modules.client_topmenu.addTopRightToggleButton("audioButton", tr("Audio"),
        "/images/topbuttons/button_mute_up", function() toggleOption("enableAudio") end)

    optionsButton = modules.client_topmenu.addTopRightToggleButton("optionsButton", tr("Options"),
        "/images/topbuttons/button_options", toggle)

    logoutButton = modules.client_topmenu.addTopRightToggleButton("logoutButton", tr("Exit"),
        "/images/topbuttons/logout", function()
            if modules.game_interface then
                modules.game_interface.tryLogout(false)
            end
        end)

    -- o print automatico ouve o LocalPlayer, nao a janela: tem que estar ligado
    -- mesmo com a aba Screenshot nunca aberta
    ScreenShot.setup()

    addEvent(setup)
end

function terminate()
    ScreenShot.terminate()

    for _, button in ipairs({ optionsButton, audioButton, logoutButton }) do
        button:destroy()
    end
    optionsButton, audioButton, logoutButton = nil, nil, nil

    if mainButton then
        mainButton:destroy()
        mainButton = nil
    end

    for _, window in pairs(loadedWindows) do
        window:destroy()
    end
    loadedWindows = {}

    if optionsWindow then
        optionsWindow:destroy()
        optionsWindow = nil
    end

    buttons = {}
    dynamicTabs = {}
    selectedButton = nil
    selectedWindow = nil
end
