-- Keybind: a API antiga do corelib, agora servida pelo motor novo.
--
-- Os 22 modulos do client (e a janela de opcoes atual) chamam Keybind.new/bind/
-- delete/... -- nada disso muda. O que mudou por baixo: a tecla de cada acao
-- nomeada nao mora mais em /controls/keybinds/<perfil>.otml e sim no hotkey set
-- do perfil dentro de clientoptions.json, via Options + KeyBinds. E' o formato do
-- RubinOT, que a janela de opcoes nova (e as 3 abas de hotkey) vai usar direto.
--
-- As hotkeys de item/texto/magia (as "custom hotkeys", Keybind.newHotkey) seguem
-- no otml de sempre -- elas ganham o formato novo junto com a aba delas.

CHAT_MODE = {
  ON = 1,
  OFF = 2
}

KEY_UP = 1
KEY_DOWN = 2
KEY_PRESS = 3

HOTKEY_ACTION = {
  USE_YOURSELF = 1,
  USE_CROSSHAIR = 2,
  USE_TARGET = 3,
  EQUIP = 4,
  USE = 5,
  TEXT = 6,
  TEXT_AUTO = 7,
  SPELL = 8
}

Keybind = {
  presets = {},
  presetToIndex = {},
  currentPreset = nil,
  configs = {
    hotkeys = {}
  },
  defaultKeys = {
    [CHAT_MODE.ON] = {},
    [CHAT_MODE.OFF] = {}
  },
  defaultKeybinds = {},
  hotkeys = {
    [CHAT_MODE.ON] = {},
    [CHAT_MODE.OFF] = {}
  },
  chatMode = CHAT_MODE.ON,

  reservedKeys = {
    ["Up"] = true,
    ["Down"] = true,
    ["Left"] = true,
    ["Right"] = true
  }
}

local MIGRATION_FLAG = "optionsKeybindsMigratedV1"
local LEGACY_KEYBINDS_DIR = "/controls/keybinds/"

-- nossos modulos usam "Misc"; o catalogo do RubinOT usa "Misc."
local CATEGORY_ALIAS = {
  ["Misc"] = "Misc."
}

-- mesma acao, nome ligeiramente diferente dos dois lados
local ACTION_ALIAS = {
  ["Windows|Show/hide skills windows"] = "Show/hide skills window",
  ["UI|Show/hide FPS / lag indicator"] = "Show/hide FPS / Lag indicator",
  -- sem estes dois o game_cyclopedia criaria uma segunda linha na janela, com o
  -- mesmo nome em outra caixa alta e um jsonName Ext_ proprio
  ["Windows|Show/hide Bestiary Tracker"] = "Show/hide bestiary tracker",
  ["Windows|Show/hide Bosstiary Tracker"] = "Show/hide bosstiary tracker"
}

local legacyConfigs = {}
local migrationPending = false

local function chatKeyOf(chatMode)
  return chatMode == CHAT_MODE.OFF and "chatOff" or "chatOn"
end

local function normalize(category, action)
  category = CATEGORY_ALIAS[category] or category
  action = ACTION_ALIAS[category .. "|" .. action] or action
  return category, action
end

local function indexOf(category, action)
  return category .. '_' .. action
end

-- acao que nao existe no catalogo do RubinOT (modulo so nosso) ganha um jsonName
-- proprio e estavel -- ele vira a chave da tecla dentro do clientoptions.json
local function makeJsonName(category, action)
  local slug = (category .. "_" .. action):gsub("[^%w]", "")
  return "Ext_" .. slug
end

--------------------------------------------------------------------------------
-- perfis
--------------------------------------------------------------------------------

local function syncPresets()
  Options.ensureLoaded()

  Keybind.presets = {}
  Keybind.presetToIndex = {}

  for _, name in ipairs(Options.profiles or {}) do
    table.insert(Keybind.presets, name)
    Keybind.presetToIndex[name] = #Keybind.presets
  end

  Keybind.currentPreset = Options.currentHotkeySetName or Keybind.presets[1]
end

local function ensureHotkeysConfig(preset)
  if not Keybind.configs.hotkeys[preset] then
    Keybind.configs.hotkeys[preset] = g_configs.create("/controls/hotkeys/" .. preset .. ".otml")
  end

  return Keybind.configs.hotkeys[preset]
end

local function loadCustomHotkeys(preset)
  local config = ensureHotkeysConfig(preset)

  for chatMode = CHAT_MODE.ON, CHAT_MODE.OFF do
    Keybind.hotkeys[chatMode][preset] = {}

    local hotkeys = config:getNode(chatMode)
    if hotkeys then
      local hotkeyId = 1
      local hotkey = hotkeys[tostring(hotkeyId)]
      while hotkey do
        if hotkey.data.parameter then
          -- OTML nao preserva as aspas da string, entao elas voltam na mao
          hotkey.data.parameter = "\"" .. hotkey.data.parameter .. "\""
        end

        table.insert(Keybind.hotkeys[chatMode][preset], hotkey)
        hotkeyId = hotkeyId + 1
        hotkey = hotkeys[tostring(hotkeyId)]
      end
    end
  end
