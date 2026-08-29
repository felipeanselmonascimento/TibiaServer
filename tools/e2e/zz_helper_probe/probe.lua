-- E2E das duas metades do "Others Tools" do game_helper que nao funcionavam:
--
--   Change Gold    -- helper.lua:2879 chamava `Helper.changeGold()` e o singleton
--                     `Helper` (C++ do client deles) nao existia aqui: erro de Lua
--                     a cada ciclo do routineChecks, zero moeda trocada.
--   Auto Reconnect -- o unico ponto que chamava scheduleAutoReconnect era o
--                     onConnectionError, e o engine do mehah nao o emite quando a
--                     queda e' um EOF limpo (server save/kick/restart, o caso mais
--                     comum). Agora o onGameEnd tambem agenda, menos quando a saida
--                     foi voluntaria (safeLogout/forceLogout).
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_helper_probe.ps1).
-- Requer 100 gold + 100 platinum na backpack do Druid 2 (@test2).

local CHAR = "Druid 2"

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

local function H()
    return modules.game_helper
end

local function countInContainers(itemId, exactCount)
    local n = 0
    for _, container in pairs(g_game.getContainers()) do
        for _, item in pairs(container:getItems()) do
            if item:getId() == itemId and (not exactCount or item:getCount() == exactCount) then
                n = n + 1
            end
        end
    end
    return n
end

-- ===== fase 4: saida voluntaria nao reagenda =====

local reconnectSpy = false
local spyTrace

local function phaseVoluntary()
    local mod = L()

    -- debug.getinfo prova que o safeLogout esta' embrulhado pelo compat (funcao Lua),
    -- e nao mais o bind cru de C++.
    local info = debug.getinfo(g_game.safeLogout)
    rec("logout", "safeLogout-embrulhado", info and info.what == "Lua",
        info and info.what or "sem info")

    reconnectSpy = false
    spyTrace = nil
    mod.scheduleAutoReconnect = function()
        reconnectSpy = true
        spyTrace = spyTrace or debug.traceback("", 2):gsub("%s+", " | ")
    end

    g_game.safeLogout()

    scheduleEvent(function()
        rec("logout", "flag-continua-marcada", g_game.isVoluntaryLogout() == true)
        rec("logout", "voluntario-nao-reagenda", not reconnectSpy and not g_game.isOnline(),
            "spy=" .. tostring(reconnectSpy) .. " online=" .. tostring(g_game.isOnline())
            .. " trace=" .. tostring(spyTrace))
        flush(true)
    end, 3000)
end

-- ===== fase 3: onGameEnd involuntario agenda a reconexao =====

local function phaseReconnect()
    local mod = L()

    rec("reconnect", "isVoluntaryLogout-existe",
        type(g_game.isVoluntaryLogout) == "function")
    rec("reconnect", "comeca-involuntario", g_game.isVoluntaryLogout() == false)

    -- o checkbox do helper grava por personagem; sem isso o executeAutoReconnect
    -- desiste no getAutoReconnect().
    H().toggleReconnect(true)
    rec("reconnect", "checkbox-grava-no-settings", mod.getAutoReconnect(CHAR) == true)

    -- queda involuntaria: chama o onGameEnd real (o mesmo que o engine dispara no
    -- EOF limpo) com o showAgain neutralizado para nao jogar a charlist por cima.
    local origSchedule = mod.scheduleAutoReconnect
    local origShowAgain = mod.CharacterList.showAgain

    reconnectSpy = false
    mod.scheduleAutoReconnect = function()
        reconnectSpy = true
    end
    mod.CharacterList.showAgain = function() end

    local ok, err = pcall(mod.onGameEnd)

    mod.CharacterList.showAgain = origShowAgain
    mod.scheduleAutoReconnect = origSchedule

    rec("reconnect", "onGameEnd-nao-estoura", ok, err)
    rec("reconnect", "queda-reagenda-login", reconnectSpy)

    scheduleEvent(phaseVoluntary, 500)
end

-- ===== fase 2b: conferir a troca =====

local function phaseAfterGold()
    shoot("depois_do_change_gold")

    local gold100 = countInContainers(3031, 100)
    local plat100 = countInContainers(3035, 100)
    local crystal = countInContainers(3043)

    rec("gold", "pilha-de-100-gold-sumiu", gold100 == 0, "restam " .. gold100)
    rec("gold", "pilha-de-100-platinum-sumiu", plat100 == 0, "restam " .. plat100)
    rec("gold", "apareceu-crystal", crystal > 0, "crystal x" .. crystal)

    scheduleEvent(phaseReconnect, 500)
end

-- ===== fase 2: ligar o Change Gold e deixar o helper trabalhar =====

local function phaseGold()
    rec("helper", "Helper-existe", type(Helper) == "table")
    rec("helper", "Helper.changeGold-existe", type(Helper) == "table" and type(Helper.changeGold) == "function")

    local gold100 = countInContainers(3031, 100)
    local plat100 = countInContainers(3035, 100)
    if gold100 == 0 or plat100 == 0 then
        return fail("moedas", "faltou seed: gold100=" .. gold100 .. " platinum100=" .. plat100)
    end

    shoot("antes_do_change_gold")

    -- caminho real: o checkbox liga helperConfig.autoChangeGold e o routineChecks
    -- (1 s) chama autoChangeGold -> Helper.changeGold. Uma moeda por ciclo.
    H().toogleChangeGold(true)
    rec("helper", "checkbox-liga-config", H().helperConfig.autoChangeGold == true)

    scheduleEvent(phaseAfterGold, 6000)
end

-- ===== fase 1b: abrir a backpack =====

local function containerCount()
    local n = 0
    for _ in pairs(g_game.getContainers()) do
        n = n + 1
    end
    return n
end

local function phaseOpenBackpack(tries)
    tries = tries or 0

    if containerCount() > 0 then
        rec("backpack", "container-aberto", true, containerCount() .. " container(s), " .. tries .. " tentativa(s)")
        return scheduleEvent(phaseGold, 1500)
    end

    if tries > 10 then
        return fail("backpack", "backpack nao abriu depois de " .. tries .. " tentativas")
    end

    local player = g_game.getLocalPlayer()
    local bp = player and player:getInventoryItem(InventorySlotBack)
    if not bp then
        return fail("backpack", "sem backpack equipada")
    end
    g_game.open(bp)

    scheduleEvent(function() phaseOpenBackpack(tries + 1) end, 1500)
end

-- ===== fase 1: login =====

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(function() phaseOpenBackpack(0) end, 4000)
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
        if not H() then
            return fail("game_helper", "modulo ausente")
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
