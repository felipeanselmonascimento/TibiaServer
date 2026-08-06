-- Aba General Hotkeys: a lista das acoes nomeadas com as teclas de cada uma,
-- os perfis (vocacoes) e o par Chat On / Chat Off.
--
-- A lista sai do catalogo do KeyBinds (corelib/keybinds.lua) e as teclas do
-- hotkey set do perfil, dentro do clientoptions.json.
--
-- Como na janela do RubinOT, a edicao e' bufferizada: trocar uma tecla so' mexe
-- em pendingKeys, e' o Apply/Ok que grava e o Cancel que joga fora.

Hotkeys = Hotkeys or {}

local ROW_STYLE = "HotkeyDescriptionPanel"

-- pendingKeys[perfil][jsonName] = { primary = "...", secondary = "..." }
local pendingKeys = {}
local keyEditWindow = nil
local searchFilter = ""

local function chatKey()
    local window = GameOptions:getLoadedWindow("generalHotkeys")
    if window then
        local chatOn = window:recursiveGetChildById("chatOnCheckBox")
        if chatOn then
            return chatOn:isChecked() and "chatOn" or "chatOff"
        end
    end

    return Options.getCurrentChatKey()
end

local function currentPreset()
    return Keybind.currentPreset
end

--------------------------------------------------------------------------------
-- leitura das teclas (buffer na frente do que esta' gravado)
--------------------------------------------------------------------------------

local function pendingFor(preset, jsonName)
    return pendingKeys[preset] and pendingKeys[preset][jsonName]
end

local function keysOf(jsonName)
    local preset = currentPreset()
    local pending = pendingFor(preset, jsonName)
    local key = chatKey()

    return {
        primary = (pending and pending.primary) or Options.getActionHotkey(jsonName, preset, key) or "",
        secondary = (pending and pending.secondary) or Options.getSecondaryActionHotkey(jsonName, preset, key) or ""
    }
end

local function setPending(jsonName, field, value)
    local preset = currentPreset()

    pendingKeys[preset] = pendingKeys[preset] or {}
    local entry = pendingKeys[preset][jsonName]

    if not entry then
        local key = chatKey()
        entry = {
            primary = Options.getActionHotkey(jsonName, preset, key) or "",
            secondary = Options.getSecondaryActionHotkey(jsonName, preset, key) or ""
        }
        pendingKeys[preset][jsonName] = entry
    end

    entry[field] = value or ""
end

function Hotkeys.hasPending()
    return next(pendingKeys) ~= nil
end

function Hotkeys.discardPending()
    pendingKeys = {}
end

-- chamado pelo Apply/Ok da janela
function Hotkeys.applyPending()
    local key = chatKey()
    local touchedCurrent = false

    for preset, entries in pairs(pendingKeys) do
        for jsonName, keys in pairs(entries) do
            Options.updateGeneralHotkey(key, jsonName, keys.primary, false, preset)
            Options.updateGeneralHotkey(key, jsonName, keys.secondary, true, preset)

            if preset == currentPreset() then
                touchedCurrent = true
            end
        end
    end

    pendingKeys = {}

    if not touchedCurrent then
        return
    end

    Options.saveData()

    -- religa tudo a partir do que acabou de ser gravado
    Keybind.rebindAll()
end

--------------------------------------------------------------------------------
-- lista
--------------------------------------------------------------------------------

local function matchesSearch(category, action, keys)
    if searchFilter == "" then
        return true
    end

    local needle = searchFilter:lower()
    return (category .. " " .. action):lower():find(needle, 1, true) ~= nil
        or (keys.primary or ""):lower():find(needle, 1, true) ~= nil
        or (keys.secondary or ""):lower():find(needle, 1, true) ~= nil
end

function Hotkeys.configureGeneralHotkeys()
    local window = GameOptions:getLoadedWindow("generalHotkeys")
    if not window then
        return
    end

    local list = window:recursiveGetChildById("hotkeyList")
    if not list then
        return
    end

    list:destroyChildren()

    -- ordena por categoria e depois por acao, para a lista nao dancar entre aberturas
    local rows = {}
    for category, actions in pairs(KeyBinds.Hotkeys) do
        for action, entry in pairs(actions) do
            if entry.jsonName then
                table.insert(rows, { category = category, action = action, jsonName = entry.jsonName })
            end
        end
    end

    table.sort(rows, function(a, b)
        if a.category ~= b.category then
            return a.category < b.category
        end
        return a.action < b.action
    end)

    for _, row in ipairs(rows) do
        local keys = keysOf(row.jsonName)

        if matchesSearch(row.category, row.action, keys) then
            local widget = g_ui.createWidget(ROW_STYLE, list)
            widget.category = row.category
            widget.action = row.action
            widget.jsonName = row.jsonName

            local label = widget:getChildById("action")
            label:getChildById("action"):setText(string.format("%s: %s", row.category, row.action))
            label:getChildById("item"):setVisible(false)

            widget:getChildById("firstKey"):setText(keys.primary)
            widget:getChildById("secondKey"):setText(keys.secondary)

            widget:getChildById("firstKey").actionEdit:setVisible(true)
            widget:getChildById("firstKey").actionEdit.onClick = function()
                Hotkeys.editKey(widget, "primary")
            end

            widget:getChildById("secondKey").actionEdit:setVisible(true)
            widget:getChildById("secondKey").actionEdit.onClick = function()
                Hotkeys.editKey(widget, "secondary")
            end
        end
    end
end

function Hotkeys.onSearch(widget)
    searchFilter = widget:getText() or ""
    Hotkeys.configureGeneralHotkeys()
end

function Hotkeys.clearSearch()
    local window = GameOptions:getLoadedWindow("generalHotkeys")
    if window then
        local search = window:recursiveGetChildById("searchText")
        if search then
            search:setText("")
        end
    end

    searchFilter = ""
    Hotkeys.configureGeneralHotkeys()
end

--------------------------------------------------------------------------------
-- captura de tecla
--------------------------------------------------------------------------------

local function onKeyEditKeyDown(_, keyCode, modifiers)
    local combo = determineKeyComboDesc(keyCode, modifiers)
    keyEditWindow.keyCombo:setText(combo)

    local target = keyEditWindow.target
    local used = Keybind.isKeyComboUsed(combo, target.category, target.action,
        chatKey() == "chatOn" and CHAT_MODE.ON or CHAT_MODE.OFF)

    keyEditWindow.used:setVisible(used)
    keyEditWindow.buttons.ok:setEnabled(not used)
    return true
end

local function closeKeyEdit()
    if not keyEditWindow then
        return
    end

    disconnect(keyEditWindow, { onKeyDown = onKeyEditKeyDown })
    keyEditWindow:ungrabKeyboard()
    keyEditWindow:destroy()
    keyEditWindow = nil

    openOptions()
end

-- a janela de captura aberta (usado por teste automatizado)
function Hotkeys.getEditWindow()
    return keyEditWindow
end

function Hotkeys.editKey(row, field)
    local keys = keysOf(row.jsonName)
    local current = field == "primary" and keys.primary or keys.secondary

    keyEditWindow = g_ui.createWidget("KeyEditWindow", rootWidget)
    keyEditWindow.target = { category = row.category, action = row.action, jsonName = row.jsonName, field = field }

    keyEditWindow:setText(tr("Edit %s Key for '%s: %s'",
        field == "primary" and tr("Primary") or tr("Secondary"), row.category, row.action))
    keyEditWindow.mode:setText(tr("Mode: %s", chatKey() == "chatOn" and tr("Chat On") or tr("Chat Off")))
    keyEditWindow.keyCombo:setText(current)
    keyEditWindow.info:setText(tr("Press the key combination you want to use, then click Ok. Click Clear to remove it."))
    keyEditWindow.used:setVisible(false)

    keyEditWindow.buttons.ok.onClick = function()
        setPending(row.jsonName, field, keyEditWindow.keyCombo:getText())
        closeKeyEdit()
        Hotkeys.configureGeneralHotkeys()
    end

    keyEditWindow.buttons.clear.onClick = function()
        setPending(row.jsonName, field, "")
        closeKeyEdit()
        Hotkeys.configureGeneralHotkeys()
    end

    keyEditWindow.buttons.cancel.onClick = closeKeyEdit

    connect(keyEditWindow, { onKeyDown = onKeyEditKeyDown })

    keyEditWindow:show()
    keyEditWindow:raise()
    keyEditWindow:focus()
    keyEditWindow:grabKeyboard()

    closeOptionsWindowOnly()
end

--------------------------------------------------------------------------------
-- perfis
--------------------------------------------------------------------------------

function Hotkeys.setupProfileCombo(combo)
    if not combo then
        return
    end

    combo.onOptionChange = nil
    combo:clearOptions()

    for _, preset in ipairs(Keybind.presets) do
        combo:addOption(preset)
    end

    combo:setCurrentOption(currentPreset(), true)

    combo.onOptionChange = function(widget, text)
        Hotkeys.changeProfile(text)
    end
end

local function refreshProfileCombos()
    for _, id in ipairs({ "generalHotkeys", "actionsHotkeys", "customHotkeys" }) do
        local window = GameOptions:getLoadedWindow(id)
        if window then
            Hotkeys.setupProfileCombo(window:recursiveGetChildById("profile"))
        end
    end
end

function Hotkeys.changeProfile(name)
    if not name or name == currentPreset() then
        return
    end

    -- trocar de perfil descarta edicao pendente do perfil anterior
    Hotkeys.discardPending()

    if Keybind.selectPreset(name) then
        if modules.game_actionbar and modules.game_actionbar.selectHotkeySet then
            modules.game_actionbar.selectHotkeySet(name)
        end
    end

    refreshProfileCombos()
    Hotkeys.configureGeneralHotkeys()
end

local function askName(title, initial, callback)
    local window = g_ui.createWidget("PresetNameWindow", rootWidget)
    window:setText(title)

    local edit = window:recursiveGetChildById("target")
    if edit then
        edit:setText(initial or "")
        edit:focus()
    end

    window:recursiveGetChildById("okButton").onClick = function()
        local name = edit and edit:getText() or ""
        window:destroy()
        openOptions()

        if name ~= "" then
            callback(name)
        end
    end

    window:recursiveGetChildById("cancelButton").onClick = function()
        window:destroy()
        openOptions()
    end

    closeOptionsWindowOnly()
end

function Hotkeys.createProfile()
    askName(tr("Add hotkey preset"), "", function(name)
        if Keybind.newPreset(name) then
            if modules.game_actionbar and modules.game_actionbar.createHotkeySet then
                modules.game_actionbar.createHotkeySet(name)
            end
            refreshProfileCombos()
        end
    end)
end

function Hotkeys.copyProfile()
    local source = currentPreset()
    askName(tr("Copy hotkey preset"), source .. " (2)", function(name)
        if Keybind.copyPreset(source, name) then
            if modules.game_actionbar and modules.game_actionbar.createHotkeySet then
                modules.game_actionbar.createHotkeySet(name, source)
            end
            refreshProfileCombos()
        end
    end)
end

function Hotkeys.renameProfile()
    local old = currentPreset()
    askName(tr("Rename hotkey preset"), old, function(name)
        if Keybind.renamePreset(old, name) then
            if modules.game_actionbar and modules.game_actionbar.renameHotkeySet then
                modules.game_actionbar.renameHotkeySet(old, name)
            end
            refreshProfileCombos()
            Hotkeys.configureGeneralHotkeys()
        end
    end)
end

function Hotkeys.removeProfile()
    local name = currentPreset()

    displayGeneralBox(tr("Remove hotkey preset"),
        tr("Do you want to remove the preset '%s'?", name), {
            {
                text = tr("Yes"),
                callback = function(box)
                    box:destroy()
                    if Keybind.removePreset(name) then
                        if modules.game_actionbar and modules.game_actionbar.removeHotkeySet then
                            modules.game_actionbar.removeHotkeySet(name)
                        end
                        refreshProfileCombos()
                        Hotkeys.configureGeneralHotkeys()
                    end
                end
            },
            { text = tr("No"), callback = function(box) box:destroy() end }
        })
end

--------------------------------------------------------------------------------
-- chat mode
--------------------------------------------------------------------------------

function Hotkeys.setChatMode(chatOn)
    local window = GameOptions:getLoadedWindow("generalHotkeys")
    if window then
        local on = window:recursiveGetChildById("chatOnCheckBox")
        local off = window:recursiveGetChildById("chatOffCheckBox")
        if on then on:setChecked(chatOn) end
        if off then off:setChecked(not chatOn) end
    end

    Hotkeys.configureGeneralHotkeys()
end

function Hotkeys.setup()
    local window = GameOptions:getLoadedWindow("generalHotkeys")
    if not window then
        return
    end

    Hotkeys.setupProfileCombo(window:recursiveGetChildById("profile"))

    local autoSwitch = window:recursiveGetChildById("autoSwitchHotkey")
    if autoSwitch then
        autoSwitch:setChecked(Options.getAutoSwtichPreset())
    end

    local chatOn = window:recursiveGetChildById("chatOnCheckBox")
    local chatOff = window:recursiveGetChildById("chatOffCheckBox")
    local isChatOn = Options.getCurrentChatKey() == "chatOn"
    if chatOn then chatOn:setChecked(isChatOn) end
    if chatOff then chatOff:setChecked(not isChatOn) end

    Hotkeys.configureGeneralHotkeys()
end
