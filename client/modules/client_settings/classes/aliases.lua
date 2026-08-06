-- De/para entre o vocabulario do RubinOT (os ids dos widgets nas abas portadas) e
-- o das nossas chaves, que ja estao gravadas no config.otml dos jogadores e sao
-- lidas por ~24 arquivos do client.
--
-- A regra: a NOSSA chave e' a canonica. O id do widget pode ser o deles; o
-- getOption/setOption resolve pelo alias, entao ninguem precisa renomear nada --
-- nem os callsites antigos, nem os .otui portados.

return {
    -- controles / mouse
    nativeMouseCursor = "nativeCursor",
    highlightThingsUnderCursor = "enableHighlightMouseTarget",
    lootControl = "lootControlMode",
    ctrlDragCheckBox = "ctrlDragCompleteStacks",
    ctrlCheckBox = "turnHoldCtrl",
    shiftCheckBox = "turnHoldShift",
    altCheckBox = "turnHoldAlt",
    wsadWalking = "smartWalk",
    turnDelay = "walkTurnDelay",
    walkCtrlTurnDelay = "walkStairsDelay",
    walkFirstStepDelay = "walkTeleportDelay",

    -- graficos
    antialiasing = "antialiasingMode",
    noFrameCheckBox = "vsync",
    optimizationLevel = "optimizeFps",
    cacheMap = "asyncTxtLoading",

    -- efeitos: mesma coisa, nome diferente (o valor e' 0..100 dos dois lados)
    ownSpellEffects = "setOwnSpellEffectAlphaScroll",
    otherSpellEffects = "setOtherPlayerSpellEffectAlphaScroll",
    creatureSpellEffects = "setCreatureSpellEffectAlphaScroll",
    bossAreaEffectLimit = "setBossAreaCreatureEffectAlphaScroll",
    opacityEffects = "setEffectAlphaScroll",

    -- itens com validade
    timeInventory = "showExpiryInInvetory",
    timeContainers = "showExpiryInContainers",
    timeUnnused = "showExpiryOnUnusedItems",

    -- console
    showSecondTimestampsInConsole = "showTimestampsInConsole",
    showStatusOthersMessagesInConsole = "showOthersStatusMessagesInConsole",

    -- HUD / arcos (o nosso game_healthcircle faz o mesmo que os arcos deles)
    opacityArc = "opacityScrollbar",
    distanceArc = "distFromCenScrollbar",

    -- action bar
    actionbarLock = "actionBarBottomLocked",
    showCooldown = "showSpellGroupCooldowns",

    -- hotkeys
    autoSwitchHotkey = "autoSwitchPreset",

    -- interface
    infoBanner = "showInfoBanner",
    containerPanel = "openMaximized"
}