end

--------------------------------------------------------------------------------
-- migracao das teclas antigas (otml -> clientoptions.json), uma vez so
--------------------------------------------------------------------------------

-- abre os /controls/keybinds/<perfil>.otml que o jogador ja tinha. Nao da para
-- listar as chaves de um Config, entao a consulta e' pelo indice
-- category_action -- que so existe quando o modulo dono chama Keybind.new. Por
-- isso a migracao acontece la, acao por acao, e nao de uma vez.
local function loadLegacyOverrides()
  if g_settings.getBoolean(MIGRATION_FLAG) then
    return
  end

  migrationPending = true

  for _, preset in ipairs(Keybind.presets) do
    local path = LEGACY_KEYBINDS_DIR .. preset .. ".otml"
    if g_resources.fileExists(path) then
      legacyConfigs[preset] = g_configs.create(path)
    end
  end
end

local function legacyKeysFor(preset, index, chatMode)
  local config = legacyConfigs[preset]
  if not config then
    return nil
  end

  local keys = config:getNode(index)
  if not keys then
    return nil
  end

  return keys[tostring(chatMode)] or keys[chatMode]
end

--------------------------------------------------------------------------------
-- registro de acao
--------------------------------------------------------------------------------

-- a tecla ja esta com outra acao neste perfil/modo? (evita que um default nosso
-- atropele uma hotkey de action bar que o jogador ja tinha)
local function keyTakenByOther(preset, chatKey, keysequence, jsonName)
  if not keysequence or keysequence == "" then
    return false
  end

  local entries = Options.getHotkeyEntries(chatKey, preset)
  if not entries then
    return false
  end

  for _, entry in ipairs(entries) do
    if entry.keysequence == keysequence then
      local setting = entry["actionsetting"]
      if not setting or setting["action"] ~= jsonName then
        return true
      end
    end
  end

  return false
end

-- coloca o default da acao no perfil quando ele ainda nao tem tecla gravada
-- (idempotente: rodar de novo nao muda nada)
local function seedDefaults(keybind)
  local jsonName = keybind.jsonName
  local index = indexOf(keybind.category, keybind.action)

  for _, preset in ipairs(Keybind.presets) do
    for chatMode = CHAT_MODE.ON, CHAT_MODE.OFF do
      local chatKey = chatKeyOf(chatMode)
      local defaults = keybind.keys[chatMode] or {}

      local primary = defaults.primary
      local secondary = defaults.secondary

      local legacy = migrationPending and legacyKeysFor(preset, index, chatMode)
      if legacy then
        primary = legacy.primary
        secondary = legacy.secondary
      end

      local hasPrimary = Options.findGeneralHotkey(chatKey, jsonName, false, preset)
      if not hasPrimary and primary and primary ~= "" then
        if not keyTakenByOther(preset, chatKey, primary, jsonName) then
          Options.updateGeneralHotkey(chatKey, jsonName, primary, false, preset)
        end
      end

      local hasSecondary = Options.findGeneralHotkey(chatKey, jsonName, true, preset)
      if not hasSecondary and secondary and secondary ~= "" then
        if not keyTakenByOther(preset, chatKey, secondary, jsonName) then
          Options.updateGeneralHotkey(chatKey, jsonName, secondary, true, preset)
        end
      end
    end
  end
end

