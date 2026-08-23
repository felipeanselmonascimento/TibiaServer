-- E2E do HUD de Monk vazando de um personagem para outro.
--
-- Reproduz o relato de 2026-08-23: entrar com um Monk, deslogar e entrar com um
-- personagem SEM vocacao — na MESMA sessao do client — deixava o segundo com a
-- barra de Monk. A causa e' o `isMonkMode` do game_healthcircle viver a sessao
-- do client, resolvido so no onVocationChange; entrar como None nao dispara esse
-- evento (o LocalPlayer nasce em 0 e o servidor manda 0, valor igual), entao o
-- modo do char anterior sobrevivia.
--
-- Precisa da conta @newhaven com DOIS personagens: "Newborn One" (vocacao 9,
-- Monk) e "Newborn Two" (vocacao 0). Nao basta relogar o mesmo char.

local MONK = "Newborn One"
local NONE = "Newborn Two"

local RESULTS = {}

local function rec(kind, name, ok, detail)
    RESULTS[#RESULTS + 1] = { kind = kind, name = name, ok = ok and true or false,
        detail = detail and tostring(detail) or nil }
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

local function monkMode()
    local m = modules.game_healthcircle
    return m and m.isMonkMode
end

local function entrarCom(nome, apos)
    local chars = L().G.characters
    if not chars then
        return fail("charlist", "sem lista de personagens")
    end
    for _, c in ipairs(chars) do
        if c.name == nome then
            local ok, err = pcall(function()
                L().CharacterList.doLoginNeutral(c.vocation or 0, {
                    worldIp = c.worldIp, worldPort = c.worldPort,
                    worldName = c.worldName, worldId = c.worldId,
                    characterName = c.name
                })
            end)
            if not ok then
                return fail("doLoginNeutral", err)
            end
            local function esperar(t)
                if g_game.isOnline() then
                    return scheduleEvent(apos, 4000)
                end
                if t > 60 then
                    return fail("online", "timeout entrando com " .. nome)
                end
                scheduleEvent(function() esperar(t + 1) end, 1000)
            end
            return esperar(0)
        end
    end
    fail("charlist", "personagem " .. nome .. " nao esta na conta")
end

-- fase 3: o char None nao pode ter herdado o HUD de Monk
local function faseNone()
    shoot("char_none")
    rec("none", "vocacao", g_game.getLocalPlayer():getVocation() == 0,
        "vocation=" .. tostring(g_game.getLocalPlayer():getVocation()))
    rec("none", "sem-barra-de-monk", monkMode() == false,
        "isMonkMode=" .. tostring(monkMode()))
    flush(true)
    scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1000)
end

-- fase 2: sair do Monk e entrar com o None
local function faseTrocar()
    pcall(function() g_game.safeLogout() end)
    local function esperarSair(t)
        if not g_game.isOnline() then
            rec("troca", "deslogou-do-monk", true, "isMonkMode apos sair=" .. tostring(monkMode()))
            return scheduleEvent(function() entrarCom(NONE, faseNone) end, 2000)
        end
        if t > 30 then
            return fail("logout", "nao saiu do Monk")
        end
        scheduleEvent(function() esperarSair(t + 1) end, 1000)
    end
    esperarSair(0)
end

-- fase 1: entrar com o Monk e conferir que o HUD ACENDE
local function faseMonk()
    shoot("char_monk")
    rec("monk", "vocacao", g_game.getLocalPlayer():getVocation() == 5,
        "vocation=" .. tostring(g_game.getLocalPlayer():getVocation()) .. " (clientid do Monk e 5)")
    rec("monk", "barra-de-monk-acesa", monkMode() == true,
        "isMonkMode=" .. tostring(monkMode()))

    -- Estado de serenidade: sozinho na ilha o Monk DEVE estar sereno (a regra do
    -- servidor e' "sem membro de party a vista e sem criatura demais ao lado").
    -- Se o orbe do topbar ficar no -off, ou o servidor nao mandou o MonkData ou
    -- o client nao pintou.
    local player = g_game.getLocalPlayer()
    local sereno = player.isSerene and player:isSerene()
    local orbe = g_ui.getRootWidget():recursiveGetChildById("serenity")
    rec("monk", "serene-no-servidor", sereno == true, "isSerene=" .. tostring(sereno))
    rec("monk", "orbe-do-topbar", orbe ~= nil and orbe:getImageSource():find("serene%-on") ~= nil,
        orbe and orbe:getImageSource() or "widget serenity nao encontrado")
    rec("monk", "harmony", true, "harmony=" .. tostring(player.getHarmony and player:getHarmony()))
    flush()
    scheduleEvent(faseTrocar, 1500)
end

function init()
    scheduleEvent(function()
        if not L() then
            return fail("client_login", "modulo ausente")
        end
        L().CharacterList.exitLagLoaded = true
        local ok, err = pcall(function()
            L().EnterGame.doLogin("@newhaven", "test")
        end)
        rec("login", "doLogin", ok, err)
        flush()
        if not ok then
            return fail("doLogin", err)
        end
        local function esperarLista(t)
            local chars = L().G.characters
            if chars and #chars > 0 then
                return entrarCom(MONK, faseMonk)
            end
            if t > 30 then
                return fail("charlist", "timeout")
            end
            scheduleEvent(function() esperarLista(t + 1) end, 1000)
        end
        esperarLista(0)
    end, 8000)
end
