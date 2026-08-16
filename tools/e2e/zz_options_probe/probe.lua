-- E2E probe da janela de Options. Temporario: roda com TIBIASERVER_DEV=1 e
-- --user-dir isolado, loga na @test2, exercita tudo e grava
-- /probe_results.json + /probe_log.txt + /shots/*.png no user-dir.

local RESULTS = {}
local LOGLINES = {}
local finished = false

local function rec(kind, name, ok, detail)
    RESULTS[#RESULTS + 1] = {
        kind = kind,
        name = name,
        ok = ok and true or false,
        detail = detail and tostring(detail) or nil
    }
end

local function flush()
    pcall(function()
        g_resources.writeFileContents("/probe_results.json", json.encode(RESULTS))
        g_resources.writeFileContents("/probe_log.txt", table.concat(LOGLINES, "\n"))
    end)
end

-- fila sequencial com espacamento (UI precisa de frames entre passos)
local steps = {}
local function push(label, fn, delay)
    steps[#steps + 1] = { label = label, fn = fn, delay = delay or 120 }
end

local function runNext()
    local step = table.remove(steps, 1)
    if not step then
        return
    end
    local ok, err = pcall(step.fn)
    if not ok then
        rec("step-error", step.label, false, err)
    end
    flush()
    scheduleEvent(runNext, step.delay)
end

local function S()
    return modules.client_settings
end

-- ===== testes =====

local function captureLog()
    g_logger.setOnLog(function(level, msg, when)
        -- warning/error sempre; debug so' quando e' o rastro de stub do compat
        if level >= 3 or (msg and msg:find("rubinot_compat: stub", 1, true)) then
            LOGLINES[#LOGLINES + 1] = string.format("[%d] %s", level, msg)
        end
    end)
end

local function shoot(name)
    pcall(function()
        if not g_resources.directoryExists("/shots/") then
            g_resources.makeDir("/shots/")
        end
        g_app.doScreenshot("/shots/" .. name .. ".png")
    end)
end

local function testOpen()
    rec("module", "client_settings", S() ~= nil)
    local ok, err = pcall(function()
        S().toggle()
    end)
    rec("open", "toggle()", ok and S().optionsWindow and S().optionsWindow:isVisible(), err)
end

local function sidebarInfo()
    local w = S().optionsWindow
    local panel = w:recursiveGetChildById("options")
    local ids = {}
    for _, child in ipairs(panel:getChildren()) do
        ids[#ids + 1] = child:getId()
    end
    rec("sidebar", "buttons", #ids > 0, table.concat(ids, ","))
    return panel
end

-- percorre cada botao principal e cada sub-botao, com screenshot
local function pushSidebarWalk()
    -- topologia esperada (validada em runtime contra a sidebar real)
    local topo = {
        { id = "controls", subs = { "generalHotkeys", "actionsHotkeys", "customHotkeys" } },
        { id = "interface", subs = { "hud", "console", "gameWindow", "actionsBars", "controlButtons" } },
        { id = "graphics", subs = { "effects" } },
        { id = "sound", subs = {} },
        { id = "clipRecorder", subs = {} },
        { id = "misc", subs = { "gameplay", "screenshot" } }
    }
    for _, entry in ipairs(topo) do
        push("click:" .. entry.id, function()
            local panel = S().optionsWindow:recursiveGetChildById("options")
            local btn = panel:getChildById(entry.id)
            rec("sidebar-btn", entry.id, btn ~= nil)
            if btn then
                local ok, err = pcall(function()
                    S().onClickOptionButton(btn)
                end)
                rec("panel-open", entry.id, ok, err)
            end
        end, 250)
        push("shot:" .. entry.id, function()
            shoot("panel_" .. entry.id)
        end, 250)
        for _, sub in ipairs(entry.subs) do
            push("click:" .. entry.id .. "/" .. sub, function()
                local panel = S().optionsWindow:recursiveGetChildById("options")
                local btn = panel:getChildById(entry.id)
                if btn then
                    local ok, err = pcall(function()
                        S().onClickOptionButton(btn, sub)
                    end)
                    rec("panel-open", entry.id .. "/" .. sub, ok, err)
                end
            end, 250)
            push("shot:" .. sub, function()
                shoot("panel_" .. sub)
            end, 250)
        end
    end
end

-- todo widget interativo dos paineis: existe no dataset? setTempOption resiste?
local function testWidgets()
    local GameOptions = S().GameOptions
    local dataset = GameOptions:getOptions()
    local seen = {}
    for id, win in pairs(GameOptions.loadedWindows or {}) do
        local widgets = {}
        local function walk(widget)
            for _, child in ipairs(widget:getChildren()) do
                walk(child)
            end
            local style = widget.getStyle and widget:getStyle()
            local class = style and style.__class
            if class == "UICheckBox" or class == "UIComboBox" or class == "UIScrollBar" then
                widgets[#widgets + 1] = { w = widget, class = class }
            end
        end
        walk(win)
        for _, info in ipairs(widgets) do
            local wid = info.w:getId()
            if not seen[wid] then
                seen[wid] = true
                local inDataset = dataset[wid] ~= nil
                local value
                if info.class == "UICheckBox" then
                    value = info.w:isChecked()
                elseif info.class == "UIScrollBar" then
                    value = info.w:getValue()
                else
                    value = info.w.currentIndex or 1
                end
                -- reaplica o valor atual pela mesma rota do onCheckChange/onValueChange
                local ok, err = pcall(function()
                    S().setTempOption(wid, value)
                end)
                rec("widget", id .. "." .. wid .. " (" .. info.class .. (inDataset and "" or ", SEM dataset") .. ")", ok, err)
            end
        end
    end
end

-- cadeia de apply de TODAS as opcoes do dataset (reaplica o valor atual;
-- pega erro de runtime em cada apply sem alterar estado)
local function testApplies()
    local GameOptions = S().GameOptions
    for id, data in pairs(GameOptions:getOptions()) do
        if data.apply then
            local ok, err = pcall(function()
                GameOptions:setOption(id, data.value)
            end)
            rec("apply", id, ok, err)
        end
    end
end

-- deteccao de autostub (funcao nova a cada acesso = stub do rubinot_compat)
local function testStubs()
    local checks = {
        { "g_client", g_client, { "setBossEffectAlpha", "setMonsterEffectAlpha", "setOtherEffectAlpha",
            "setOthersAuraEffectAlpha", "setOthersMountEffectAlpha", "setOwnerAuraEffectAlpha",
            "setOwnerEffectAlpha", "setOwnerMountEffectAlpha", "setIgnoreSpecialEffects" } }
    }
    for _, c in ipairs(checks) do
        local label, obj, names = c[1], c[2], c[3]
        for _, n in ipairs(names) do
            local isStub = obj[n] ~= obj[n]
            rec("stub", label .. "." .. n, not isStub, isStub and "autostub (sem efeito)" or "bind real")
        end
    end
    -- binds fixos: no-op conhecido se a funcao mora no rubinot_compat (sem como
    -- detectar em runtime; a lista estatica cobre) -- registra existencia
    -- lista de pares {nome, valor} (tabela com valor nil sumia com a chave e o
    -- exportAllOptions ausente nem era registrado na 1a rodada)
    local fixed = {
        { "g_resources.exportAllOptions", g_resources.exportAllOptions },
        { "g_resources.importConfigData", g_resources.importConfigData },
        { "g_map.setArcDistance", g_map.setArcDistance },
        { "g_game.enableTimerInvetory", g_game.enableTimerInvetory },
        { "g_game.setFramingTarget", g_game.setFramingTarget },
        { "UIMap.setDrawOwnName", UIMap and UIMap.setDrawOwnName },
        { "UIMap.setDrawOwnHealth", UIMap and UIMap.setDrawOwnHealth },
        { "UIMap.setDrawOwnManaBar", UIMap and UIMap.setDrawOwnManaBar },
        { "UIMap.setDrawOwnBars", UIMap and UIMap.setDrawOwnBars },
        { "UIMap.setDrawNpcIcon", UIMap and UIMap.setDrawNpcIcon },
        { "UIItem.setDurationContext", UIItem and UIItem.setDurationContext },
        { "g_game.enableTimerContainer", g_game.enableTimerContainer },
        { "g_game.enableTimerUnnused", g_game.enableTimerUnnused },
        { "g_map.setLimitEffects", g_map.setLimitEffects },
        { "g_map.enableStackEffects", g_map.enableStackEffects },
        { "g_game.setMaxPreWalkingSteps", g_game.setMaxPreWalkingSteps },
        { "g_game.setFramingTarget", g_game.setFramingTarget },
        { "g_app.setSmooth", g_app.setSmooth }
    }
    for _, pair in ipairs(fixed) do
        -- what == "C" e' bind de verdade; "Lua" e' stub/shim do rubinot_compat
        local kind = type(pair[2])
        if kind == "function" and debug and debug.getinfo then
            local info = debug.getinfo(pair[2], "S")
            kind = kind .. "/" .. (info and info.what or "?")
        end
        rec("exists", pair[1], pair[2] ~= nil, kind)
    end
end

-- botoes Reset de cada painel: abre a confirmacao e cancela
local function pushResetTests()
    local resets = { "resetControls", "resetInterface", "resetHud", "resetConsole", "resetGameWindow",
        "resetActionBars", "resetControl", "resetGraphics", "resetEffects", "resetScreenshotOptions" }
    for _, fn in ipairs(resets) do
        push("reset:" .. fn, function()
            local f = S()[fn]
            if type(f) ~= "function" then
                rec("reset", fn, false, "funcao inexistente")
                return
            end
            local ok, err = pcall(f)
            rec("reset", fn, ok, err)
        end, 200)
        push("reset-dismiss:" .. fn, function()
            -- fecha a caixa de confirmacao (se abriu) pelo caminho do Cancel.
            -- resetControls/Interface/Hud/Console/GameWindow/ActionBars guardam
            -- a caixa em presetWindow; os demais em resetWindow.
            local rw = S().presetWindow or S().resetWindow
            if rw and not rw:isDestroyed() then
                local cancel
                local function find(widget)
                    for _, child in ipairs(widget:getChildren()) do
                        find(child)
                        if child:getText() == "Cancel" or child:getText() == tr("Cancel") then
                            cancel = child
                        end
                    end
                end
                find(rw)
                if cancel and cancel.onClick then
                    pcall(function() cancel:onClick() end)
                else
                    pcall(function() rw:destroy() end)
                    pcall(function() S().optionsWindow:show() end)
                end
                rec("reset-box", fn, true, cancel and "cancelado" or "destruido na marra")
            else
                rec("reset-box", fn, false, "confirmacao nao abriu")
            end
        end, 300)
    end
end

-- handlers de onClick citados pelos .otui precisam existir
local function testHandlers()
    local names = { "onApplyOptions", "setupOkButton", "closeOptions", "repairButton", "setTempOption",
        "setOption", "getOption", "onChatOnCheck", "onChatOffCheck", "onSearchHotkey", "onSetupProfile",
        "onChangeProfile", "onCreateProfile", "onCopyProfile", "onRenameProfile", "onRemoveProfile",
        "onDisplayControlButton", "onHideControlButton", "onMoveControlButton", "resetAction",
        "openScreenshotFolder", "harmonyArcSide", "ActionHotkey" }
    for _, n in ipairs(names) do
        rec("handler", "client_settings." .. n, S()[n] ~= nil, type(S()[n]))
    end
    rec("handler", "client_settings.Import13.importControls",
        S().Import13 and type(S().Import13.importControls) == "function")
end

-- Apply / Ok / Cancel da janela
local function pushWindowButtons()
    push("apply", function()
        local ok, err = pcall(function()
            S().onApplyOptions()
        end)
        rec("window-btn", "Apply", ok, err)
    end, 300)
    push("ok", function()
        local ok, err = pcall(function()
            S().setupOkButton()
        end)
        rec("window-btn", "Ok", ok and not S().optionsWindow:isVisible(), err)
    end, 300)
    push("reopen", function()
        pcall(function() S().toggle() end)
        rec("window-btn", "reopen", S().optionsWindow:isVisible())
    end, 300)
    push("cancel", function()
        local ok, err = pcall(function()
            S().closeOptions()
        end)
        rec("window-btn", "Cancel", ok and not S().optionsWindow:isVisible(), err)
    end, 300)
end

-- prova visual dos binds novos: janela fechada, HUD do proprio off/on
local function pushHudVisualCheck()
    local ids = { "showOwnName", "showOwnHealth", "showOwnMana", "displayNames", "displayHealth" }
    push("hud-close", function()
        pcall(function() S().closeOptions() end)
    end, 400)
    push("hud-off", function()
        local GO = S().GameOptions
        for _, id in ipairs(ids) do
            local ok, err = pcall(function()
                GO:setOption(id, false)
            end)
            rec("hud-toggle", id .. "=false", ok, err)
        end
    end, 600)
    push("shot:hud_off", function()
        shoot("hud_off")
    end, 400)
    push("hud-on", function()
        local GO = S().GameOptions
        for _, id in ipairs(ids) do
            local ok, err = pcall(function()
                GO:setOption(id, true)
            end)
            rec("hud-toggle", id .. "=true", ok, err)
        end
    end, 600)
    push("shot:hud_on", function()
        shoot("hud_on")
    end, 400)
    push("hud-reopen", function()
        pcall(function() S().toggle() end)
    end, 400)
end

-- arcos de vida/mana (Show Arcs): liga, ajusta distancia/opacidade/estilo,
-- screenshot em cada estado, desliga
local function pushArcsCheck()
    push("arcs-close", function()
        pcall(function() S().closeOptions() end)
        rec("arcs", "module", modules.game_healthcircle ~= nil)
    end, 300)
    push("arcs-on", function()
        local GO = S().GameOptions
        local ok, err = pcall(function()
            GO:setOption("showHealthManaCircle", true)
        end)
        rec("arcs", "showHealthManaCircle=true", ok, err)
    end, 600)
    push("shot:arcs_on", function()
        shoot("arcs_on")
    end, 300)
    push("arcs-tune", function()
        local GO = S().GameOptions
        for id, v in pairs({ distanceArc = 25, opacityArc = 100, sizeBox = 3 }) do
            local ok, err = pcall(function()
                GO:setOption(id, v)
            end)
            rec("arcs", id .. "=" .. tostring(v), ok, err)
        end
    end, 600)
    push("shot:arcs_tuned", function()
        shoot("arcs_tuned")
    end, 300)
    push("arcs-restore", function()
        local GO = S().GameOptions
        for id, v in pairs({ distanceArc = 15, opacityArc = 70, sizeBox = 2, showHealthManaCircle = false }) do
            local ok, err = pcall(function()
                GO:setOption(id, v)
            end)
            rec("arcs", "restore " .. id, ok, err)
        end
    end, 600)
    push("shot:arcs_off", function()
        shoot("arcs_off")
    end, 300)
    push("arcs-reopen", function()
        pcall(function() S().toggle() end)
    end, 300)
end

-- rodada de opcoes novas: exercita valores ALTERNATIVOS (nao so reaplicar o
-- atual) e restaura
local function pushFeaturesCheck()
    local plan = {
        { id = "dash", alt = true, back = false },
        { id = "antialiasing", alt = 3, back = 3 },
        { id = "markTargetVisually", alt = 2, back = 1 },
        { id = "timeInventory", alt = false, back = true },
        { id = "timeContainers", alt = false, back = true },
        { id = "timeUnnused", alt = false, back = true },
        { id = "stackEffects", alt = false, back = true },
        { id = "maxEffects", alt = true, back = false },
        { id = "limitEffects", alt = 100, back = 400 },
        { id = "showNPC", alt = false, back = true }
    }
    push("features", function()
        local GO = S().GameOptions
        for _, p in ipairs(plan) do
            local ok, err = pcall(function()
                GO:setOption(p.id, p.alt)
            end)
            rec("feature", p.id .. "=" .. tostring(p.alt), ok, err)
        end
        -- asserts de estado com os valores ALT aplicados (pega shim morto por
        -- guard errado, como o do auto-stub do g_game)
        rec("feature", "walkMaxSteps==2 (dash on)", g_game.getWalkMaxSteps() == 2,
            tostring(g_game.getWalkMaxSteps()))
        rec("feature", "limitEffects==100", g_map.getLimitEffects() == 100,
            tostring(g_map.getLimitEffects()))
        rec("feature", "timerInventory off", g_game.isTimerInventoryEnabled() == false)
    end, 400)
    push("features-restore", function()
        local GO = S().GameOptions
        for _, p in ipairs(plan) do
            local ok, err = pcall(function()
                GO:setOption(p.id, p.back)
            end)
            rec("feature", "restore " .. p.id, ok, err)
        end
        -- estado C++ refletiu?
        rec("feature", "walkMaxSteps==1 (dash off)", g_game.getWalkMaxSteps() == 1,
            tostring(g_game.getWalkMaxSteps()))
        rec("feature", "limitEffects==400", g_map.getLimitEffects and g_map.getLimitEffects() == 400,
            tostring(g_map.getLimitEffects and g_map.getLimitEffects()))
        rec("feature", "timerInventory on", g_game.isTimerInventoryEnabled and g_game.isTimerInventoryEnabled() == true)
    end, 400)
end

-- mark target: ataca a criatura mais proxima (se houver), screenshot do
-- frame+highlight, cancela
local function pushTargetMarkCheck()
    push("target-close", function()
        pcall(function() S().closeOptions() end)
    end, 300)
    push("target-attack", function()
        local target
        pcall(function()
            local player = g_game.getLocalPlayer()
            local mapPanel = modules.game_interface.getMapPanel()
            local specs = mapPanel and mapPanel:getSpectators() or {}
            for _, c in ipairs(specs) do
                if not c:isLocalPlayer() and not c:isPlayer() and not c:isNpc() then
                    target = c
                    break
                end
            end
        end)
        if target then
            local ok, err = pcall(function()
                g_game.attack(target)
            end)
            rec("target", "attack " .. (target and target:getName() or "?"), ok, err)
        else
            rec("target", "attack", true, "sem criatura por perto (pulado)")
        end
    end, 700)
    push("shot:target_mark", function()
        shoot("target_mark")
    end, 300)
    push("target-cancel", function()
        pcall(function() g_game.cancelAttack() end)
    end, 200)
    push("target-reopen", function()
        pcall(function() S().toggle() end)
    end, 300)
end

-- Colourise Loot Value: cicla os 3 modos e valida a moldura num widget
-- sintetico (plate armor 3357 tem preco de NPC no proprio appearances)
local function pushLootValueCheck()
    push("loot-states", function()
        local GO = S().GameOptions
        for _, v in ipairs({ 1, 2, 3 }) do
            local ok, err = pcall(function()
                GO:setOption("colouriseLootColor", v)
            end)
            rec("loot", "colouriseLootColor=" .. v, ok, err)
        end
        rec("loot", "estado==2 (Corners)", _G.ElyseraLootValueState == 2, tostring(_G.ElyseraLootValueState))
        pcall(function()
            GO:setOption("colouriseLootColor", 2)
        end)
    end, 300)
    push("loot-synthetic", function()
        local ok, err = pcall(function()
            local w = g_ui.createWidget("Item", g_ui.getRootWidget())
            w:setVirtual(true)
            local item = Item.create(3357)
            w:setItem(item)
            modules.game_containers.applyLootValueFrame(w, item)
            local frame = w:getChildById("lootValueFrame")
            rec("loot", "moldura no plate armor", frame ~= nil and frame:isVisible(),
                frame and "overlay ok" or "overlay nao criado")
            w:destroy()
        end)
        if not ok then
            rec("loot", "synthetic", false, err)
        end
    end, 300)
end

local function pushFinish()
    push("finish", function()
        finished = true
        rec("done", "probe", true)
        flush()
        g_logger.error("OPTIONS_PROBE_DONE results=" .. tostring(#RESULTS))
        scheduleEvent(function()
            pcall(function() g_game.safeLogout() end)
            scheduleEvent(function() g_app.exit() end, 2500)
            -- na 1a rodada o g_app.exit() nao derrubou o processo (ficou 25 min
            -- vivo ate' ser morto por PID); ultima instancia: os.exit
            scheduleEvent(function()
                if os and os.exit then
                    os.exit(0)
                end
            end, 8000)
        end, 500)
    end, 500)
end

local function startTests()
    captureLog()
    push("open", testOpen, 400)
    push("sidebar", sidebarInfo, 200)
    pushSidebarWalk()
    push("widgets", testWidgets, 300)
    push("applies", testApplies, 400)
    push("stubs", testStubs, 100)
    push("handlers", testHandlers, 100)
    pushHudVisualCheck()
    pushArcsCheck()
    pushFeaturesCheck()
    pushTargetMarkCheck()
    pushLootValueCheck()
    pushResetTests()
    pushWindowButtons()
    pushFinish()
    runNext()
end

-- ===== login =====

local function waitOnline(tries)
    if g_game.isOnline() then
        scheduleEvent(startTests, 4000)
        return
    end
    if tries > 60 then
        rec("login", "online", false, "timeout")
        flush()
        g_app.exit()
        return
    end
    scheduleEvent(function() waitOnline(tries + 1) end, 1000)
end

local function waitCharacters(tries)
    local L = modules.client_login
    local chars = L.G.characters
    if chars and #chars > 0 then
        local c = chars[1]
        rec("login", "characters", true, c.name)
        local ok, err = pcall(function()
            L.CharacterList.doLoginNeutral(c.vocation or 0, {
                worldIp = c.worldIp,
                worldPort = c.worldPort,
                worldName = c.worldName,
                worldId = c.worldId,
                characterName = c.name
            })
        end)
        if not ok then
            rec("login", "doLoginNeutral", false, err)
            flush()
        end
        waitOnline(0)
        return
    end
    if tries > 30 then
        rec("login", "characters", false, "timeout")
        flush()
        g_app.exit()
        return
    end
    scheduleEvent(function() waitCharacters(tries + 1) end, 1000)
end

function init()
    scheduleEvent(function()
        local L = modules.client_login
        if not L then
            rec("login", "client_login", false, "modulo ausente")
            flush()
            return
        end
        L.CharacterList.exitLagLoaded = true
        local ok, err = pcall(function()
            L.EnterGame.doLogin("@test2", "test")
        end)
        rec("login", "doLogin", ok, err)
        flush()
        waitCharacters(0)
    end, 8000)
end

function terminate()
end