function Keybind.new(category, action, primary, secondary, alone)
  category, action = normalize(category, action)

  local index = indexOf(category, action)
  if Keybind.defaultKeybinds[index] then
    pwarning(string.format("Keybind for [%s: %s] is already in use", category, action))
    return
  end

  local keys = {}
  if type(primary) == "string" then
    keys[CHAT_MODE.ON] = { primary = primary }
    keys[CHAT_MODE.OFF] = { primary = primary }
  else
    keys[CHAT_MODE.ON] = { primary = primary[CHAT_MODE.ON] }
    keys[CHAT_MODE.OFF] = { primary = primary[CHAT_MODE.OFF] }
  end

  if type(secondary) == "string" then
    keys[CHAT_MODE.ON].secondary = secondary
    keys[CHAT_MODE.OFF].secondary = secondary
  else
    keys[CHAT_MODE.ON].secondary = secondary[CHAT_MODE.ON]
    keys[CHAT_MODE.OFF].secondary = secondary[CHAT_MODE.OFF]
  end

  for chatMode = CHAT_MODE.ON, CHAT_MODE.OFF do
    if keys[chatMode].primary then
      keys[chatMode].primary = retranslateKeyComboDesc(keys[chatMode].primary)
    end
    if keys[chatMode].secondary then
      keys[chatMode].secondary = retranslateKeyComboDesc(keys[chatMode].secondary)
    end
  end

  -- dois modulos brigando pela mesma tecla padrao continua sendo erro de codigo
  for chatMode = CHAT_MODE.ON, CHAT_MODE.OFF do
    local taken = keys[chatMode].primary and Keybind.defaultKeys[chatMode][keys[chatMode].primary]
    if taken then
      local other = Keybind.defaultKeybinds[taken]
      perror(string.format("Default primary key assigned to [%s: %s] is already in use by [%s: %s]",
        category, action, other.category, other.action))
      return
    end
  end

  for chatMode = CHAT_MODE.ON, CHAT_MODE.OFF do
    if keys[chatMode].primary then
      Keybind.defaultKeys[chatMode][keys[chatMode].primary] = index
    end
    if keys[chatMode].secondary then
      Keybind.defaultKeys[chatMode][keys[chatMode].secondary] = index
    end
  end

  local jsonName = KeyBinds.getJsonName(category, action) or makeJsonName(category, action)

  local keybind = {
    category = category,
    action = action,
    keys = keys,
    alone = alone,
    jsonName = jsonName
  }

  Keybind.defaultKeybinds[index] = keybind

  KeyBinds.registerAction(category, action, jsonName, { alone = alone })
  seedDefaults(keybind)
end

function Keybind.delete(category, action)
  category, action = normalize(category, action)

  local index = indexOf(category, action)
  local keybind = Keybind.defaultKeybinds[index]

  if not keybind then
    return
  end

  Keybind.unbind(category, action)

  for chatMode = CHAT_MODE.ON, CHAT_MODE.OFF do
    local keys = keybind.keys[chatMode]
    if keys.primary and #tostring(keys.primary) > 0 then
      Keybind.defaultKeys[chatMode][keys.primary] = nil
    end
    if keys.secondary and #tostring(keys.secondary) > 0 then
      Keybind.defaultKeys[chatMode][keys.secondary] = nil
    end
  end

  Keybind.defaultKeybinds[index] = nil

  local entry = KeyBinds.getEntry(category, action)
  if entry then
    entry.callbacks = nil
    entry.widget = nil
  end
end

function Keybind.bind(category, action, callbacks, widget)
  category, action = normalize(category, action)

  local index = indexOf(category, action)
  local keybind = Keybind.defaultKeybinds[index]

  if not keybind then
    return
  end

  keybind.callbacks = callbacks
  keybind.widget = widget

  local entry = KeyBinds.registerAction(category, action, keybind.jsonName, {
    callbacks = callbacks,
    widget = widget,
    alone = keybind.alone
  })

  local keys = Keybind.getKeybindKeys(category, action)
  entry.firstKey = keys.primary or ""
  entry.secondKey = keys.secondary or ""

  if entry.bound then
    KeyBinds.unbindKey(entry, entry.firstKey)
    KeyBinds.unbindKey(entry, entry.secondKey)
  end

  KeyBinds.bindKey(entry, entry.firstKey)
  KeyBinds.bindKey(entry, entry.secondKey)
  entry.bound = true
end

function Keybind.unbind(category, action)
  category, action = normalize(category, action)

  local entry = KeyBinds.getEntry(category, action)
  if not entry or not entry.bound then
    return
  end

  KeyBinds.unbindKey(entry, entry.firstKey)
  KeyBinds.unbindKey(entry, entry.secondKey)
  entry.bound = false
end

function Keybind.getAction(category, action)
  category, action = normalize(category, action)
  return Keybind.defaultKeybinds[indexOf(category, action)]
end

function Keybind.getKeybindKeys(category, action, chatMode, preset, forceDefault)
  category, action = normalize(category, action)

  if not chatMode then
    chatMode = Keybind.chatMode
  end

  local keybind = Keybind.defaultKeybinds[indexOf(category, action)]
  if not keybind then
    return { primary = "", secondary = "" }
  end

  if forceDefault then
    return {
      primary = keybind.keys[chatMode].primary or "",
      secondary = keybind.keys[chatMode].secondary or ""
    }
  end

  local chatKey = chatKeyOf(chatMode)
  preset = preset or Keybind.currentPreset

  return {
    primary = Options.getActionHotkey(keybind.jsonName, preset, chatKey) or "",
    secondary = Options.getSecondaryActionHotkey(keybind.jsonName, preset, chatKey) or ""
  }
end

