-- Aba Action Bar Hotkeys: a tecla de cada botao das barras de acao.
--
-- Sao 9 barras (1-3 Bottom, 4-6 Left, 7-9 Right) x 50 botoes = 450 linhas. Por
-- isso a lista e' VIRTUALIZADA, como a do RubinOT: existem so' 14 widgets de
-- linha e a barra de rolagem apenas troca qual fatia do modelo cada um mostra.
-- Criar 450 linhas de verdade seria ~2.700 widgets a cada abertura da aba.
--
-- A tecla vai para o mesmo lugar das outras: o hotkey set do perfil, dentro do
-- clientoptions.json. O nome da acao e' "TriggerActionButton_<n>.<i>" porque e'
-- exatamente o que a engine le em game_actionbar/logics/ActionButtonLogic.lua
-- (setupHotkeyButton) -- e' o que faz esta aba nascer funcional em vez de inerte.
--
-- Edicao bufferizada igual a' aba General: mexer numa tecla so' escreve em
-- pendingKeys; o Apply/Ok grava e o Cancel joga fora.

ActionHotkey = ActionHotkey or {}

local ROW_STYLE = "HotkeysLabel"

local ROW_EVEN = "#414141"
local ROW_ODD = "#484848"
local ROW_SELECTED = "#585858"

local BAR_COLOR = "#f7f7f7"
local BUTTON_COLOR = "#c0c0c0"

local BARS = 9
local SLOTS = 50
local VISIBLE_ROWS = 14

-- a engine do game_actionbar monta a chave assim; mudar aqui desliga a aba
local ACTION_PREFIX = "TriggerActionButton_"

-- model[i] = { id = "1.1", barN, barDesc, slot, jsonName, label }
local model = {}
local filtered = nil
local searchFilter = ""

-- indice NO MODELO da linha selecionada (sobrevive a rolagem, ao contrario do widget)
local selectedIndex = nil

-- pendingKeys[perfil][jsonName] = { primary = "...", secondary = "..." }
local pendingKeys = {}
local keyEditWindow = nil

local function window()
    return GameOptions:getLoadedWindow("actionsHotkeys")
end

local function chatKey()
    local w = window()
    if w then
        local chatOn = w:recursiveGetChildById("chatOnCheckBox")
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
-- modelo
--------------------------------------------------------------------------------

local function barDescOf(n)
    if n < 4 then
        return "Bottom"
    elseif n < 7 then
        return "Left"
    end
    return "Right"
end

local function buildModel()
    model = {}

    for n = 1, BARS do
        local desc = barDescOf(n)
        for i = 1, SLOTS do
            local id = n .. "." .. i
            model[#model + 1] = {
                id = id,
                barN = n,
                barDesc = desc,
                slot = i,
                jsonName = ACTION_PREFIX .. id,
                -- o RubinOT zera a esquerda do numero do botao: "1.01".."1.50"
                label = desc .. " Action Bar: Action Button " .. n .. "." ..
                    (i < 10 and ("0" .. i) or tostring(i))
            }
        end
    end
end

local function rows()
    return filtered or model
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

function ActionHotkey.hasPending()
    return next(pendingKeys) ~= nil
end

function ActionHotkey.discardPending()
    pendingKeys = {}
end

-- chamado pelo Apply/Ok da janela
function ActionHotkey.applyPending()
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
    Keybind.rebindAll()

    -- A engine guarda as teclas num cache proprio e so' o reconstroi quando o chat
    -- mode muda; sem invalidar, o botao continuaria respondendo a' tecla velha.
    -- E' a mesma sequencia que o game_actionbar usa ao trocar de hotkey set:
    -- clearHotkeyCache() e depois setupActionBar() em cada barra.
    local actionbar = modules.game_actionbar
    if not actionbar or not g_game.isOnline() then
        return
    end

    if actionbar.clearHotkeyCache then
        actionbar.clearHotkeyCache()
    end

    if actionbar.setupActionBar then
        for n = 1, BARS do
            actionbar.setupActionBar(n)
        end
    end
end

--------------------------------------------------------------------------------
-- lista virtualizada
--------------------------------------------------------------------------------

local function scrollBar()
    local w = window()
    return w and w:recursiveGetChildById("hotkeyListScrollBar") or nil
end

local function listWidget()
    local w = window()
    return w and w:recursiveGetChildById("hotkeyList") or nil
