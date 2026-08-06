-- Fachada: a implementacao que morava aqui virou o Options global do corelib
-- (client/modules/corelib/options.lua), que agora e' o dono unico do
-- /settings/clientoptions.json -- as hotkeys nomeadas do client passaram a viver
-- no mesmo arquivo, e dois donos gravando por cima um do outro perderia dado.
--
-- As assinaturas continuam iguais, entao o resto do game_actionbar nao mudou.

local ApiJson = {}

ApiJson.loadData = function(file) return Options.loadData(file) end
ApiJson.saveData = function() return Options.saveData() end
ApiJson.createDefaultSettings = function() return Options.createDefaultSettings() end
ApiJson.refreshState = function() return Options.refreshState() end
ApiJson.bootstrap = function() return Options.ensureLoaded() end

ApiJson.getClientOptions = function() return Options.getClientOptions() end
ApiJson.getClientOption = function(key) return Options.getClientOption(key) end
ApiJson.setClientOption = function(key, value) return Options.setClientOption(key, value) end

ApiJson.getMappings = function() return Options.getMappings() end
ApiJson.getMapping = function(barId, buttonId) return Options.getMapping(barId, buttonId) end

ApiJson.createOrUpdateText = function(barId, buttonId, text, sendAutomatic)
    return Options.createOrUpdateText(barId, buttonId, text, sendAutomatic)
end

ApiJson.createOrUpdateAction = function(barId, buttonId, useMode, itemId, itemTier)
    return Options.createOrUpdateAction(barId, buttonId, useMode, itemId, itemTier)
end

ApiJson.createOrUpdatePassive = function(barId, buttonId, passiveId)
    return Options.createOrUpdatePassive(barId, buttonId, passiveId)
end

ApiJson.createOrUpdateSpecialAction = function(barId, buttonId, specialAction)
    return Options.createOrUpdateSpecialAction(barId, buttonId, specialAction)
end

ApiJson.removeAction = function(barId, buttonId) return Options.removeAction(barId, buttonId) end

ApiJson.createOrUpdateMultiAction = function(barId, buttonId, slotIndex, useMode, itemId, itemTier, smartMode)
    return Options.createOrUpdateMultiAction(barId, buttonId, slotIndex, useMode, itemId, itemTier, smartMode)
end

ApiJson.createOrUpdateMultiText = function(barId, buttonId, slotIndex, text, sendAutomatic)
    return Options.createOrUpdateMultiText(barId, buttonId, slotIndex, text, sendAutomatic)
end

ApiJson.removeMultiAction = function(barId, buttonId, slotIndex)
    return Options.removeMultiAction(barId, buttonId, slotIndex)
end

ApiJson.removeHotkey = function(buttonId) return Options.removeActionButtonHotkey(buttonId) end
ApiJson.clearHotkey = function(hotkey) return Options.clearHotkey(hotkey) end
ApiJson.updateActionBarHotkey = function(actionName, hotkey) return Options.updateActionBarHotkey(actionName, hotkey) end

ApiJson.getActionBar = function(barIndex) return Options.getActionBar(barIndex) end
ApiJson.isBarLocked = function(barIndex) return Options.isBarLocked(barIndex) end
ApiJson.setBarLocked = function(barIndex, locked) return Options.setBarLocked(barIndex, locked) end

ApiJson.setBarVisibility = function(barIndex, optionKey, visible, markCreated)
    return Options.setBarVisibility(barIndex, optionKey, visible, markCreated)
end

ApiJson.setCurrentHotkeySetName = function(name) return Options.setCurrentHotkeySetName(name) end
ApiJson.createHotkeySet = function(name, sourceName) return Options.createHotkeySet(name, sourceName) end
ApiJson.renameHotkeySet = function(oldName, newName) return Options.renameHotkeySet(oldName, newName) end
ApiJson.removeHotkeySet = function(name) return Options.removeHotkeySet(name) end

ApiJson.toggleLockGroup = function(optionKey, rangeStart, rangeEnd)
    return Options.toggleLockGroup(optionKey, rangeStart, rangeEnd)
end

ApiJson.hasCurrentHotkeySet = function() return Options.hasCurrentHotkeySet() end
ApiJson.getHotkeyEntries = function(chatMode) return Options.getHotkeyEntries(chatMode) or {} end

return ApiJson
