-- Options: a camada de dados do modelo RubinOT (/settings/clientoptions.json).
--
-- Guarda hotkey sets (por perfil/vocacao), mapeamentos das action bars, opcoes de
-- chat, control buttons e personagens fixados. NAO guarda o valor das opcoes do
-- client -- essas vivem em g_settings (config.otml), como no client deles.
--
-- Mora no corelib porque o KeyBinds precisa dela antes de qualquer modulo carregar;
-- a carga do arquivo e preguicosa (ensureLoaded), entao nao importa quem chega
-- primeiro. A implementacao veio do game_actionbar/logics/ApiJson.lua -- que ja era
-- este mesmo arquivo JSON, com o mesmo formato -- e agora e' dona unica dele; o
-- ApiJson virou fachada delegante.

Options = Options or {}

Options.array = nil
Options.hotkeySets = nil
Options.profiles = nil
Options.pinnedCharacters = nil
Options.currentHotkeySetName = nil
Options.currentHotkeySet = nil
Options.actionBarOptions = nil
Options.actionBarMappings = nil
Options.actionBar = {}
Options.clientOptions = {}
Options.chatOptions = {}
Options.isChatOnEnabled = false

local SETTINGS_FILE = "/settings/clientoptions.json"
local BACKUP_FILE = "/settings/clientoptions.json.bak"
local DEFAULT_OPTIONS_FILE = "/modules/game_actionbar/json/cipsoft-default-options-minimal.json"
local MAX_SAVE_SIZE = 100 * 1024 * 1024

local bootstrapComplete = false
local backupDone = false

local SAVED_TOP_LEVEL_KEYS = {
    chatOptions = true,
    hotkeyOptions = true,
    options = true,
    profiles = true,
    actionBarVisibility = true,
    controlButtonsOptions = true,
    pinnedCharacters = true
}

-- json.encode so aceita array quando os indices sao 1..n; qualquer buraco vira
-- objeto, o que corromperia a lista na proxima leitura
local function isSequentialArray(value)
    local count = 0
    local maxIndex = 0

    for key in pairs(value) do
        if type(key) ~= 'number' or key <= 0 or key % 1 ~= 0 then
            return false, 0
        end

        if key > maxIndex then
            maxIndex = key
        end

        count = count + 1
    end

    return count == maxIndex, maxIndex
end

