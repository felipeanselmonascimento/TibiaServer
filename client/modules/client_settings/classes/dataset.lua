-- dataset: o catalogo de opcoes do client -- chave, valor padrao e o efeito real.
--
--   value       valor de fabrica (o tipo dele decide como g_settings le a chave)
--   apply       efeito no jogo. Precisa devolver true; devolver falso recusa o valor
--   tempApply   previa (mexer no controle ja' mostra o efeito, antes do Apply)
--   unsupported opcao que existe na janela do RubinOT mas cujo motor nosso ainda
--               nao tem. Ela guarda o valor normalmente e nao faz nada -- quando o
--               engine ganhar a feature, e' so trocar o flag por um apply.
--
-- As chaves sao as NOSSAS onde ja' existiam (o config.otml dos jogadores e ~24
-- arquivos do client dependem delas); os ids do RubinOT chegam aqui pelo
-- classes/aliases.lua.

local function mapPanel()
    -- o client_options carrega antes do game_interface: no boot isso e' nil
    return modules.game_interface and modules.game_interface.getMapPanel()
end

local function withMapPanel(fn)
    local panel = mapPanel()
    if panel then
        fn(panel)
    end
    return true
end

local function option(key)
    return modules.client_options and modules.client_options.getOption(key)
end

-- opcao que a janela mostra mas o nosso motor ainda nao faz
local function dead(value)
    return { value = value, unsupported = true }
end

-- 'To Rotate Your Character Hold': o walk.lua reamarra as setas com os modificadores
-- marcados. Espera um tick porque o GameOptions so' grava o valor DEPOIS do apply --
-- rebindar aqui dentro leria a caixinha antiga.
local function applyTurnHold()
    addEvent(function()
        if modules.game_walk then
            modules.game_walk.rebindTurnKeys()
        end
    end)
    return true
end

local function soundChannel(channel, fn)
    if not g_sounds then
        return true
    end

    local ch = g_sounds.getChannel(channel)
    if ch then
        fn(ch)
    end
    return true
end

-- escalas de HUD/texto: 0 = automatico (densidade da tela), 1..N = 0.5x por passo
local function scaleValue(value)
    if value == 0 then
        return math.max(g_window.getDisplayDensity(), 1)
    end
    return math.max(value / 2 + 0.5, 1)
end