local function applyKey(category, action, preset, keyCombo, chatMode, secondary)
  category, action = normalize(category, action)

  local keybind = Keybind.defaultKeybinds[indexOf(category, action)]
  if not keybind then
    return false
  end

  if keyCombo and type(keyCombo) == "string" and keyCombo:len() > 0 then
    keyCombo = retranslateKeyComboDesc(keyCombo)
  end

  local chatKey = chatKeyOf(chatMode)
  preset = preset or Keybind.currentPreset

  local other = secondary and Options.getActionHotkey(keybind.jsonName, preset, chatKey)
      or Options.getSecondaryActionHotkey(keybind.jsonName, preset, chatKey)

  local cleared = false
  if other and other == keyCombo and keyCombo ~= "" then
    Options.updateGeneralHotkey(chatKey, keybind.jsonName, "", not secondary, preset)
    cleared = true
  end

  Options.updateGeneralHotkey(chatKey, keybind.jsonName, keyCombo, secondary, preset)
  Options.saveData()

  -- so o perfil/modo em uso mexe no que esta ligado agora
  if preset == Keybind.currentPreset and chatMode == Keybind.chatMode and keybind.callbacks then
    Keybind.bind(category, action, keybind.callbacks, keybind.widget)
  end

  return cleared
end

function Keybind.setPrimaryActionKey(category, action, preset, keyCombo, chatMode)
  return applyKey(category, action, preset, keyCombo, chatMode, false)
end

function Keybind.setSecondaryActionKey(category, action, preset, keyCombo, chatMode)
  return applyKey(category, action, preset, keyCombo, chatMode, true)
end

function Keybind.resetKeybindsToDefault(presetName, chatMode)
  if not chatMode then
    chatMode = Keybind.chatMode
  end

  local chatKey = chatKeyOf(chatMode)
  presetName = presetName or Keybind.currentPreset

  for _, keybind in pairs(Keybind.defaultKeybinds) do
    Options.updateGeneralHotkey(chatKey, keybind.jsonName, "", false, presetName)
    Options.updateGeneralHotkey(chatKey, keybind.jsonName, "", true, presetName)

    local defaults = keybind.keys[chatMode] or {}
    if defaults.primary and defaults.primary ~= "" then
      Options.updateGeneralHotkey(chatKey, keybind.jsonName, defaults.primary, false, presetName)
    end
    if defaults.secondary and defaults.secondary ~= "" then
      Options.updateGeneralHotkey(chatKey, keybind.jsonName, defaults.secondary, true, presetName)
    end
  end

  Options.saveData()

  if presetName == Keybind.currentPreset and chatMode == Keybind.chatMode then
    Keybind.rebindAll()
  end
end

-- Tecla que o client reserva e que NENHUMA acao pode tomar. No RubinOT e' a lista
-- blockedKeys, e e' o unico caso em que o Ok da janela de captura fica desabilitado
-- ("cannot be overwritten"); conflito com outra acao la' e' so' aviso.
function Keybind.isKeyComboBlocked(keyCombo)
  if not keyCombo or keyCombo == "" then
    return false
  end

  return Keybind.reservedKeys[keyCombo] == true
end