end

local function offset()
    local bar = scrollBar()
    return bar and bar:getValue() or 0
end

-- pinta um widget de linha com o item do modelo daquele indice
local function bindRow(widget, index)
    local item = rows()[index]

    widget.modelIndex = index
    widget:setVisible(item ~= nil)

    if not item then
        return
    end

    local keys = keysOf(item.jsonName)

    widget.jsonName = item.jsonName
    widget.hotkeyLabel = item.label

    widget.rowColor = index % 2 == 0 and ROW_EVEN or ROW_ODD
    widget:setBackgroundColor(index == selectedIndex and ROW_SELECTED or widget.rowColor)

    widget.action:setColoredText(string.format("{%s Action Bar: , %s}{Action Button %s.%s, %s}",
        item.barDesc, BAR_COLOR, item.barN,
        item.slot < 10 and ("0" .. item.slot) or tostring(item.slot), BUTTON_COLOR))

    widget.firstKey:setText(keys.primary)
    widget.secondKey:setText(keys.secondary)

    local selected = index == selectedIndex
    widget.firstKey.actionEdit:setVisible(selected)
    widget.secondKey.actionEdit:setVisible(selected)
end

-- repinta as 14 linhas a partir da posicao atual da barra
local function refreshRows()
    local list = listWidget()
    if not list then
        return
    end

    local base = offset()
    for i, widget in ipairs(list:getChildren()) do
        bindRow(widget, base + i)
    end
end

ActionHotkey.refreshRows = refreshRows

local function updateScrollRange()
    local bar = scrollBar()
    if not bar then
        return
    end

    local total = #rows()
    local max = math.max(0, total - VISIBLE_ROWS)

    bar:setMinimum(0)
    bar:setMaximum(max)

    if bar:getValue() > max then
        bar:setValue(max)
    end
end

function ActionHotkey.configureActionBarHotkeys()
    local w = window()
    if not w then
        return
    end

    local list = listWidget()
    if not list then
        return
    end

    if #model == 0 then
        buildModel()
    end

    -- as 14 linhas sao criadas UMA vez e reaproveitadas para sempre
    if list:getChildCount() == 0 then
        for _ = 1, VISIBLE_ROWS do
            local row = g_ui.createWidget(ROW_STYLE, list)

            row.onFocusChange = function(widget, focused)
                if focused then
                    ActionHotkey.selectRow(widget)
                end
            end

            row.firstKey.actionEdit.onClick = function()
                ActionHotkey.editKey(row, "primary")
            end
            row.secondKey.actionEdit.onClick = function()
                ActionHotkey.editKey(row, "secondary")
            end
        end
    end

    local bar = scrollBar()
    if bar and not bar.rowScrollConnected then
        bar.rowScrollConnected = true
        bar.onValueChange = function()
            refreshRows()
        end
    end

    updateScrollRange()
    refreshRows()
end

function ActionHotkey.selectRow(widget)
    if not widget or not widget.modelIndex then
        return
    end

    selectedIndex = widget.modelIndex
    refreshRows()
end

--------------------------------------------------------------------------------
-- busca
--------------------------------------------------------------------------------

local function matchesSearch(item, keys)
    local needle = searchFilter:lower()

    return item.label:lower():find(needle, 1, true) ~= nil
        or (keys.primary or ""):lower():find(needle, 1, true) ~= nil
        or (keys.secondary or ""):lower():find(needle, 1, true) ~= nil
end