return {
    --------------------------------------------------------------------------
    -- Controles
    --------------------------------------------------------------------------
    -- classicControl / smartLeftClick / mouseControlMode sao a mesma opcao vista
    -- de tres jeitos (dois checkboxes antigos e um combo). Quem manda e' o combo;
    -- os outros dois existem porque o game_interface le os dois nomes.
    classicControl = {
        value = g_platform.isMobile() and true or false,
        apply = function(value)
            local mode = 0
            if value then
                mode = 1
            elseif option("smartLeftClick") then
                mode = 2
            end

            local options = GameOptions:getOptions()
            options.mouseControlMode.value = mode
            g_settings.set("mouseControlMode", mode)
            GameOptions:updateWidget("mouseControlMode", mode)
            return true
        end
    },
    smartLeftClick = {
        value = false,
        apply = function(value)
            local mode = 0
            if option("classicControl") then
                mode = 1
            elseif value then
                mode = 2
            end

            local options = GameOptions:getOptions()
            options.mouseControlMode.value = mode
            g_settings.set("mouseControlMode", mode)
            GameOptions:updateWidget("mouseControlMode", mode)
            return true
        end
    },
    mouseControlMode = {
        value = 0, -- 0 regular, 1 classic, 2 left smart-click
        apply = function(value)
            local options = GameOptions:getOptions()
            local classic = value == 1
            local smart = value == 2

            options.classicControl.value = classic
            options.smartLeftClick.value = smart
            g_settings.set("classicControl", classic)
            g_settings.set("smartLeftClick", smart)

            GameOptions:updateWidget("classicControl", classic)
            GameOptions:updateWidget("smartLeftClick", smart)
            return true
        end,
        -- o combo de loot acompanha o preset (so' o classic o usa)
        updateWidget = function(widget, value)
            widget:setCurrentOptionByData(value, true)
            if modules.client_settings then
                modules.client_settings.updateLootControlState(widget:getParent(), value)
            end
        end
    },
    lootControlMode = { value = 0 },
    returnDisablesChat = { value = false },
    smartWalk = { value = false },
    autoChaseOverride = { value = true },
    talkOnRightClick = { value = false },
    -- arrastar pilha: 'Move stacks directly' e' a chave antiga (move tudo sem
    -- perguntar, ficou sem controle na janela nova); a caixinha da aba Controls e'
    -- a de baixo -- ligada, Ctrl+arrastar leva a pilha inteira em vez de abrir o
    -- "quantas?". O nome da chave e' novo de proposito: o ctrlDragCheckBox ja' foi
    -- gravado como false no config.otml de quem jogou com ele inerte.
    moveStack = { value = false },
    ctrlDragCompleteStacks = { value = true },
    walkTurnDelay = { value = 100 },
    walkTeleportDelay = { value = 50 },
    walkStairsDelay = { value = 50 },
    hotkeyDelay = { value = 70 },
    hotkeyDelayNative = { value = true },
    alwaysTurnTowardsMoveDirection = { value = true },
    quickAllCorpses = { value = false },
    dash = dead(false),                      -- pre-walking do engine deles
    meleeAttacks = dead(true),
    stowContainer = dead(true),              -- depende do servidor
    containerSortBackpacksFirst = dead(false),
    containerSortRecursive = dead(false),
    containerSortRecursiveShowWarningAgain = dead(false),
    containerMoveToManagedContainerRecursive = dead(false),
    containerMoveToManagedContainerRecursiveWarning = dead(false),
    containerMoveToManagedContainerRecursiveShowWarningAgain = dead(false),
    -- modificadores que giram o personagem com as setas (mais de um pode valer)
    turnHoldCtrl = { value = true, apply = applyTurnHold },
    turnHoldShift = { value = false, apply = applyTurnHold },
    turnHoldAlt = { value = false, apply = applyTurnHold },
    wsadWalking = dead(false),

    --------------------------------------------------------------------------
    -- Console / mensagens
    --------------------------------------------------------------------------
    showStatusMessagesInConsole = { value = true },
    showEventMessagesInConsole = { value = true },
    showInfoMessagesInConsole = { value = true },
    showTimestampsInConsole = { value = true },
    showLevelsInConsole = { value = true },
    showPrivateMessagesInConsole = { value = true },
    showOthersStatusMessagesInConsole = { value = false },
    showPrivateMessagesOnScreen = { value = true },
    showLootMessagesOnScreen = { value = true },
    showHighlightedUnderline = {
        value = false,
        apply = function(value)
            local settings = g_settings.getNode("game_console") or {}
            settings.showHighlightedUnderline = value
            g_settings.setNode("game_console", settings)

            if modules.game_console and modules.game_console.setShowHighlightedUnderline then
                modules.game_console.setShowHighlightedUnderline(value)
            end
            return true
        end
    },
    showLootMessagesInConsole = dead(true),
    showHotkeyMessagesInConsole = dead(true),
    showBoostedMessagesInConsole = dead(true),
    openPrivateMessageInNewTab = dead(true),
    showNpcDialogInNewWindow = dead(true),
    showNPC = dead(true),
    showSpellChat = dead(true),
    showRaidChat = dead(true),
    showMessages = dead(true),
    linkCopyWarning = dead(true),

    --------------------------------------------------------------------------
    -- Interface
    --------------------------------------------------------------------------
    showOutfitsOnList = {
        value = true,
        apply = function(value)
            if CharacterList and CharacterList.updateCharactersAppearances then
                CharacterList.updateCharactersAppearances(value)
            end
            return true
        end
    },
    openMaximized = { value = false },
    showInfoBanner = { value = true },
    showLeftPanel = {
        value = true,
        apply = function(value)
            if not modules.game_interface then return true end
            modules.game_interface.getLeftPanel():setOn(value)
            if modules.game_actionbar and modules.game_actionbar.updateVisibleWidgetsExternal then
                addEvent(function() modules.game_actionbar.updateVisibleWidgetsExternal() end)
            end
            return true
        end
    },
    showLeftExtraPanel = {
        value = false,
        apply = function(value)
            if not modules.game_interface then return true end
            modules.game_interface.getLeftExtraPanel():setOn(value)
            if modules.game_actionbar and modules.game_actionbar.updateVisibleWidgetsExternal then
                addEvent(function() modules.game_actionbar.updateVisibleWidgetsExternal() end)
            end
            return true
        end
    },
    showRightExtraPanel = {
        value = false,
        apply = function(value)
            if not modules.game_interface then return true end
            modules.game_interface.getRightExtraPanel():setOn(value)
            if modules.game_actionbar and modules.game_actionbar.updateVisibleWidgetsExternal then
                addEvent(function() modules.game_actionbar.updateVisibleWidgetsExternal() end)
            end
            return true
        end
    },
    dontStretchShrink = {
        value = false,
        apply = function()
            if modules.game_interface then
                addEvent(function() modules.game_interface.updateStretchShrink() end)
            end
            return true
        end
    },
    crosshair = {
        value = "default",
        apply = function(value)
            return withMapPanel(function(panel)
                local newValue = value ~= "disabled" and value or nil
                panel:setCrosshairTexture(newValue and "/images/game/crosshair/" .. newValue or nil)
            end)
        end
    },
    nativeCursor = {
        value = false,
        apply = function(value)
            if value then
                if option("showAnimatedCursor") then
                    GameOptions:getOptions().showAnimatedCursor.value = false
                    g_settings.set("showAnimatedCursor", false)
                    withMapPanel(function(panel) panel:setCursorAnimations(false) end)
                    GameOptions:updateWidget("showAnimatedCursor", false)
                end

                g_mouse.setUseNativeCursor(true)
                g_mouse.pushCursor("window")
                g_window.restoreMouseCursor()
            else
                g_mouse.setUseNativeCursor(false)
                g_mouse.popCursor("window")
            end
            return true
        end
    },
    showAnimatedCursor = {
        value = true,
        apply = function(value)
            if value and option("nativeCursor") then
                GameOptions:getOptions().nativeCursor.value = false
                g_settings.set("nativeCursor", false)
                g_mouse.popCursor("window")
                GameOptions:updateWidget("nativeCursor", false)
            end

            return withMapPanel(function(panel) panel:setCursorAnimations(value) end)
        end
    },
    enableHighlightMouseTarget = {
        value = true,
        apply = function(value)
            return withMapPanel(function(panel) panel:setDrawHighlightTarget(value) end)
        end
    },
    showDragIcon = { value = true },
    framesRarity = {
        value = "frames",
        event = nil,
        apply = function(value)
            local dataSet = GameOptions:getDataSet("framesRarity")
            if dataSet.event then
                removeEvent(dataSet.event)
            end
            dataSet.event = scheduleEvent(function()
                if modules.game_containers then
                    modules.game_containers.reloadContainers()
                end
                dataSet.event = nil
            end, 100)
            return true
        end
    },
    showExpiryInInvetory = {
        value = true,
        event = nil,
        apply = function()
            local dataSet = GameOptions:getDataSet("showExpiryInInvetory")
            if dataSet.event then
                removeEvent(dataSet.event)
            end
            dataSet.event = scheduleEvent(function()
                if modules.game_inventory then
                    modules.game_inventory.reloadInventory()
                end
                dataSet.event = nil
            end, 100)
            return true
        end
    },
    showExpiryInContainers = {
        value = true,
        event = nil,
        apply = function()
            local dataSet = GameOptions:getDataSet("showExpiryInContainers")
            if dataSet.event then
                removeEvent(dataSet.event)
            end
            dataSet.event = scheduleEvent(function()
                if modules.game_containers then
                    modules.game_containers.reloadContainers()
                end
                dataSet.event = nil
            end, 100)
            return true
        end
    },
    showExpiryOnUnusedItems = { value = true },
    rightJoystick = {
        value = false,
        apply = function(value)
            if not g_platform.isMobile() then return true end

            local joystick = modules.game_joystick and modules.game_joystick.getPanel()
            local shortcuts = modules.game_shortcuts and modules.game_shortcuts.getPanel()
            if not joystick or not shortcuts then return true end

            local left, right = joystick, shortcuts
            if value then
                left, right = shortcuts, joystick
            end

            for panel, side in pairs({ [left] = AnchorLeft, [right] = AnchorRight }) do
                panel:breakAnchors()
                panel:addAnchor(AnchorBottom, "parent", AnchorBottom)
                panel:addAnchor(side, "parent", side)
            end
            return true
        end
    },
    profile = { value = 1 },
    -- layout/paineis extras do client deles
    layout = dead(1),
    leftPanels = dead(0),
    rightPanels = dead(1),
    classicView = dead(true),
    showLeftHorizontalPanel = dead(false),
    showRightHorizontalPanel = dead(false),
    topBar = dead(false),
    statusBars = dead(true),
    customisableBars = dead(true),
    sizeBox = dead(1),
    -- "capturar so' a janela do jogo": lida pelo classes/screenshot.lua, que escolhe
    -- entre g_app.doMapScreenshot e g_app.doScreenshot
    gameWindowScreen = { value = false },
    windowMode = dead(1),
    showMarks = dead(true),
    showOthersMarks = dead(false),
    markTargetVisually = dead(1),
    combatFrames = dead(true),
    pvpFrames = dead(true),
    prestigeEmblem = dead(true),
    trainingProgress = dead(true),
    lootHighlight = dead(true),
    colouriseLootColor = dead(2),
    showSpellPreviewTooltips = dead(true),
    showSpells = dead(true),
    spellsOthers = dead(false),
    actionNewSpells = dead(true),
    storeAskBeforeBuyingProducts = dead(true),
    storeNotification = dead(true),
    quickLogin = dead(false),
    stayLoggedInforSession = dead(false),
    optimiseConnectionStability = dead(false),
    exitlagdebugconfigenabled = dead(true),
    infoBannerDuplicate = dead(true),

    --------------------------------------------------------------------------
    -- HUD (informacao sobre as criaturas)
    --------------------------------------------------------------------------
    displayNames = {
        value = true,
        apply = function(value)
            withMapPanel(function(panel) panel:setDrawNames(value) end)
            if g_gameConfig.isDrawingInformationByWidget() and modules.game_creatureinformation then
                modules.game_creatureinformation.toggleInformation()
            end
            return true
        end
    },
    displayHealth = {
        value = true,
        apply = function(value)
            withMapPanel(function(panel) panel:setDrawHealthBars(value) end)
            if g_gameConfig.isDrawingInformationByWidget() and modules.game_creatureinformation then
                modules.game_creatureinformation.toggleInformation()
            end
            return true
        end
    },
    displayMana = {
        value = true,
        apply = function(value)
            withMapPanel(function(panel) panel:setDrawManaBar(value) end)
            if g_gameConfig.isDrawingInformationByWidget() and modules.game_creatureinformation then
                modules.game_creatureinformation.toggleInformation()
            end
            return true
        end
    },
    displayHarmony = {
        value = true,
        apply = function(value)
            return withMapPanel(function(panel) panel:setDrawHarmony(value) end)
        end
    },
    displayText = {
        value = true,
        apply = function(value)
            g_app.setDrawTexts(value)
            return true
        end
    },
    hudScale = {
        event = nil,
        value = g_platform.isMobile() and 2 or 0,
        apply = function(value)
            local dataSet = GameOptions:getDataSet("hudScale")
            if dataSet.event then
                removeEvent(dataSet.event)
            end
            dataSet.event = scheduleEvent(function()
                g_app.setHUDScale(math.max(value / 2 + 0.5, 1))
                dataSet.event = nil
            end, 250)
            return true
        end
    },
    creatureInformationScale = {
        value = g_platform.isMobile() and 2 or 0,
        apply = function(value)
            g_app.setCreatureInformationScale(scaleValue(value))
            return true
        end
    },
    staticTextScale = {
        value = g_platform.isMobile() and 2 or 0,
        apply = function(value)
            g_app.setStaticTextScale(scaleValue(value))
            return true
        end
    },
    animatedTextScale = {
        value = g_platform.isMobile() and 2 or 0,
        apply = function(value)
            g_app.setAnimatedTextScale(scaleValue(value))
            return true
        end
    },
    -- os arcos de vida/mana em volta do personagem sao o nosso game_healthcircle
    distFromCenScrollbar = {
        value = 0,
        apply = function(value)
            if modules.game_healthcircle then
                modules.game_healthcircle.setDistanceFromCenter(value)
            end
            return true
        end
    },
    opacityScrollbar = {
        -- 75% e o alfa medido no HUD do cliente oficial
        value = 75,
        apply = function(value)
            if modules.game_healthcircle then
                modules.game_healthcircle.setCircleOpacity(value / 100)
            end
            return true
        end
    },
    -- granularidade de HUD que o nosso creatureinformation ainda nao separa
    ownHUDCharacter = dead(true),
    otherHUDCreatures = dead(true),
    showOwnBars = dead(true),
    showOwnHealth = dead(true),
    showOwnMana = dead(true),
    showOwnName = dead(true),
    -- os 5 slots de harmonia do monge (game_healthcircle_monk)
    showHarmony = {
        value = true,
        apply = function(value)
            if modules.game_healthcircle and modules.game_healthcircle.setHarmonyVisible then
                modules.game_healthcircle.setHarmonyVisible(value)
            end
            return true
        end
    },
    -- "Show Arcs": os arcos de vida e mana em volta do personagem. Este e' o unico
    -- controle deles desde que a aba "HP/MP Circle" foi aposentada (o RubinOT nao
    -- tem aquela aba; os arcos moram aqui na HUD).
    --
    -- O padrao e' true de proposito: o motor nasce com o arco LIGADO
    -- ('healthcircle_hpcircle' e' invertido e comeca falso). Um padrao false aqui
    -- apagaria o arco de todo mundo que nunca tocou na opcao -- foi o que
    -- aconteceu, e o Felipe pegou.
    showHealthManaCircle = {
        -- herda o estado que o jogador ja' tinha no painel antigo (chave invertida)
        value = not g_settings.getBoolean('healthcircle_hpcircle'),
        apply = function(value)
            local hc = modules.game_healthcircle
            if hc and hc.setHealthCircle then
                hc.setHealthCircle(value)
                hc.setManaCircle(value)
            end
            return true
        end
    },
    -- distancia do arco ao centro do personagem
    distanceArc = {
        value = g_settings.getNumber('healthcircle_distfromcenter', 25),
        apply = function(value)
            local hc = modules.game_healthcircle
            if hc and hc.setDistanceFromCenter then
                hc.setDistanceFromCenter(value)
            end
            return true
        end
    },
    -- opacidade do arco. Na janela e' 1..100; o motor trabalha em 0..1 (75% e' a
    -- medida tirada do cliente oficial, ver tools/healthcircle/make_arcs.py)
    opacityArc = {
        value = math.floor(g_settings.getNumber('healthcircle_opacity', 0.75) * 100 + 0.5),
        apply = function(value)
            local hc = modules.game_healthcircle
            if hc and hc.setCircleOpacity then
                hc.setCircleOpacity(value / 100)
            end
            return true
        end
    },
    -- INERTE de proposito: por qual metade do arco a harmonia aparece. A arte dos
    -- slots so' existe em /healthcircle/left/ e o client nao tem bind de espelhar
    -- imagem (setFlipDirection), entao nao ha' como desenhar do lado da mana.
    harmonyArcSide = dead(true),
    displayHealthOnTop = dead(false),
    hidePlayerBars = dead(false),
    topHealtManaBar = dead(true),
    showInHudCheckBox = dead(true),
    showInBarCheckBox = dead(true),

    --------------------------------------------------------------------------
    -- Graficos
    --------------------------------------------------------------------------
    vsync = {
        value = true,
        apply = function(value)
            g_window.setVerticalSync(value)
            return true
        end
    },
    showFps = {
        value = false,
        apply = function(value)
            if modules.client_topmenu then
                modules.client_topmenu.setFpsVisible(value)
            end
            return true
        end
    },
    showPing = {
        value = false,
        apply = function(value)
            if modules.client_topmenu then
                modules.client_topmenu.setPingVisible(value)
            end
            return true
        end
    },
    fullscreen = {
        value = false,
        apply = function(value)
            g_window.setFullscreen(value)
            return true
        end
    },
    backgroundFrameRate = {
        value = 501,
        apply = function(value)
            g_app.setMaxFps((value <= 0 or value >= 501) and 0 or value)
            return true
        end
    },
    antialiasingMode = {
        value = 1,
        apply = function(value)
            return withMapPanel(function(panel) panel:setAntiAliasingMode(value) end)
        end
    },
    optimizeFps = {
        value = true,
        apply = function(value)
            g_app.optimize(value)
            return true
        end
    },
    forceEffectOptimization = {
        value = false,
        apply = function(value)
            g_app.forceEffectOptimization(value)
            return true
        end
    },
    drawEffectOnTop = {
        value = false,
        apply = function(value)
            g_app.setDrawEffectOnTop(value)
            return true
        end
    },
    asyncTxtLoading = {
        value = false,
        apply = function(value)
            if g_game.isUsingProtobuf() then
                value = true
            elseif g_app.isEncrypted() then
                return true
            end

            g_app.setLoadingAsyncTexture(value)
            return true
        end
    },
    floorViewMode = {
        value = 1,
        apply = function(value)
            return withMapPanel(function(panel) panel:setFloorViewMode(value) end)
        end
    },
    floorFading = {
        value = 500,
        apply = function(value)
            return withMapPanel(function(panel) panel:setFloorFading(tonumber(value)) end)
        end
    },
    shadowFloorIntensity = {
        value = 30,
        apply = function(value)
            return withMapPanel(function(panel) panel:setShadowFloorIntensity(1 - (value / 100)) end)
        end
    },
    engine = dead(-1),               -- escolha de renderizador (DX/GL) do client deles
    upscaledSprites = dead(1),
    enableShaders = dead(true),
    optimizationLevel = dead(1),

    --------------------------------------------------------------------------
    -- Efeitos
    --------------------------------------------------------------------------
    enableLights = {
        value = true,
        apply = function(value)
            return withMapPanel(function(panel)
                panel:setDrawLights(value and (option("ambientLight") or 100) < 100)
            end)
        end
    },
    ambientLight = {
        value = 100,
        apply = function(value)
            return withMapPanel(function(panel)
                panel:setMinimumAmbientLight(value / 100)
                panel:setDrawLights(option("enableLights") and value < 100)
            end)
        end
    },
    limitVisibleDimension = {
        value = false,
        apply = function(value)
            return withMapPanel(function(panel) panel:setLimitVisibleDimension(value) end)
        end
    },
    floatingEffect = {
        value = false,
        apply = function(value)
            g_map.setFloatingEffect(value)
            return true
        end
    },
    setEffectAlphaScroll = {
        value = 100,
        apply = function(value)
            g_client.setEffectAlpha(value / 100)
            return true
        end
    },
    setMissileAlphaScroll = {
        value = 100,
        apply = function(value)
            g_client.setMissileAlpha(value / 100)
            return true
        end
    },
    setOwnSpellEffectAlphaScroll = {
        value = 100,
        apply = function(value)
            g_client.setOwnSpellEffectAlpha(value / 100)
            return true
        end
    },
    setOtherPlayerSpellEffectAlphaScroll = {
        value = 100,
        apply = function(value)
            g_client.setOtherPlayerSpellEffectAlpha(value / 100)
            return true
        end
    },
    setCreatureSpellEffectAlphaScroll = {
        value = 100,
        apply = function(value)
            g_client.setCreatureSpellEffectAlpha(value / 100)
            return true
        end
    },
    setBossAreaCreatureEffectAlphaScroll = {
        value = 100,
        apply = function(value)
            g_client.setBossAreaCreatureEffectAlpha(value / 100)
            return true
        end
    },
    -- limites e efeitos extras do engine deles
    limitEffects = dead(400),
    maxEffects = dead(false),
    stackEffects = dead(true),
    ignoreSpecialEffects = dead(false),
    textualEffect = dead(true),
    mountTrails = dead(true),
    ownMountTrailsEffects = dead(100),
    otherMountTrailsEffects = dead(100),
    ownAuraEffects = dead(100),
    otherAuraEffects = dead(100),

    --------------------------------------------------------------------------
    -- Som
    --------------------------------------------------------------------------
    enableAudio = {
        value = true,
        apply = function(value)
            if g_sounds then
                g_sounds.setAudioEnabled(value)
            end

            local button = modules.client_settings and modules.client_settings.audioButton
            if button then
                button:setIcon(value and "/images/topbuttons/button_mute_up" or
                    "/images/topbuttons/button_mute_pressed")
            end
            return true
        end
    },
    enableMusicSound = {
        value = true,
        apply = function(value)
            return soundChannel(SoundChannels.Music, function(ch) ch:setEnabled(value) end)
        end
    },
    musicSoundVolume = {
        value = 100,
        apply = function(value)
            return soundChannel(SoundChannels.Music, function(ch) ch:setGain(value / 100) end)
        end
    },
    -- volumes por canal e escolha de device precisam de bindings novos em g_sounds
    masterVolumeScrollBar = dead(10),
    musicVolumeScrollBar = dead(10),
    uiVolumeScrollBar = dead(0),
    uiSounds = dead(true),
    potionSoundEffect = dead(true),
    loginScreenMusic = dead(true),
    deviceSettingCombo = dead("None"),

    --------------------------------------------------------------------------
    -- Action bars
    --------------------------------------------------------------------------
    graphicalCooldown = {
        value = true,
        apply = function()
            if modules.game_actionbar then
                modules.game_actionbar.toggleCooldownOption()
            end
            return true
        end
    },
    cooldownSecond = {
        value = true,
        apply = function()
            if modules.game_actionbar then
                modules.game_actionbar.toggleCooldownOption()
            end
            return true
        end
    },
    showSpellGroupCooldowns = {
        value = true,
        apply = function(value)
            if modules.game_cooldown then
                modules.game_cooldown.setSpellGroupCooldownsVisible(value)
            end
            return true
        end
    },
    actionTooltip = {
        value = true,
        apply = function(value)
            if modules.game_actionbar then
                modules.game_actionbar.updateVisibleOptions("tooltip", value)
            end
            return true
        end
    },
    showSpellParameters = {
        value = true,
        apply = function(value)
            if modules.game_actionbar then
                modules.game_actionbar.updateVisibleOptions("parameter", value)
            end
            return true
        end
    },
    showHKObjectsBars = {
        value = true,
        apply = function(value)
            if modules.game_actionbar then
                modules.game_actionbar.updateVisibleOptions("amount", value)
            end
            return true
        end
    },
    showAssignedHKButton = {
        value = true,
        apply = function(value)
            if modules.game_actionbar then
                modules.game_actionbar.updateVisibleOptions("hotkey", value)
            end
            return true
        end
    },
    -- cada barra so aparece se o grupo dela estiver ligado (allActionBar*)
    actionBarShowBottom1 = {
        value = true,
        apply = function(value)
            if modules.game_actionbar then
                modules.game_actionbar.configureActionBar("actionBarShowBottom1", option("allActionBar13") and value)
            end
            return true
        end
    },
    actionBarShowBottom2 = {
        value = false,
        apply = function(value)
            if modules.game_actionbar then
                modules.game_actionbar.configureActionBar("actionBarShowBottom2", option("allActionBar13") and value)
            end
            return true
        end
    },
    actionBarShowBottom3 = {
        value = false,
        apply = function(value)
            if modules.game_actionbar then
                modules.game_actionbar.configureActionBar("actionBarShowBottom3", option("allActionBar13") and value)
            end
            return true
        end
    },
    actionBarShowLeft1 = {
        value = false,
        apply = function(value)
            if modules.game_actionbar then
                modules.game_actionbar.configureActionBar("actionBarShowLeft1", option("allActionBar46") and value)
            end
            return true
        end
    },
    actionBarShowLeft2 = {
        value = false,
        apply = function(value)
            if modules.game_actionbar then
                modules.game_actionbar.configureActionBar("actionBarShowLeft2", option("allActionBar46") and value)
            end
            return true
        end
    },
    actionBarShowLeft3 = {
        value = false,
        apply = function(value)
            if modules.game_actionbar then
                modules.game_actionbar.configureActionBar("actionBarShowLeft3", option("allActionBar46") and value)
            end
            return true
        end
    },
    actionBarShowRight1 = {
        value = false,
        apply = function(value)
            if modules.game_actionbar then
                modules.game_actionbar.configureActionBar("actionBarShowRight1", option("allActionBar79") and value)
            end
            return true
        end
    },
    actionBarShowRight2 = {
        value = false,
        apply = function(value)
            if modules.game_actionbar then
                modules.game_actionbar.configureActionBar("actionBarShowRight2", option("allActionBar79") and value)
            end
            return true
        end
    },
    actionBarShowRight3 = {
        value = false,
        apply = function(value)
            if modules.game_actionbar then
                modules.game_actionbar.configureActionBar("actionBarShowRight3", option("allActionBar79") and value)
            end
            return true
        end
    },

    -- os tres grupos: ligar/desligar o grupo reaplica as barras dele
    allActionBar13 = {
        value = true,
        apply = function(value)
            if modules.game_actionbar then
                for _, key in ipairs({ "actionBarShowBottom1", "actionBarShowBottom2", "actionBarShowBottom3" }) do
                    modules.game_actionbar.configureActionBar(key, value and option(key))
                end
            end
            return true
        end
    },
    allActionBar46 = {
        value = false,
        apply = function(value)
            if modules.game_actionbar then
                for _, key in ipairs({ "actionBarShowLeft1", "actionBarShowLeft2", "actionBarShowLeft3" }) do
                    modules.game_actionbar.configureActionBar(key, value and option(key))
                end
            end
            return true
        end
    },
    allActionBar79 = {
        value = false,
        apply = function(value)
            if modules.game_actionbar then
                for _, key in ipairs({ "actionBarShowRight1", "actionBarShowRight2", "actionBarShowRight3" }) do
                    modules.game_actionbar.configureActionBar(key, value and option(key))
                end
            end
            return true
        end
    },

    actionBarBottomLocked = { value = false },
    actionBarLeftLocked = { value = false },
    actionBarRightLocked = { value = false },

    -- espelho do modo de chat: quem manda e' o Keybind/Options, aqui e' so o
    -- checkbox das abas de hotkey
    chatModeOn = {
        value = true,
        apply = function(value)
            if modules.game_console then
                modules.game_console.switchChat(value and true or false)
            end
            return true
        end
    },
    autoSwitchPreset = { value = false },
    listKeybindsPanel = { value = 1 },

    --------------------------------------------------------------------------
    -- Screenshots (o engine ja' tem doScreenshot e o evento do servidor; as
    -- chaves ganham efeito junto com a aba, no marco do ScreenShot)
    --------------------------------------------------------------------------
    autoScreenshot = { value = true },
    screenshotLevelUp = { value = true },
    screenshotSkillUp = { value = true },
    screenshotAchievement = { value = true },
    screenshotBestiaryUnlocked = { value = false },
    screenshotBestiaryComplete = { value = false },
    screenshotTreasure = { value = false },
    screenshotValuableLoot = { value = false },
    screenshotBossDefeated = { value = false },
    screenshotDeathPve = { value = true },
    screenshotDeathPvp = { value = false },
    screenshotPlayerKill = { value = false },
    screenshotPlayerKillAssist = { value = false },
    screenshotPlayerAttacking = { value = false },
    screenshotHighestDamage = { value = false },
    screenshotHighestHealing = { value = false },
    screenshotLowHealth = { value = false },
    screenshotGiftOfLife = { value = true },

    --------------------------------------------------------------------------
    -- Clip recorder: sem engine de gravacao de video no nosso client
    --------------------------------------------------------------------------
    clipAutoRecord = dead(false)
}
