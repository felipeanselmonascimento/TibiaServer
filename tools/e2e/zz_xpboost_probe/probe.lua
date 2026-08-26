-- E2E dos botoes de XP Boost (skills/topbar) abrindo a loja direto na
-- categoria Premium Services > XP Boost.
--
-- Fluxos testados:
--   1. loja FECHADA: onBoostClick() -> abre a loja, painel de ofertas vira
--      "XP Boost" e a arvore lateral fica com Premium Services expandido e o
--      filho XP Boost destacado (isOn)
--   2. loja ABERTA em outra tela: volta pra Home e clica de novo -> painel
--      volta pra "XP Boost" (caminho do wasSelected/re-request)
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_xpboost_probe.ps1);
-- resultado em /probe_results.json no user-dir.

local CHAR = "Druid 2"
local CATEGORY = "XP Boost"
local PARENT = "Premium Services"

local RESULTS = {}

local function rec(kind, name, ok, detail)
    RESULTS[#RESULTS + 1] = {
        kind = kind,
        name = name,
        ok = ok and true or false,
        detail = detail and tostring(detail) or nil
    }
end

local function flush(done)
    if done then
        RESULTS[#RESULTS + 1] = { kind = "done", name = "done", ok = true }
    end
    pcall(function()
        g_resources.writeFileContents("/probe_results.json", json.encode(RESULTS))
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

local function fail(name, detail)
    rec("fail", name, false, detail)
    shoot("fail_" .. name)
    flush(true)
end

local function L()
    return modules.client_login
end

local function ST()
    return modules.game_store
end

local function finish()
    flush(true)
    scheduleEvent(function()
        pcall(function() g_game.safeLogout() end)
    end, 1000)
end

-- inspeciona a arvore lateral: acha o item do PARENT e o filho CATEGORY
local function sidebarState()
    local win = ST().StoreWindow
    if not win then
        return nil, "StoreWindow nil"
    end

    for _, treeItem in ipairs(win.categories:getChildren()) do
        local text = treeItem.mainButton and treeItem.mainButton.text
        if text and text:getText() == PARENT then
            local panel = treeItem:getChildById("panel")
            if not panel or not panel:isVisible() then
                return nil, "painel de filhos nao visivel"
            end
            for _, child in ipairs(panel:getChildren()) do
                local label = child:getChildById("text")
                if label and label:getText() == CATEGORY then
                    return child:isOn(), "filho achado, on=" .. tostring(child:isOn())
                end
            end
            return nil, "filho '" .. CATEGORY .. "' nao esta na arvore"
        end
    end

    return nil, "'" .. PARENT .. "' nao esta na arvore"
end

local function checkStoreAt(label, nextStep)
    local win = ST().StoreWindow
    rec(label, "loja-visivel", win and win:isVisible(),
        "visible=" .. tostring(win and win:isVisible()))

    local panel = ST().Offers and ST().Offers.displayPanel
    rec(label, "painel-xpboost", panel and panel:getId() == CATEGORY,
        "painel=" .. tostring(panel and panel:getId()))

    local on, detail = sidebarState()
    rec(label, "sidebar-selecionada", on == true, detail)

    shoot(label)
    nextStep()
end

-- ===== fase 2: loja aberta em outra tela -> clicar de novo =====

local function phaseReopen()
    -- volta pra Home sem mexer na arvore (pior caso: filho ainda destacado)
    local ok, err = pcall(function() ST().Store:openHome() end)
    if not ok then
        return fail("openHome", err)
    end

    scheduleEvent(function()
        local panel = ST().Offers and ST().Offers.displayPanel
        rec("reopen", "home-no-painel", panel and panel:getId() == "Home",
            "painel=" .. tostring(panel and panel:getId()))

        local ok2, err2 = pcall(function() modules.game_skills.onBoostClick() end)
        if not ok2 then
            return fail("reopen-click", err2)
        end

        scheduleEvent(function()
            checkStoreAt("reopen", finish)
        end, 2500)
    end, 2500)
end

-- ===== fase 1: loja fechada -> onBoostClick =====
--
-- Alem do estado final, vigia o PRIMEIRO instante em que a janela fica
-- visivel: o painel ja tem que ser o da categoria (a Home nem renderiza) --
-- e a garantia de que o jogador nao ve o flash Home -> XP Boost.

local function phaseClosedClick()
    local win = ST().StoreWindow
    rec("setup", "loja-comeca-fechada", not (win and win:isVisible()),
        "visible=" .. tostring(win and win:isVisible()))
    rec("setup", "helper-existe", ST().Store and type(ST().Store.openToCategory) == "function",
        "type=" .. tostring(ST().Store and type(ST().Store.openToCategory)))

    local ok, err = pcall(function() modules.game_skills.onBoostClick() end)
    if not ok then
        return fail("click", err)
    end

    local polls = 0
    local pollEvent
    pollEvent = cycleEvent(function()
        polls = polls + 1

        local w = ST().StoreWindow
        if w and w:isVisible() then
            removeEvent(pollEvent)

            local panel = ST().Offers and ST().Offers.displayPanel
            local first = panel and panel:getId() or "nil"
            rec("fechada", "sem-flash-de-home", first == CATEGORY,
                "painel-no-1o-instante-visivel=" .. first)

            scheduleEvent(function()
                checkStoreAt("fechada", phaseReopen)
            end, 1500)
        elseif polls > 80 then
            removeEvent(pollEvent)
            fail("fechada-timeout", "loja nao ficou visivel em 8s")
        end
    end, 100)
end

-- ===== fase 0: login =====

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(phaseClosedClick, 6000)
        return
    end
    if tries > 60 then
        return fail("online", "timeout esperando entrar em jogo")
    end
    scheduleEvent(function() waitOnline(tries + 1) end, 1000)
end

local function waitCharacters(tries)
    local chars = L().G.characters
    if chars and #chars > 0 then
        local c
        for _, ch in ipairs(chars) do
            if ch.name == CHAR then
                c = ch
                break
            end
        end
        if not c then
            return fail("characters", CHAR .. " nao esta na charlist")
        end
        rec("login", "characters", true, c.name)
        local ok, err = pcall(function()
            L().CharacterList.doLoginNeutral(c.vocation or 0, {
                worldIp = c.worldIp,
                worldPort = c.worldPort,
                worldName = c.worldName,
                worldId = c.worldId,
                characterName = c.name
            })
        end)
        if not ok then
            return fail("doLoginNeutral", err)
        end
        waitOnline(0)
        return
    end
    if tries > 30 then
        return fail("characters", "timeout esperando charlist")
    end
    scheduleEvent(function() waitCharacters(tries + 1) end, 1000)
end

function init()
    scheduleEvent(function()
        if not L() then
            return fail("client_login", "modulo ausente")
        end
        L().CharacterList.exitLagLoaded = true
        local ok, err = pcall(function()
            L().EnterGame.doLogin("@test2", "test")
        end)
        rec("login", "doLogin", ok, err)
        flush()
        if not ok then
            return fail("doLogin", err)
        end
        waitCharacters(0)
    end, 8000)
end
