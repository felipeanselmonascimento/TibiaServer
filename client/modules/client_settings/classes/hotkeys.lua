-- Aba General Hotkeys: a lista das acoes nomeadas com as teclas de cada uma,
-- os perfis (vocacoes) e o par Chat On / Chat Off.
--
-- A lista sai do catalogo do KeyBinds (corelib/keybinds.lua) e as teclas do
-- hotkey set do perfil, dentro do clientoptions.json.
--
-- Como na janela do RubinOT, a edicao e' bufferizada: trocar uma tecla so' mexe
-- em pendingKeys, e' o Apply/Ok que grava e o Cancel que joga fora.

Hotkeys = Hotkeys or {}

-- HotkeysLabel (options/actionsHotkeys.otui) e' a linha DESTA lista: focavel, com os
-- rotulos phantom para o clique chegar nela. O HotkeyDescriptionPanel, que estava aqui,
-- e' a linha da aba Custom -- fundo #353535 chapado, sem foco e com o texto indentado.
local ROW_STYLE = "HotkeysLabel"

-- zebra e selecao da lista, iguais as' do RubinOT
local ROW_EVEN = "#414141"
local ROW_ODD = "#484848"
local ROW_SELECTED = "#585858"

-- a categoria sai em branco e a acao em cinza, na mesma label
local CATEGORY_COLOR = "#f7f7f7"
local ACTION_COLOR = "#c0c0c0"
local ACTION_MAX_CHARS = 29

local focusedRow = nil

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