local function sanitizeValue(value, visited)
    local valueType = type(value)
    if valueType ~= 'table' then
        if valueType == 'number' or valueType == 'string' or valueType == 'boolean' or value == nil then
            return value
        end
        return nil
    end

    visited = visited or {}
    if visited[value] then
        return visited[value]
    end

    local isArray, maxIndex = isSequentialArray(value)
    local sanitized = {}
    visited[value] = sanitized

    if isArray then
        for index = 1, maxIndex do
            local entry = sanitizeValue(value[index], visited)
            if entry ~= nil then
                sanitized[#sanitized + 1] = entry
            end
        end
    else
        for key, entry in pairs(value) do
            local keyType = type(key)
            if keyType == 'string' or keyType == 'number' then
                local sanitizedEntry = sanitizeValue(entry, visited)
                if sanitizedEntry ~= nil then
                    sanitized[keyType == 'number' and tostring(key) or key] = sanitizedEntry
                end
            end
        end
    end

    return sanitized
end

local function sanitizeTopLevelArray(array)
    if type(array) ~= 'table' then
        array = {}
    end

    local sanitized = {}
    for key in pairs(SAVED_TOP_LEVEL_KEYS) do
        local value = array[key]
        if value ~= nil then
            sanitized[key] = sanitizeValue(value, {})
        end
    end

    sanitized.options = sanitized.options or {}
    sanitized.chatOptions = sanitized.chatOptions or {}
    sanitized.hotkeyOptions = sanitized.hotkeyOptions or {}
    sanitized.hotkeyOptions.hotkeySets = sanitizeValue(sanitized.hotkeyOptions.hotkeySets or {}, {})
    sanitized.profiles = sanitizeValue(sanitized.profiles or {}, {})

    return sanitized
end

local function readJsonFile(file)
    if not g_resources.fileExists(file) then
        return nil
    end

    local status, result = pcall(function()
        return json.decode(g_resources.readFileContents(file))
    end)

    if not status then
        g_logger.error("[Options] JSON invalido em " .. file .. ": " .. tostring(result))
        return nil
    end

    return result
end

-- nomes de tecla do cliente oficial -> nomes do otclient
local KEY_TRANSLATION = {
    ["Ins"] = "Insert",
    ["Del"] = "Delete",
    ["PgUp"] = "PageUp",
    ["PgDown"] = "PageDown",
    ["Num+1"] = "N1",
    ["Num+2"] = "N2",
    ["Num+3"] = "N3",
    ["Num+4"] = "N4",
    ["Num+5"] = "N5",
    ["Num+6"] = "N6",
    ["Num+7"] = "N7",
    ["Num+8"] = "N8",
    ["Num+9"] = "N9",
    ["Num+0"] = "N0",
    ["Return"] = "Enter",
    ["Esc"] = "Escape",
    ["Shift+Backtab"] = "Shift+Tab",
    ["Alt+Return"] = "Alt+Enter",
    ["Shift+Return"] = "Shift+Enter",
    ["Ctrl+Return"] = "Ctrl+Enter",
    ["Alt+PgUp"] = "Alt+PageUp",
    ["Alt+PgDown"] = "Alt+PageDown"
}

function Options.translateKeySequence(keysequence)
    if not keysequence or keysequence == "" then
        return keysequence
    end

    return KEY_TRANSLATION[keysequence] or keysequence
end

local function rebuildStateFromArray()
    Options.actionBarMappingsIndex = nil
    local array = Options.array

    if not array then
        Options.actionBar = {}
        Options.actionBarMappings = nil
        Options.clientOptions = {}
        Options.chatOptions = {}
        Options.hotkeySets = nil
        Options.profiles = nil
        Options.currentHotkeySet = nil
        Options.currentHotkeySetName = nil
        Options.isChatOnEnabled = false
        return false
    end

    Options.profiles = array.profiles

    local hotkeyOptions = array.hotkeyOptions or {}
    array.hotkeyOptions = hotkeyOptions

    Options.hotkeySets = hotkeyOptions.hotkeySets or {}
    hotkeyOptions.hotkeySets = Options.hotkeySets

    if not Options.profiles then
        Options.profiles = {}
        array.profiles = Options.profiles
        for profileName in pairs(Options.hotkeySets) do
            table.insert(Options.profiles, profileName)
        end
    end

    local hotkeySetName = Options.currentHotkeySetName or hotkeyOptions.currentHotkeySetName
    Options.currentHotkeySet = nil

    if hotkeySetName and Options.hotkeySets then
        Options.currentHotkeySetName = hotkeySetName
        Options.currentHotkeySet = Options.hotkeySets[hotkeySetName]
    end

    if not Options.currentHotkeySet and Options.profiles and #Options.profiles > 0 then
        Options.currentHotkeySetName = Options.profiles[1]
        hotkeyOptions.currentHotkeySetName = Options.currentHotkeySetName
        Options.currentHotkeySet = Options.hotkeySets[Options.currentHotkeySetName]
    end

    if not Options.currentHotkeySet then
        return false
    end

    Options.actionBarOptions = Options.currentHotkeySet.actionBarOptions
    if not Options.actionBarOptions then
        Options.actionBarOptions = {}
        Options.currentHotkeySet.actionBarOptions = Options.actionBarOptions
    end

    Options.actionBarMappings = Options.actionBarOptions.mappings
    if not Options.actionBarMappings then
        Options.actionBarMappings = {}
        Options.actionBarOptions.mappings = Options.actionBarMappings
    end

    Options.clientOptions = array.options or {}
    array.options = Options.clientOptions

    local visJson = array.actionBarVisibility or {}
    local actionBar = {}

    local groups = {
        { prefix = "actionBarShowBottom", locked = "actionBarBottomLocked", visibleByDefault = true },
        { prefix = "actionBarShowLeft", locked = "actionBarLeftLocked", visibleByDefault = false },
        { prefix = "actionBarShowRight", locked = "actionBarRightLocked", visibleByDefault = false }
    }

    for _, group in ipairs(groups) do
        local locked = g_settings.getBoolean(group.locked) or false
        for i = 1, 3 do
            local key = group.prefix .. i
            local isVisible = visJson[key]
            if isVisible == nil then
                isVisible = g_settings.getBoolean(key)
            end
            if isVisible == nil then
                isVisible = group.visibleByDefault and i == 1
            end
            actionBar[#actionBar + 1] = {
                isVisible = isVisible and true or false,
                isLocked = locked and true or false
            }
        end
    end

    Options.actionBar = actionBar

    Options.chatOptions = array.chatOptions or {}
    array.chatOptions = Options.chatOptions
    Options.chatOptions.openChannels = Options.chatOptions.openChannels or {}
    Options.isChatOnEnabled = Options.chatOptions.chatModeOn and true or false

    Options.pinnedCharacters = array.pinnedCharacters
    if not Options.pinnedCharacters then
        Options.pinnedCharacters = {}
        array.pinnedCharacters = Options.pinnedCharacters
    end

    return true
end

function Options.loadData(file)
    local result = readJsonFile(file or SETTINGS_FILE)
    if not result then
        return false
    end

    Options.array = sanitizeTopLevelArray(result)
    Options.actionBarMappingsIndex = nil
    bootstrapComplete = false
    return true
end

function Options.createDefaultSettings()
    if not g_resources.directoryExists("/settings/") then
        g_resources.makeDir("/settings/")
    end

    local defaultData = readJsonFile(DEFAULT_OPTIONS_FILE)
    if not defaultData then
        return false
    end

    Options.array = sanitizeTopLevelArray(defaultData)
    Options.actionBarMappingsIndex = nil
    bootstrapComplete = false
    Options.saveData()
    return true
end

-- guarda uma copia do arquivo do jeito que ele estava ao abrir o client, antes da
-- primeira gravacao da sessao: se algo corromper o formato, o jogador nao perde
-- hotkeys e action bars
local function ensureBackup()
    if backupDone then
        return
    end

    backupDone = true

    if not g_resources.fileExists(SETTINGS_FILE) then
        return
    end

    local ok, contents = pcall(function()
        return g_resources.readFileContents(SETTINGS_FILE)
    end)

    if ok and contents and #contents > 0 then
        pcall(function()
            g_resources.writeFileContents(BACKUP_FILE, contents)
        end)
    end
end

function Options.saveData()
    if not Options.array then
        Options.ensureLoaded()
    end

    if not Options.array then
        return false
    end

    local data = sanitizeTopLevelArray(Options.array)
    local status, result = pcall(function()
        return json.encode(data)
    end)

    if not status then
        g_logger.error("[Options] falha ao serializar clientoptions.json, nada foi salvo: " .. tostring(result))
        return false
    end

    if result:len() > MAX_SAVE_SIZE then
        g_logger.error("[Options] clientoptions.json passou de 100MB, nada foi salvo")
        return false
    end

    if not g_resources.directoryExists("/settings/") then
        g_resources.makeDir("/settings/")
    end

    ensureBackup()
    g_resources.writeFileContents(SETTINGS_FILE, result)
    return true
end

function Options.refreshState()
    bootstrapComplete = rebuildStateFromArray()
    return bootstrapComplete
end

-- carrega o arquivo na primeira vez que alguem precisa dele (nao depende de ordem
-- de modulo: corelib, client_options e game_actionbar chamam sem se coordenar)
function Options.ensureLoaded()
    if bootstrapComplete then
        return true
    end

    if not Options.array then
        if not Options.loadData(SETTINGS_FILE) then
            Options.createDefaultSettings()
        end
    end

    if not Options.array then
        g_logger.error("[Options] nao foi possivel carregar nem criar clientoptions.json")
        bootstrapComplete = false
        return false
    end

    return Options.refreshState()
end

-- nome antigo do ApiJson, mantido porque game_actionbar chama
Options.bootstrap = Options.ensureLoaded

function Options.isLoaded()
    return bootstrapComplete
end

--------------------------------------------------------------------------------
-- hotkey sets (perfis)
--------------------------------------------------------------------------------

local function validateHotkeySet()
    Options.ensureLoaded()

    if Options.currentHotkeySet then
        return Options.currentHotkeySet
    end

    local array = Options.array
    if not array then
        return nil
    end

    local hotkeyOptions = array.hotkeyOptions
    if not hotkeyOptions or not hotkeyOptions.hotkeySets then
        return nil
    end

    local setName = Options.currentHotkeySetName or hotkeyOptions.currentHotkeySetName
    if setName then
        Options.currentHotkeySetName = setName
        Options.currentHotkeySet = hotkeyOptions.hotkeySets[setName]
    end

    return Options.currentHotkeySet
end

function Options.hasCurrentHotkeySet()
    return validateHotkeySet() ~= nil
end

function Options.getHotkeySet(name)
    Options.ensureLoaded()

    if not name then
        return validateHotkeySet()
    end

    return Options.hotkeySets and Options.hotkeySets[name] or nil
end

function Options.getCurrentChatKey()
    return Options.isChatOnEnabled and 'chatOn' or 'chatOff'
end

-- lista de hotkeys de um perfil/modo de chat; cria a lista quando falta, para que
-- quem for gravar nao precise se preocupar com set recem-criado
function Options.getHotkeyEntries(chatKey, setName)
    local set = setName and Options.getHotkeySet(setName) or validateHotkeySet()
    if not set then
        return nil
    end

    chatKey = chatKey or Options.getCurrentChatKey()

    if type(set[chatKey]) ~= 'table' then
        set[chatKey] = {}
    end

    return set[chatKey]
end

function Options.setCurrentHotkeySetName(name)
    if not name or name == "" then
        return false
    end

    Options.ensureLoaded()
    local array = Options.array
    if not array then
        return false
    end

    local hotkeyOptions = array.hotkeyOptions or {}
    array.hotkeyOptions = hotkeyOptions

    local hotkeySets = hotkeyOptions.hotkeySets or Options.hotkeySets or {}
    hotkeyOptions.hotkeySets = hotkeySets
    Options.hotkeySets = hotkeySets

    if not hotkeySets[name] then
        return false
    end

    hotkeyOptions.currentHotkeySetName = name
    Options.currentHotkeySetName = name
    Options.currentHotkeySet = hotkeySets[name]

    Options.actionBarOptions = Options.currentHotkeySet.actionBarOptions
    if not Options.actionBarOptions then
        Options.actionBarOptions = {}
        Options.currentHotkeySet.actionBarOptions = Options.actionBarOptions
    end

    Options.actionBarMappings = Options.actionBarOptions.mappings
    if not Options.actionBarMappings then
        Options.actionBarMappings = {}
        Options.actionBarOptions.mappings = Options.actionBarMappings
    end

    Options.actionBarMappingsIndex = nil
    return true
end

function Options.createHotkeySet(name, sourceName)
    if not name or name == "" then
        return false
    end

    Options.ensureLoaded()
    local array = Options.array
    if not array then
        return false
    end

    local hotkeyOptions = array.hotkeyOptions or {}
    array.hotkeyOptions = hotkeyOptions

    local hotkeySets = hotkeyOptions.hotkeySets or Options.hotkeySets or {}
    hotkeyOptions.hotkeySets = hotkeySets
    Options.hotkeySets = hotkeySets

    if hotkeySets[name] then
        return false
    end

    local source = nil
    if sourceName then
        source = hotkeySets[sourceName]
        if not source then
            return false
        end
    end

    hotkeySets[name] = source and table.recursivecopy(source) or {
        actionBarOptions = { mappings = {} },
        chatOn = {},
        chatOff = {}
    }

    local profiles = array.profiles or Options.profiles or {}
    array.profiles = profiles
    Options.profiles = profiles
    if not table.contains(profiles, name) then
        table.insert(profiles, name)
    end

    return true
end

function Options.renameHotkeySet(oldName, newName)
    if not oldName or oldName == "" or not newName or newName == "" then
        return false
    end

    Options.ensureLoaded()
    local array = Options.array
    if not array then
        return false
    end

    local hotkeyOptions = array.hotkeyOptions or {}
    array.hotkeyOptions = hotkeyOptions

    local hotkeySets = hotkeyOptions.hotkeySets or Options.hotkeySets or {}
    hotkeyOptions.hotkeySets = hotkeySets
    Options.hotkeySets = hotkeySets

    if not hotkeySets[oldName] or hotkeySets[newName] then
        return false
    end

    hotkeySets[newName] = hotkeySets[oldName]
    hotkeySets[oldName] = nil

    local profiles = array.profiles or Options.profiles or {}
    array.profiles = profiles
    Options.profiles = profiles
    for i, profileName in ipairs(profiles) do
        if profileName == oldName then
            profiles[i] = newName
            break
        end
    end

    local currentName = Options.currentHotkeySetName or hotkeyOptions.currentHotkeySetName
    if currentName == oldName then
        Options.currentHotkeySetName = nil
        Options.setCurrentHotkeySetName(newName)
    end

    return true
end

function Options.removeHotkeySet(name)
    if not name or name == "" then
        return false
    end

    Options.ensureLoaded()
    local array = Options.array
    if not array then
        return false
    end

    local hotkeyOptions = array.hotkeyOptions or {}
    array.hotkeyOptions = hotkeyOptions

    local hotkeySets = hotkeyOptions.hotkeySets or Options.hotkeySets or {}
    hotkeyOptions.hotkeySets = hotkeySets
    Options.hotkeySets = hotkeySets

    if not hotkeySets[name] then
        return false
    end

    hotkeySets[name] = nil

    local profiles = array.profiles or Options.profiles or {}
    array.profiles = profiles
    Options.profiles = profiles
    table.removevalue(profiles, name)

    local currentName = Options.currentHotkeySetName or hotkeyOptions.currentHotkeySetName
    if currentName == name then
        local fallback = nil
        for _, profileName in ipairs(profiles) do
            if hotkeySets[profileName] then
                fallback = profileName
                break
            end
        end
        if not fallback then
            for profileName in pairs(hotkeySets) do
                fallback = profileName
                break
            end
        end

        Options.currentHotkeySetName = nil
        Options.currentHotkeySet = nil
        if fallback then
            Options.setCurrentHotkeySetName(fallback)
        else
            hotkeyOptions.currentHotkeySetName = nil
            Options.actionBarOptions = nil
            Options.actionBarMappings = nil
            Options.actionBarMappingsIndex = nil
        end
    end

    return true
end

-- nomes do RubinOT para as mesmas operacoes
Options.profileExist = function(name)
    Options.ensureLoaded()
    return Options.hotkeySets ~= nil and Options.hotkeySets[name] ~= nil
end

Options.createProfile = function(name)
    return Options.createHotkeySet(name)
end

Options.copyProfile = function(newName, sourceName)
    return Options.createHotkeySet(newName, sourceName)
end

Options.renamePreset = function(newName, oldName)
    return Options.renameHotkeySet(oldName, newName)
end

Options.removeProfile = function(name)
    return Options.removeHotkeySet(name)
end

Options.changeHotkeyProfile = function(name)
    return Options.setCurrentHotkeySetName(name)
end

function Options.getAutoSwtichPreset()
    Options.ensureLoaded()
    local hotkeyOptions = Options.array and Options.array.hotkeyOptions
    return hotkeyOptions and hotkeyOptions.autoSwitchHotkeyPreset and true or false
end

function Options.setAutoSwitchPreset(enabled)
    Options.ensureLoaded()
    if not Options.array then
        return
    end

    Options.array.hotkeyOptions = Options.array.hotkeyOptions or {}
    Options.array.hotkeyOptions.autoSwitchHotkeyPreset = enabled and true or false
end

--------------------------------------------------------------------------------
-- hotkeys de acao nomeada (as do KeyBinds)
--------------------------------------------------------------------------------

local function isSecondaryEntry(entry)
    return entry.secondary == true
end

function Options.isCustomAction(entry)
    return not entry["actionsetting"] or not entry["actionsetting"]["action"]
end

function Options.findGeneralHotkey(chatKey, jsonName, secondary, setName)
    local entries = Options.getHotkeyEntries(chatKey, setName)
    if not entries then
        return nil, nil
    end

    secondary = secondary and true or false

    for index, entry in ipairs(entries) do
        local setting = entry["actionsetting"]
        if setting and setting["action"] == jsonName and isSecondaryEntry(entry) == secondary then
            return entry, index
        end
    end

    return nil, nil
end

function Options.getActionHotkey(jsonName, setName, chatKey)
    local entry = Options.findGeneralHotkey(chatKey, jsonName, false, setName)
    return entry and entry.keysequence or nil
end

function Options.getSecondaryActionHotkey(jsonName, setName, chatKey)
    local entry = Options.findGeneralHotkey(chatKey, jsonName, true, setName)
    return entry and entry.keysequence or nil
end

-- grava (ou apaga, quando keysequence vem vazia) a tecla de uma acao nomeada
function Options.updateGeneralHotkey(chatKey, jsonName, keysequence, secondary, setName)
    if not jsonName then
        return false
    end

    local entries = Options.getHotkeyEntries(chatKey, setName)
    if not entries then
        return false
    end

    local entry, index = Options.findGeneralHotkey(chatKey, jsonName, secondary, setName)

    if not keysequence or keysequence == "" then
        if index then
            table.remove(entries, index)
        end
        return true
    end

    keysequence = Options.translateKeySequence(keysequence)

    if entry then
        entry.keysequence = keysequence
    else
        entry = {
            ["actionsetting"] = { ["action"] = jsonName },
            ["keysequence"] = keysequence
        }
        if secondary then
            entry.secondary = true
        end
        entries[#entries + 1] = entry
    end

    return true
end

function Options.removeActionHotkey(chatKey, jsonName, secondary, setName)
    return Options.updateGeneralHotkey(chatKey, jsonName, "", secondary, setName)
end

function Options.removeHotkey(chatKey, keysequence, setName)
    local entries = Options.getHotkeyEntries(chatKey, setName)
    if not entries or not keysequence or keysequence == "" then
        return
    end

    for index = #entries, 1, -1 do
        if entries[index].keysequence == keysequence then
            table.remove(entries, index)
        end
    end
end

function Options.hotkeyIsUsed(keysequence, chatKey, setName)
    if not keysequence or keysequence == "" then
        return false
    end

    local entries = Options.getHotkeyEntries(chatKey, setName)
    if not entries then
        return false
    end

    for _, entry in ipairs(entries) do
        if entry.keysequence == keysequence then
            return true
        end
    end

    return false
end

--------------------------------------------------------------------------------
-- canais de chat abertos -- o que o game_console consome
--
-- Lista persistida de canais para reabrir no login. Os ids 0 (Nearby Chat) e 100
-- (Server Log) ficam de fora: sao abas fixas, nao canais do servidor.
--------------------------------------------------------------------------------

local function openChannels()
    Options.chatOptions = Options.chatOptions or {}
    Options.chatOptions.openChannels = Options.chatOptions.openChannels or {}

    return Options.chatOptions.openChannels
end

function Options.getOpenChannels()
    return openChannels()
end

function Options.addChannel(channelId)
    if channelId == 0 or channelId == 100 then
        return
    end

    local channels = openChannels()
    channels[#channels + 1] = channelId
end

function Options.removeChannel(channelId)
    local channels = openChannels()

    for index, id in pairs(channels) do
        if id == channelId then
            table.remove(channels, index)
            break
        end
    end
end

function Options.swapChannel(first, second)
    local channels = openChannels()
    channels[first], channels[second] = channels[second], channels[first]
end

function Options.setReadOnlyChannel(channelId)
    Options.chatOptions = Options.chatOptions or {}
    Options.chatOptions.readOnlyChannel = channelId
end

function Options.getReadOnlyChannel()
    return Options.chatOptions and Options.chatOptions.readOnlyChannel
end

--------------------------------------------------------------------------------
-- action bars (mapeamentos) -- o que o game_actionbar consome
--------------------------------------------------------------------------------

local function getMappingKey(barId, buttonId)
    if not barId or not buttonId then
        return nil
    end

    return string.format('%d:%d', barId, buttonId)
end

local function ensureMappingIndex()
    if Options.actionBarMappingsIndex then
        return Options.actionBarMappingsIndex
    end

    local index = {}
    local mappings = Options.actionBarMappings or {}
    for _, entry in pairs(mappings) do
        local barId = tonumber(entry["actionBar"])
        local buttonId = tonumber(entry["actionButton"])
        if barId and buttonId then
            entry["actionBar"] = barId
            entry["actionButton"] = buttonId
            index[getMappingKey(barId, buttonId)] = entry
        end
    end

    Options.actionBarMappingsIndex = index
    return index
end

local function ensureMappings()
    Options.ensureLoaded()

    if not Options.actionBarMappings then
        Options.actionBarMappings = {}
        if Options.actionBarOptions then
            Options.actionBarOptions.mappings = Options.actionBarMappings
        end
    end

    ensureMappingIndex()
    return Options.actionBarMappings
end

local function findMappingEntry(mappings, barId, buttonId)
    barId = tonumber(barId)
    buttonId = tonumber(buttonId)
    if not barId or not buttonId then
        return nil
    end

    local index = ensureMappingIndex()
    local key = getMappingKey(barId, buttonId)
    local entry = index[key]
    if entry then
        return entry
    end

    for _, candidate in pairs(mappings) do
        local candidateBar = tonumber(candidate["actionBar"])
        local candidateButton = tonumber(candidate["actionButton"])
        if candidateBar and candidateButton then
            candidate["actionBar"] = candidateBar
            candidate["actionButton"] = candidateButton
            if candidateBar == barId and candidateButton == buttonId then
                index[key] = candidate
                return candidate
            end
        end
    end
end

local function getOrCreateMappingEntry(barId, buttonId)
    barId = tonumber(barId)
    buttonId = tonumber(buttonId)
    if not barId or not buttonId then
        return nil
    end

    local mappings = ensureMappings()
    local entry = findMappingEntry(mappings, barId, buttonId)
    if not entry then
        entry = {
            ["actionBar"] = barId,
            ["actionButton"] = buttonId
        }
        mappings[#mappings + 1] = entry
        ensureMappingIndex()[getMappingKey(barId, buttonId)] = entry
    end

    return entry
end

function Options.getMappings()
    return ensureMappings()
end

function Options.getMapping(barId, buttonId)
    barId = tonumber(barId)
    buttonId = tonumber(buttonId)
    if not barId or not buttonId then
        return nil
    end

    return findMappingEntry(Options.getMappings(), barId, buttonId)
end

function Options.createOrUpdateText(barId, buttonId, text, sendAutomatic)
    local entry = getOrCreateMappingEntry(barId, buttonId)
    if not entry then
        return
    end

    entry["actionsetting"] = {
        ["chatText"] = text,
        ["sendAutomatically"] = sendAutomatic
    }
end

function Options.createOrUpdateAction(barId, buttonId, useMode, itemId, itemTier)
    local entry = getOrCreateMappingEntry(barId, buttonId)
    if not entry then
        return
    end

    entry["actionsetting"] = {
        ["upgradeTier"] = itemTier,
        ["useObject"] = itemId,
        ["useType"] = useMode
    }
end

function Options.createOrUpdatePassive(barId, buttonId, passiveId)
    local entry = getOrCreateMappingEntry(barId, buttonId)
    if not entry then
        return
    end

    entry["actionsetting"] = {
        ["passiveAbility"] = passiveId
    }
end

-- Preset de equipamento (o botao Apply da janela do game_actionbar). O 'preset' e um mapa
-- equipSlotN -> { itemId, tier, identifier } e o 'icon' e o nome do arquivo escolhido em
-- /images/game/actionbar/equip-preset/.
function Options.createOrUpdatePreset(barId, buttonId, preset, icon)
    local entry = getOrCreateMappingEntry(barId, buttonId)
    if not entry then
        return
    end

    entry["actionsetting"] = {
        ["equipmentPreset"] = preset or {},
        ["equipmentPresetIcon"] = icon
    }
end

function Options.createOrUpdateSpecialAction(barId, buttonId, specialAction)
    if not specialAction then
        return
    end

    local entry = getOrCreateMappingEntry(barId, buttonId)
    if not entry then
        return
    end

    entry["actionsetting"] = {
        ["specialAction"] = specialAction
    }
end

function Options.removeAction(barId, buttonId)
    barId = tonumber(barId)
    buttonId = tonumber(buttonId)
    if not barId or not buttonId then
        return
    end

    local mappings = Options.getMappings()
    local key = getMappingKey(barId, buttonId)
    for index = #mappings, 1, -1 do
        local entry = mappings[index]
        if entry["actionBar"] == barId and entry["actionButton"] == buttonId then
            table.remove(mappings, index)
            if key then
                ensureMappingIndex()[key] = nil
            end
            break
        end
    end
end

local function ensureMultiActionsSlot(entry, slotIndex)
    if not entry["actionsetting"] then
        entry["actionsetting"] = {}
    end

    local actionsetting = entry["actionsetting"]
    local multiActions = actionsetting["multiActions"]
    if type(multiActions) ~= "table" then
        multiActions = { {}, {}, {} }
        actionsetting["multiActions"] = multiActions
    end

    for i = 1, 3 do
        if type(multiActions[i]) ~= "table" then
            multiActions[i] = {}
        end
    end

    slotIndex = tonumber(slotIndex)
    if not slotIndex or slotIndex < 1 or slotIndex > 3 then
        return nil, multiActions
    end

    return slotIndex, multiActions
end

function Options.createOrUpdateMultiAction(barId, buttonId, slotIndex, useMode, itemId, itemTier, smartMode)
    local entry = getOrCreateMappingEntry(barId, buttonId)
    if not entry then
        return
    end

    local slot, multiActions = ensureMultiActionsSlot(entry, slotIndex)
    if not slot then
        return
    end

    multiActions[slot] = {
        ["useObject"] = itemId,
        ["useType"] = useMode,
        ["upgradeTier"] = itemTier,
        ["useEquipSmartMode"] = smartMode and true or false
    }
end

function Options.createOrUpdateMultiText(barId, buttonId, slotIndex, text, sendAutomatic)
    local entry = getOrCreateMappingEntry(barId, buttonId)
    if not entry then
        return
    end

    local slot, multiActions = ensureMultiActionsSlot(entry, slotIndex)
    if not slot then
        return
    end

    multiActions[slot] = {
        ["chatText"] = text,
        ["sendAutomatically"] = sendAutomatic and true or false
    }
end

function Options.removeMultiAction(barId, buttonId, slotIndex)
    slotIndex = tonumber(slotIndex)
    if not slotIndex then
        return
    end

    local entry = Options.getMapping(barId, buttonId)
    if not entry or not entry["actionsetting"] then
        return
    end

    local multiActions = entry["actionsetting"]["multiActions"]
    if type(multiActions) ~= "table" then
        return
    end

    if slotIndex >= 1 and slotIndex <= 3 then
        multiActions[slotIndex] = {}
    end

    local allEmpty = true
    for i = 1, 3 do
        local slot = multiActions[i]
        if type(slot) == "table" and next(slot) ~= nil then
            allEmpty = false
            break
        end
    end

    if allEmpty then
        entry["actionsetting"]["multiActions"] = nil
    end
end

function Options.removeActionButtonHotkey(buttonId)
    buttonId = tonumber(buttonId)
    if not buttonId then
        return
    end

    local entries = Options.getHotkeyEntries()
    if not entries then
        return
    end

    for index, data in ipairs(entries) do
        local setting = data["actionsetting"]
        if setting and setting["action"] == "TriggerActionButton_" .. buttonId then
            table.remove(entries, index)
            break
        end
    end
end

function Options.clearHotkey(hotkey)
    if not hotkey or hotkey == "" then
        return
    end

    local entries = Options.getHotkeyEntries()
    if not entries then
        return
    end

    for index = #entries, 1, -1 do
        local data = entries[index]
        if Options.isCustomAction(data) then
            if data.keysequence == hotkey then
                data.keysequence = ""
            end
            if data.secondarySequence == hotkey then
                data.secondarySequence = ""
            end
        elseif data.keysequence == hotkey then
            table.remove(entries, index)
        end
    end
end

function Options.updateActionBarHotkey(actionName, hotkey)
    if not actionName then
        return
    end

    local entries = Options.getHotkeyEntries()
    if not entries then
        return
    end

    for _, data in pairs(entries) do
        local setting = data["actionsetting"]
        if setting and setting["action"] == actionName then
            data["keysequence"] = hotkey
            return
        end
    end

    entries[#entries + 1] = {
        ["actionsetting"] = { ["action"] = actionName },
        ["keysequence"] = hotkey
    }
end

function Options.getActionBar(barIndex)
    barIndex = tonumber(barIndex)
    if not barIndex then
        return nil
    end

    Options.ensureLoaded()
    return Options.actionBar[barIndex]
end

function Options.isBarLocked(barIndex)
    local bar = Options.getActionBar(barIndex)
    return bar and bar.isLocked or false
end

function Options.setBarLocked(barIndex, locked)
    local bar = Options.getActionBar(barIndex)
    if bar then
        bar.isLocked = locked and true or false
    end
end

function Options.setBarVisibility(barIndex, optionKey, visible, markCreated)
    visible = visible and true or false

    local bar = Options.getActionBar(barIndex)
    if bar then
        bar.isVisible = visible
        if markCreated then
            bar.created = true
        end
    end

    if Options.array then
        Options.array.actionBarVisibility = Options.array.actionBarVisibility or {}
        Options.array.actionBarVisibility[optionKey] = visible
    end

    g_settings.set(optionKey, visible)
end

function Options.getClientOptions()
    Options.ensureLoaded()
    return Options.clientOptions
end

function Options.getClientOption(optionKey)
    return g_settings.getBoolean(optionKey)
end

function Options.setClientOption(optionKey, value)
    g_settings.set(optionKey, value)
end

function Options.toggleLockGroup(optionKey, rangeStart, rangeEnd)
    local newState = not Options.getClientOption(optionKey)
    Options.setClientOption(optionKey, newState)

    if rangeStart and rangeEnd then
        for index = rangeStart, rangeEnd do
            Options.setBarLocked(index, newState)
        end
    end

    return newState
end

--------------------------------------------------------------------------------
-- chat
--------------------------------------------------------------------------------

function Options.setChatMode(chatOn)
    Options.ensureLoaded()

    Options.isChatOnEnabled = chatOn and true or false
    Options.chatOptions = Options.chatOptions or {}
    Options.chatOptions.chatModeOn = Options.isChatOnEnabled

    if Options.array then
        Options.array.chatOptions = Options.chatOptions
    end
end

--------------------------------------------------------------------------------
-- personagens fixados
--------------------------------------------------------------------------------

function Options.managePinnedCharacters(name, add)
    Options.ensureLoaded()

    if not name or not Options.pinnedCharacters then
        return
    end

    if add then
        if not table.contains(Options.pinnedCharacters, name) then
            table.insert(Options.pinnedCharacters, name)
        end
    else
        table.removevalue(Options.pinnedCharacters, name)
    end
end