function ActionHotkey.onSearch(widget)
    searchFilter = widget and widget:getText() or ""

    if #model == 0 then
        buildModel()
    end

    if searchFilter == "" then
        filtered = nil
    else
        filtered = {}
        for _, item in ipairs(model) do
            if matchesSearch(item, keysOf(item.jsonName)) then
                filtered[#filtered + 1] = item
            end
        end
    end

    -- o indice selecionado e' posicional: com outra lista ele apontaria outra linha
    selectedIndex = nil

    local bar = scrollBar()
    if bar then
        bar:setValue(0)
    end

    updateScrollRange()
    refreshRows()
end

function ActionHotkey.clearSearch()
    local w = window()
    if w then
        local search = w:recursiveGetChildById("searchText")
        if search then
            search:setText("")
        end
    end

    ActionHotkey.onSearch(nil)
end

--------------------------------------------------------------------------------
-- captura de tecla (mesma janela da aba General)
--------------------------------------------------------------------------------

-- mesmas duas mensagens da aba General (no RubinOT conflito e' aviso, nao bloqueio)
local WARN_OVERWRITE = "This hotkey is already in use and will be overwritten."
local WARN_BLOCKED = "This hotkey is already in use and cannot be overwritten."

local function onKeyEditKeyDown(_, keyCode, modifiers)
    local combo = determineKeyComboDesc(keyCode, modifiers)
    keyEditWindow.keyCombo:setText(combo)

    if Keybind.isKeyComboBlocked(combo) then
        keyEditWindow.used:setText(tr(WARN_BLOCKED))
        keyEditWindow.used:setVisible(true)
        keyEditWindow.buttons.ok:setEnabled(false)
        return true
    end

    -- botao de barra nao esta' no catalogo do KeyBinds: o jsonName vai direto,
    -- senao a propria tecla atual do botao seria acusada de conflito
    local used = Keybind.isKeyComboUsed(combo, nil, nil,
        chatKey() == "chatOn" and CHAT_MODE.ON or CHAT_MODE.OFF, keyEditWindow.target.jsonName)

    keyEditWindow.used:setText(tr(WARN_OVERWRITE))
    keyEditWindow.used:setVisible(used)
    keyEditWindow.buttons.ok:setEnabled(true)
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
function ActionHotkey.getEditWindow()
    return keyEditWindow
end

function ActionHotkey.editKey(row, field)
    if not row.jsonName then
        return
    end

    local keys = keysOf(row.jsonName)
    local current = field == "primary" and keys.primary or keys.secondary

    keyEditWindow = g_ui.createWidget("KeyEditWindow", rootWidget)
    keyEditWindow.target = { jsonName = row.jsonName, field = field }

    keyEditWindow:setText(tr("Edit %s Key for '%s'",
        field == "primary" and tr("Primary") or tr("Secondary"), row.hotkeyLabel))
    keyEditWindow.mode:setText(tr("Mode: %s", chatKey() == "chatOn" and tr("Chat On") or tr("Chat Off")))
    keyEditWindow.keyCombo:setText(current)
    keyEditWindow.info:setText(tr("Press the key combination you want to use, then click Ok. Click Clear to remove it."))
    keyEditWindow.used:setVisible(false)

    keyEditWindow.buttons.ok.onClick = function()
        local combo = keyEditWindow.keyCombo:getText()

        -- sobrescrever = tirar de quem tinha, no mesmo buffer (Apply grava junto)
        if combo ~= "" then
            for _, owner in ipairs(Keybind.findKeyComboOwners(combo,
                chatKey() == "chatOn" and CHAT_MODE.ON or CHAT_MODE.OFF, currentPreset())) do
                if owner.jsonName ~= row.jsonName then
                    setPending(owner.jsonName, owner.secondary and "secondary" or "primary", "")
                end
            end
        end

        setPending(row.jsonName, field, combo)
        closeKeyEdit()
        refreshRows()
    end

    keyEditWindow.buttons.clear.onClick = function()
        setPending(row.jsonName, field, "")
        closeKeyEdit()
        refreshRows()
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
-- chat mode e abertura da aba
--------------------------------------------------------------------------------

function ActionHotkey.setChatMode(chatOn)
    local w = window()
    if w then
        local on = w:recursiveGetChildById("chatOnCheckBox")
        local off = w:recursiveGetChildById("chatOffCheckBox")
        if on then on:setChecked(chatOn) end
        if off then off:setChecked(not chatOn) end
    end

    refreshRows()
end

function ActionHotkey.setup()
    local w = window()
    if not w then
        return
    end

    Hotkeys.setupProfileCombo(w:recursiveGetChildById("profile"))

    local autoSwitch = w:recursiveGetChildById("autoSwitchHotkey")
    if autoSwitch then
        autoSwitch:setChecked(Options.getAutoSwtichPreset())
    end

    local chatOn = w:recursiveGetChildById("chatOnCheckBox")
    local chatOff = w:recursiveGetChildById("chatOffCheckBox")
    local isChatOn = Options.getCurrentChatKey() == "chatOn"
    if chatOn then chatOn:setChecked(isChatOn) end
    if chatOff then chatOff:setChecked(not isChatOn) end

    ActionHotkey.configureActionBarHotkeys()
end