-- So' a linha selecionada fica clara e mostra os lapis. No RubinOT isto e' o
-- onHKFocusChange, pendurado no onChildFocusChange da lista.
local function focusRow(row)
    if focusedRow and not focusedRow:isDestroyed() then
        focusedRow.firstKey.actionEdit:setVisible(false)
        focusedRow.secondKey.actionEdit:setVisible(false)
        focusedRow:setBackgroundColor(focusedRow.rowColor)
    end

    focusedRow = row

    if not row then
        return
    end

    row:setBackgroundColor(ROW_SELECTED)
    row.firstKey.actionEdit:setVisible(true)
    row.secondKey.actionEdit:setVisible(true)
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

    -- connect e' de proposito: atribuir onChildFocusChange na instancia esconderia o
    -- metodo do UIScrollArea, que e' quem rola a lista ate' a linha focada. A lista
    -- sobrevive aos rebuilds (so' os filhos morrem), entao liga-se uma vez so'.
    if not list.rowFocusConnected then
        list.rowFocusConnected = true
        connect(list, { onChildFocusChange = function(_, child) focusRow(child) end })
    end

    list:destroyChildren()
    focusedRow = nil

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

    local index = 0

    for _, row in ipairs(rows) do
        local keys = keysOf(row.jsonName)

        if matchesSearch(row.category, row.action, keys) then
            index = index + 1

            local widget = g_ui.createWidget(ROW_STYLE, list)
            -- nomes proprios: 'action' colidiria com o rotulo de mesmo id do estilo
            widget.hotkeyCategory = row.category
            widget.hotkeyAction = row.action
            widget.jsonName = row.jsonName

            widget.rowColor = index % 2 == 0 and ROW_EVEN or ROW_ODD
            widget:setBackgroundColor(widget.rowColor)

            widget.action:setColoredText(string.format("{%s: , %s}{%s, %s}",
                row.category, CATEGORY_COLOR, short_text(row.action, ACTION_MAX_CHARS), ACTION_COLOR))

            widget.firstKey:setText(keys.primary)
            widget.secondKey:setText(keys.secondary)

            -- os lapis nascem escondidos no estilo: quem os mostra e' o focusRow
            widget.firstKey.actionEdit.onClick = function()
                Hotkeys.editKey(widget, "primary")
            end
            widget.secondKey.actionEdit.onClick = function()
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

-- Conflito de tecla, como no RubinOT: tomar a tecla de outra acao e' PERMITIDO --
-- o aviso diz que ela vai ser sobrescrita e o Ok continua clicavel. So' a lista de
-- teclas reservadas do client bloqueia de verdade.
local WARN_OVERWRITE = "This hotkey is already in use and will be overwritten."
local WARN_BLOCKED = "This hotkey is already in use and cannot be overwritten."

-- estado do combo digitado: nil (livre), "overwrite" ou "blocked"
local function updateConflictWarning(window, combo, category, action, jsonName)
    if Keybind.isKeyComboBlocked(combo) then
        window.used:setText(tr(WARN_BLOCKED))
        window.used:setVisible(true)
        window.buttons.ok:setEnabled(false)
        return "blocked"
    end

    local used = Keybind.isKeyComboUsed(combo, category, action,
        chatKey() == "chatOn" and CHAT_MODE.ON or CHAT_MODE.OFF, jsonName)

    window.used:setText(tr(WARN_OVERWRITE))
    window.used:setVisible(used)
    window.buttons.ok:setEnabled(true)

    return used and "overwrite" or nil
end

Hotkeys.updateConflictWarning = updateConflictWarning

-- tira a tecla de quem estiver com ela (menos da propria acao que esta' editando).
-- Vai para o MESMO buffer de pendencias, entao Apply grava e Cancel desfaz junto.
local function stealCombo(combo, selfJsonName, apply)
    if not combo or combo == "" then
        return
    end

    for _, owner in ipairs(Keybind.findKeyComboOwners(combo,
        chatKey() == "chatOn" and CHAT_MODE.ON or CHAT_MODE.OFF, currentPreset())) do
        if owner.jsonName ~= selfJsonName then
            apply(owner.jsonName, owner.secondary and "secondary" or "primary")
        end
    end
end

Hotkeys.stealCombo = stealCombo

local function onKeyEditKeyDown(_, keyCode, modifiers)
    local combo = determineKeyComboDesc(keyCode, modifiers)
    keyEditWindow.keyCombo:setText(combo)

    local target = keyEditWindow.target
    keyEditWindow.conflict = updateConflictWarning(keyEditWindow, combo,
        target.category, target.action, target.jsonName)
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
    -- linha destruida nao tem jsonName: a lista e' reconstruida a cada mudanca, e
    -- quem guardou a referencia antiga chegaria aqui com um widget morto
    if not row or row:isDestroyed() or not row.jsonName then
        return
    end

    local keys = keysOf(row.jsonName)
    local current = field == "primary" and keys.primary or keys.secondary

    keyEditWindow = g_ui.createWidget("KeyEditWindow", rootWidget)
    keyEditWindow.target = {
        category = row.hotkeyCategory,
        action = row.hotkeyAction,
        jsonName = row.jsonName,
        field = field
    }

    keyEditWindow:setText(tr("Edit %s Key for '%s: %s'",
        field == "primary" and tr("Primary") or tr("Secondary"), row.hotkeyCategory, row.hotkeyAction))
    keyEditWindow.mode:setText(tr("Mode: %s", chatKey() == "chatOn" and tr("Chat On") or tr("Chat Off")))
    keyEditWindow.keyCombo:setText(current)
    keyEditWindow.info:setText(tr("Press the key combination you want to use, then click Ok. Click Clear to remove it."))
    keyEditWindow.used:setVisible(false)

    keyEditWindow.buttons.ok.onClick = function()
        local combo = keyEditWindow.keyCombo:getText()

        -- sobrescrever = tirar de quem tinha. Sem isto as duas acoes ficariam com a
        -- mesma tecla no JSON e o rebindAll daria a vitoria a uma delas por sorteio
        stealCombo(combo, row.jsonName, setPending)

        setPending(row.jsonName, field, combo)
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
    ActionHotkey.discardPending()

    if Keybind.selectPreset(name) then
        if modules.game_actionbar and modules.game_actionbar.selectHotkeySet then
            modules.game_actionbar.selectHotkeySet(name)
        end
    end

    refreshProfileCombos()
    Hotkeys.configureGeneralHotkeys()
    -- a aba de barras mostra as teclas do MESMO perfil; se ela ja' esta' carregada,
    -- ficaria exibindo as do perfil anterior
    ActionHotkey.refreshRows()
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
