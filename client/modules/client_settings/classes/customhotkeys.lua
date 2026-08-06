-- Aba Custom Hotkeys: as hotkeys de item, texto e magia do jogador.
--
-- Diferente das outras abas, aqui a fonte NAO e' o clientoptions.json. As custom
-- hotkeys deste client sao as do modulo game_hotkeys (o gerenciador do Ctrl+K),
-- guardadas em g_settings por servidor/personagem -- e' o que os jogadores ja'
-- tem hoje. O subsistema equivalente do corelib (Keybind.newHotkey) existe mas
-- nunca foi usado por ninguem.
--
-- Entao esta aba mostra a lista de verdade e usa o gerenciador para criar e
-- editar, em vez de inventar um terceiro lugar para guardar hotkey.

CustomHotkeys = CustomHotkeys or {}

local ROW_STYLE = "CustomHotkeyFlat"
local searchFilter = ""

local function manager()
    return modules.game_hotkeys
end

-- descreve a hotkey do mesmo jeito que o gerenciador descreve
local function describe(label)
    if label.useType == 1 then
        return tr("Use object on yourself"), label.itemId
    elseif label.useType == 2 then
        return tr("Use object on target"), label.itemId
    elseif label.useType == 3 then
        return tr("Use object with crosshair"), label.itemId
    elseif label.useType == 4 then
        return tr("Use object at cursor position"), label.itemId
    elseif label.itemId then
        return tr("Use object"), label.itemId
    elseif label.value and label.value ~= "" then
        return (label.autoSend and tr("Say: %s", label.value) or tr("Text: %s", label.value)), nil
    end

    return tr("Empty"), nil
end

local function hotkeyLabels()
    local mod = manager()
    if not mod or not mod.currentHotkeys then
        return {}
    end

    return mod.currentHotkeys:getChildren()
end

function CustomHotkeys.createList()
    local window = GameOptions:getLoadedWindow("customHotkeys")
    if not window then
        return
    end

    local list = window:recursiveGetChildById("hotkeyList")
    if not list then
        return
    end

    list:destroyChildren()

    for _, label in ipairs(hotkeyLabels()) do
        local text, itemId = describe(label)
        local combo = label.keyCombo or label:getId()

        local matches = searchFilter == ""
            or (text .. " " .. combo):lower():find(searchFilter:lower(), 1, true) ~= nil

        if matches then
            local row = g_ui.createWidget(ROW_STYLE, list)
            row.keyCombo = combo

            row:getChildById("action"):setText(text)
            row:getChildById("primary"):setText(combo)
            row:getChildById("secondary"):setText("")

            local item = row:getChildById("item")
            if itemId then
                item:setItemId(itemId)
                item:setVisible(true)
            end

            local edit = row:getChildById("actionEdit")
            edit:setVisible(true)
            edit.onClick = function() CustomHotkeys.edit(combo) end

            local editKey = row:getChildById("primaryEdit")
            editKey:setVisible(true)
            editKey.onClick = function() CustomHotkeys.edit(combo) end
        end
    end
end

function CustomHotkeys.onSearch(widget)
    searchFilter = widget:getText() or ""
    CustomHotkeys.createList()
end

function CustomHotkeys.clearSearch()
    local window = GameOptions:getLoadedWindow("customHotkeys")
    if window then
        local search = window:recursiveGetChildById("searchText")
        if search then
            search:setText("")
        end
    end

    searchFilter = ""
    CustomHotkeys.createList()
end

-- abre o gerenciador (que tem o fluxo completo de escolher item, texto e magia)
-- ja' posicionado na hotkey pedida
local function openManager(keyCombo)
    local mod = manager()
    if not mod then
        return
    end

    closeOptionsWindowOnly()
    mod.show()

    if keyCombo and mod.currentHotkeys then
        local label = mod.currentHotkeys:getChildById(keyCombo)
        if label and mod.onSelectHotkeyLabel then
            mod.onSelectHotkeyLabel(label)
        end
    end
end

function CustomHotkeys.edit(keyCombo)
    openManager(keyCombo)
end

function CustomHotkeys.newAction()
    local mod = manager()
    if not mod then
        return
    end

    openManager(nil)

    if mod.addHotkey then
        mod.addHotkey()
    end
end

function CustomHotkeys.reset()
    local mod = manager()
    if not mod or not mod.reset then
        return
    end

    displayGeneralBox(tr("Reset hotkeys"), tr("Do you want to remove all custom hotkeys?"), {
        {
            text = tr("Yes"),
            callback = function(box)
                box:destroy()
                mod.reset()
                CustomHotkeys.createList()
            end
        },
        { text = tr("No"), callback = function(box) box:destroy() end }
    })
end

function CustomHotkeys.setup()
    local window = GameOptions:getLoadedWindow("customHotkeys")
    if not window then
        return
    end

    Hotkeys.setupProfileCombo(window:recursiveGetChildById("profile"))

    CustomHotkeys.createList()
end