-- Quem esta' com esta tecla hoje, no hotkey set gravado. Devolve uma lista de
-- { jsonName = ..., secondary = bool } -- e' o que a janela de captura precisa para
-- TIRAR a tecla do dono anterior quando o jogador escolhe sobrescrever.
function Keybind.findKeyComboOwners(keyCombo, chatMode, setName)
  local owners = {}

  if not keyCombo or keyCombo == "" then
    return owners
  end

  local entries = Options.getHotkeyEntries(chatKeyOf(chatMode or Keybind.chatMode),
    setName or Keybind.currentPreset)
  if not entries then
    return owners
  end

  for _, entry in ipairs(entries) do
    if entry.keysequence == keyCombo then
      local setting = entry["actionsetting"]
      local action = setting and setting["action"]
      if action then
        owners[#owners + 1] = { jsonName = action, secondary = entry.secondary == true }
      end
    end
  end

  return owners
end

-- selfJsonName: para acao que NAO esta' no catalogo do KeyBinds (os 450 botoes das
-- barras de acao, cujo jsonName e' montado na hora). Sem ele o proprio combo atual
-- da acao contaria como conflito e ninguem conseguiria reeditar a tecla que ja' tem.
function Keybind.isKeyComboUsed(keyCombo, category, action, chatMode, selfJsonName)
  if not keyCombo or keyCombo == "" then
    return false
  end

  if Keybind.reservedKeys[keyCombo] then
    return true
  end

  if not chatMode then
    chatMode = Keybind.chatMode
  end

  local chatKey = chatKeyOf(chatMode)

  if category and action then
    category, action = normalize(category, action)
    local keybind = Keybind.defaultKeybinds[indexOf(category, action)]
    selfJsonName = keybind and keybind.jsonName
  end

  local entries = Options.getHotkeyEntries(chatKey, Keybind.currentPreset)
  if entries then
    for _, entry in ipairs(entries) do
      if entry.keysequence == keyCombo then
        local setting = entry["actionsetting"]
        local entryAction = setting and setting["action"]
        if not selfJsonName or entryAction ~= selfJsonName then
          return true
        end
      end
    end
  end

  local customHotkeys = Keybind.hotkeys[chatMode][Keybind.currentPreset]
  if customHotkeys then
    for _, hotkey in ipairs(customHotkeys) do
      if hotkey.primary == keyCombo or hotkey.secondary == keyCombo then
        return true
      end
    end
  end

  return false
end

-- religa TUDO a partir do hotkey set do perfil atual. Tem que ser o catalogo
-- inteiro, e nao so' o que algum modulo registrou: acoes que existem apenas no
-- catalogo (atacar o proximo alvo, rolar o minimapa...) tambem recebem tecla pela
-- janela de opcoes, e sem isto ficariam gravadas no JSON sem valer nada.
function Keybind.rebindAll()
  KeyBinds:setupAndReset(Keybind.currentPreset, chatKeyOf(Keybind.chatMode))
end

local function unbindAllNamed()
  for _, keybind in pairs(Keybind.defaultKeybinds) do
    if keybind.callbacks then
      Keybind.unbind(keybind.category, keybind.action)
    end
  end
end

--------------------------------------------------------------------------------
-- presets
--------------------------------------------------------------------------------

function Keybind.newPreset(presetName)
  if Keybind.presetToIndex[presetName] then
    return false
  end

  if not Options.createHotkeySet(presetName) then
    return false
  end

  Options.saveData()
  syncPresets()
  loadCustomHotkeys(presetName)

  -- perfil novo comeca com as teclas padrao de todas as acoes registradas
  for _, keybind in pairs(Keybind.defaultKeybinds) do
    seedDefaults(keybind)
  end
  Options.saveData()

  return true
end

function Keybind.copyPreset(fromPreset, toPreset)
  if Keybind.presetToIndex[toPreset] then
    return false
  end

  if not Options.createHotkeySet(toPreset, fromPreset) then
    return false
  end

  Options.saveData()
  syncPresets()

  ensureHotkeysConfig(fromPreset):save()
  local content = g_resources.readFileContents(Keybind.configs.hotkeys[fromPreset]:getFileName())
  g_resources.writeFileContents("/controls/hotkeys/" .. toPreset .. ".otml", content)
  Keybind.configs.hotkeys[toPreset] = g_configs.create("/controls/hotkeys/" .. toPreset .. ".otml")
  loadCustomHotkeys(toPreset)

  return true
end

function Keybind.renamePreset(oldPresetName, newPresetName)
  if not Options.renameHotkeySet(oldPresetName, newPresetName) then
    return false
  end

  Options.saveData()

  local config = ensureHotkeysConfig(oldPresetName)
  local path = config:getFileName()
  config:save()
  Keybind.configs.hotkeys[oldPresetName] = nil

  local content = g_resources.readFileContents(path)
  g_resources.deleteFile(path)
  g_resources.writeFileContents("/controls/hotkeys/" .. newPresetName .. ".otml", content)
  Keybind.configs.hotkeys[newPresetName] = g_configs.create("/controls/hotkeys/" .. newPresetName .. ".otml")

  Keybind.hotkeys[CHAT_MODE.ON][newPresetName] = Keybind.hotkeys[CHAT_MODE.ON][oldPresetName]
  Keybind.hotkeys[CHAT_MODE.OFF][newPresetName] = Keybind.hotkeys[CHAT_MODE.OFF][oldPresetName]
  Keybind.hotkeys[CHAT_MODE.ON][oldPresetName] = nil
  Keybind.hotkeys[CHAT_MODE.OFF][oldPresetName] = nil

  syncPresets()
  return true
end

function Keybind.removePreset(presetName)
  if #Keybind.presets <= 1 then
    return false
  end

  if not Options.removeHotkeySet(presetName) then
    return false
  end

  Options.saveData()

  Keybind.configs.hotkeys[presetName] = nil
  g_configs.unload("/controls/hotkeys/" .. presetName .. ".otml")
  g_resources.deleteFile("/controls/hotkeys/" .. presetName .. ".otml")

  Keybind.hotkeys[CHAT_MODE.ON][presetName] = nil
  Keybind.hotkeys[CHAT_MODE.OFF][presetName] = nil

  syncPresets()
  return true
end

function Keybind.selectPreset(presetName)
  if Keybind.currentPreset == presetName then
    return false
  end

  if not Keybind.presetToIndex[presetName] then
    return false
  end

  for _, hotkey in ipairs(Keybind.hotkeys[Keybind.chatMode][Keybind.currentPreset] or {}) do
    Keybind.unbindHotkey(hotkey.hotkeyId, Keybind.chatMode)
  end

  unbindAllNamed()

  if not Options.setCurrentHotkeySetName(presetName) then
    Keybind.rebindAll()
    return false
  end

  Options.saveData()
  Keybind.currentPreset = presetName

  ensureHotkeysConfig(presetName)
  if not Keybind.hotkeys[Keybind.chatMode][presetName] then
    loadCustomHotkeys(presetName)
  end

  Keybind.rebindAll()

  for _, hotkey in ipairs(Keybind.hotkeys[Keybind.chatMode][presetName] or {}) do
    Keybind.bindHotkey(hotkey.hotkeyId, Keybind.chatMode)
  end

  return true
end

function Keybind.setChatMode(chatMode)
  if Keybind.chatMode == chatMode then
    return
  end

  unbindAllNamed()

  for _, hotkey in ipairs(Keybind.hotkeys[Keybind.chatMode][Keybind.currentPreset] or {}) do
    Keybind.unbindHotkey(hotkey.hotkeyId, Keybind.chatMode)
  end

  if modules.game_walking then
    modules.game_walking.unbindTurnKeys()
  end

  Keybind.chatMode = chatMode
  Options.setChatMode(chatMode == CHAT_MODE.ON)

  Keybind.rebindAll()

  for _, hotkey in ipairs(Keybind.hotkeys[chatMode][Keybind.currentPreset] or {}) do
    Keybind.bindHotkey(hotkey.hotkeyId, chatMode)
  end

  if modules.game_walking then
    modules.game_walking.bindTurnKeys()
  end
end

--------------------------------------------------------------------------------
-- ciclo de vida
--------------------------------------------------------------------------------

function Keybind.init()
  connect(g_game, { onGameStart = Keybind.online, onGameEnd = Keybind.offline })

  Options.ensureLoaded()

  if not Options.profiles or #Options.profiles == 0 then
    for _, name in ipairs({ "Druid", "Knight", "Paladin", "Sorcerer", "Monk" }) do
      Options.createHotkeySet(name)
    end
    Options.setCurrentHotkeySetName("Druid")
    Options.saveData()
  end

  syncPresets()

  if not g_resources.directoryExists("/controls") then
    g_resources.makeDir("/controls")
  end

  if not g_resources.directoryExists("/controls/hotkeys") then
    g_resources.makeDir("/controls/hotkeys")
  end

  loadLegacyOverrides()

  for _, preset in ipairs(Keybind.presets) do
    loadCustomHotkeys(preset)
  end

  -- roda depois que todo modulo ja registrou suas acoes (o carregamento dos
  -- modulos e' sincrono, entao um addEvent cai no fim de tudo): grava o JSON
  -- ja com os defaults semeados e fecha a migracao do otml de uma vez
  addEvent(function()
    Options.saveData()

    if migrationPending then
      migrationPending = false
      legacyConfigs = {}
      g_settings.set(MIGRATION_FLAG, true)
      g_settings.save()
      g_logger.info("[Keybind] teclas migradas do /controls/keybinds para clientoptions.json")
    end

    -- agora que todo modulo registrou, liga o catalogo inteiro de uma vez
    Keybind.rebindAll()
  end)
end

function Keybind.terminate()
  disconnect(g_game, { onGameStart = Keybind.online, onGameEnd = Keybind.offline })

  for _, preset in ipairs(Keybind.presets) do
    if Keybind.configs.hotkeys[preset] then
      Keybind.configs.hotkeys[preset]:save()
    end
  end

  Options.saveData()
  g_settings.save()
end

function Keybind.online()
  for _, hotkey in ipairs(Keybind.hotkeys[Keybind.chatMode][Keybind.currentPreset] or {}) do
    Keybind.bindHotkey(hotkey.hotkeyId, Keybind.chatMode)
  end
end

function Keybind.offline()
  for _, hotkey in ipairs(Keybind.hotkeys[Keybind.chatMode][Keybind.currentPreset] or {}) do
    Keybind.unbindHotkey(hotkey.hotkeyId, Keybind.chatMode)
  end
end

--------------------------------------------------------------------------------
-- hotkeys de item/texto/magia (inalteradas: seguem no otml ate a aba nova)
--------------------------------------------------------------------------------

function Keybind.newHotkey(action, data, primary, secondary, chatMode)
  if not chatMode then
    chatMode = Keybind.chatMode
  end

  local hotkey = {
    action = action,
    data = data,
    primary = primary or "",
    secondary = secondary or ""
  }

  if not Keybind.hotkeys[chatMode][Keybind.currentPreset] then
    Keybind.hotkeys[chatMode][Keybind.currentPreset] = {}
  end

  table.insert(Keybind.hotkeys[chatMode][Keybind.currentPreset], hotkey)

  local hotkeyId = #Keybind.hotkeys[chatMode][Keybind.currentPreset]
  hotkey.hotkeyId = hotkeyId
  ensureHotkeysConfig(Keybind.currentPreset):setNode(chatMode, Keybind.hotkeys[chatMode][Keybind.currentPreset])
  Keybind.configs.hotkeys[Keybind.currentPreset]:save()

  Keybind.bindHotkey(hotkeyId, chatMode)
end

function Keybind.removeHotkey(hotkeyId, chatMode)
  if not chatMode then
    chatMode = Keybind.chatMode
  end

  if not Keybind.hotkeys[chatMode][Keybind.currentPreset] then
    return
  end

  Keybind.unbindHotkey(hotkeyId, chatMode)

  table.remove(Keybind.hotkeys[chatMode][Keybind.currentPreset], hotkeyId)

  local config = ensureHotkeysConfig(Keybind.currentPreset)
  config:clear()

  for id, hotkey in ipairs(Keybind.hotkeys[chatMode][Keybind.currentPreset]) do
    hotkey.hotkeyId = id
    config:setNode(id, hotkey)
  end

  config:save()
end

function Keybind.editHotkey(hotkeyId, action, data, chatMode)
  if not chatMode then
    chatMode = Keybind.chatMode
  end

  Keybind.unbindHotkey(hotkeyId, chatMode)

  local hotkey = Keybind.hotkeys[chatMode][Keybind.currentPreset][hotkeyId]
  hotkey.action = action
  hotkey.data = data

  local config = ensureHotkeysConfig(Keybind.currentPreset)
  config:setNode(chatMode, Keybind.hotkeys[chatMode][Keybind.currentPreset])
  config:save()

  Keybind.bindHotkey(hotkeyId, chatMode)
end

function Keybind.editHotkeyKeys(hotkeyId, primary, secondary, chatMode)
  if not chatMode then
    chatMode = Keybind.chatMode
  end

  Keybind.unbindHotkey(hotkeyId, chatMode)

  local hotkey = Keybind.hotkeys[chatMode][Keybind.currentPreset][hotkeyId]

  if primary ~= nil then
    primary = tostring(primary)
    if primary:len() > 0 then
      primary = retranslateKeyComboDesc(primary)
    end
  end

  if secondary ~= nil then
    secondary = tostring(secondary)
    if secondary:len() > 0 then
      secondary = retranslateKeyComboDesc(secondary)
    end
  end

  hotkey.primary = primary or ""
  hotkey.secondary = secondary or ""

  local config = ensureHotkeysConfig(Keybind.currentPreset)
  config:setNode(chatMode, Keybind.hotkeys[chatMode][Keybind.currentPreset])
  config:save()

  Keybind.bindHotkey(hotkeyId, chatMode)
end

function Keybind.removeAllHotkeys(chatMode)
  if not chatMode then
    chatMode = Keybind.chatMode
  end

  for _, hotkey in ipairs(Keybind.hotkeys[chatMode][Keybind.currentPreset] or {}) do
    Keybind.unbindHotkey(hotkey.hotkeyId)
  end

  Keybind.hotkeys[chatMode][Keybind.currentPreset] = {}

  local config = ensureHotkeysConfig(Keybind.currentPreset)
  config:remove(chatMode)
  config:save()
end

function Keybind.getHotkeyKeys(hotkeyId, preset, chatMode)
  if not chatMode then
    chatMode = Keybind.chatMode
  end
  if not preset then
    preset = Keybind.currentPreset
  end

  local keys = { primary = "", secondary = "" }
  if not Keybind.hotkeys[chatMode][preset] then
    return keys
  end

  local hotkey = Keybind.hotkeys[chatMode][preset][hotkeyId]
  if not hotkey then
    return keys
  end

  local config = ensureHotkeysConfig(preset):getNode(chatMode)
  if not config then
    return keys
  end

  return config[tostring(hotkeyId)] or keys
end

function Keybind.hotkeyCallback(hotkeyId, chatMode)
  if not chatMode then
    chatMode = Keybind.chatMode
  end

  local hotkey = Keybind.hotkeys[chatMode][Keybind.currentPreset][hotkeyId]

  if not hotkey then
    return
  end

  local action = hotkey.action
  local data = hotkey.data

  if action == HOTKEY_ACTION.USE_YOURSELF then
    if g_game.getClientVersion() < 780 then
      local item = g_game.findPlayerItem(data.itemId, data.subType or -1)

      if item then
        g_game.useWith(item, g_game.getLocalPlayer())
      end
    else
      g_game.useInventoryItemWith(data.itemId, g_game.getLocalPlayer(), data.subType or -1)
    end
  elseif action == HOTKEY_ACTION.USE_CROSSHAIR then
    local item = Item.create(data.itemId)

    if g_game.getClientVersion() < 780 then
      item = g_game.findPlayerItem(data.itemId, data.subType or -1)
    end

    if item then
      modules.game_interface.startUseWith(item, data.subType or -1)
    end
  elseif action == HOTKEY_ACTION.USE_TARGET then
    local attackingCreature = g_game.getAttackingCreature()
    if not attackingCreature then
      local item = Item.create(data.itemId)

      if g_game.getClientVersion() < 780 then
        item = g_game.findPlayerItem(data.itemId, data.subType or -1)
      end

      if item then
        modules.game_interface.startUseWith(item, data.subType or -1)
      end

      return
    end

    if attackingCreature:getTile() then
      if g_game.getClientVersion() < 780 then
        local item = g_game.findPlayerItem(data.itemId, data.subType or -1)
        if item then
          g_game.useWith(item, attackingCreature, data.subType or -1)
        end
      else
        g_game.useInventoryItemWith(data.itemId, attackingCreature, data.subType or -1)
      end
    end
  elseif action == HOTKEY_ACTION.EQUIP then
    if g_game.getClientVersion() >= 910 then
      local item = Item.create(data.itemId)

      g_game.equipItem(item)
    end
  elseif action == HOTKEY_ACTION.USE then
    if g_game.getClientVersion() < 780 then
      local item = g_game.findPlayerItem(data.itemId, data.subType or -1)

      if item then
        g_game.use(item)
      end
    else
      g_game.useInventoryItem(data.itemId)
    end
  elseif action == HOTKEY_ACTION.TEXT then
    if modules.game_interface.isChatVisible() then
      modules.game_console.setTextEditText(hotkey.data.text)
    end
  elseif action == HOTKEY_ACTION.TEXT_AUTO then
    if modules.game_interface.isChatVisible() then
      modules.game_console.sendMessage(hotkey.data.text)
    else
      g_game.talk(hotkey.data.text)
    end
  elseif action == HOTKEY_ACTION.SPELL then
    local text = data.words
    if data.parameter then
      text = text .. " " .. data.parameter
    end

    if modules.game_interface.isChatVisible() then
      modules.game_console.sendMessage(text)
    else
      g_game.talk(text)
    end
  end
end

function Keybind.bindHotkey(hotkeyId, chatMode)
  if not chatMode or chatMode ~= Keybind.chatMode then
    return
  end

  if not modules.game_interface then
    return
  end

  local hotkey = Keybind.hotkeys[chatMode][Keybind.currentPreset][hotkeyId]

  if not hotkey then
    return
  end

  local keys = Keybind.getHotkeyKeys(hotkeyId, Keybind.currentPreset, chatMode)
  local gameRootPanel = modules.game_interface.getRootPanel()
  local action = hotkey.action

  hotkey.callback = function() Keybind.hotkeyCallback(hotkeyId, chatMode) end

  local bindsOnKeyDown = action == HOTKEY_ACTION.EQUIP or action == HOTKEY_ACTION.USE or
      action == HOTKEY_ACTION.TEXT or action == HOTKEY_ACTION.TEXT_AUTO

  for _, key in ipairs({ keys.primary, keys.secondary }) do
    if key then
      key = tostring(key)
      if key:len() > 0 then
        if bindsOnKeyDown then
          g_keyboard.bindKeyDown(key, hotkey.callback, gameRootPanel)
        else
          g_keyboard.bindKeyPress(key, hotkey.callback, gameRootPanel)
        end
      end
    end
  end
end

function Keybind.unbindHotkey(hotkeyId, chatMode)
  if not chatMode or chatMode ~= Keybind.chatMode then
    return
  end

  if not modules.game_interface then
    return
  end

  local hotkey = Keybind.hotkeys[chatMode][Keybind.currentPreset][hotkeyId]

  if not hotkey then
    return
  end

  local keys = Keybind.getHotkeyKeys(hotkeyId, Keybind.currentPreset, chatMode)
  local gameRootPanel = modules.game_interface.getRootPanel()
  local action = hotkey.action

  local bindsOnKeyDown = action == HOTKEY_ACTION.EQUIP or action == HOTKEY_ACTION.USE or
      action == HOTKEY_ACTION.TEXT or action == HOTKEY_ACTION.TEXT_AUTO

  for _, key in ipairs({ keys.primary, keys.secondary }) do
    if key then
      key = tostring(key)
      if key:len() > 0 then
        if bindsOnKeyDown then
          g_keyboard.unbindKeyDown(key, hotkey.callback, gameRootPanel)
        else
          g_keyboard.unbindKeyPress(key, hotkey.callback, gameRootPanel)
        end
      end
    end
  end
end
