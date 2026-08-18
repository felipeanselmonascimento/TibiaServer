-- Diagnostico: por que os NPCs estao sem o icone de fala/trade sobre a cabeca?
--
-- Loga na @test2 (spawn = templo de Thais, Quentin a poucos SQMs), e registra:
--   * feature GameCreatureIcons (54) ligada?
--   * os PNGs /images/game/npcicons/* existem no PHYSFS?
--   * cada NPC no alcance: getIcon() (byte que veio do servidor)
--   * screenshot para inspecao visual
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_npcicon_probe.ps1);
-- resultado em /probe_results.json no user-dir.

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

local function finish()
    flush(true)
    scheduleEvent(function()
        pcall(function() g_game.safeLogout() end)
    end, 1000)
end

-- ===== fase 2: diagnostico =====

local function phaseCheck()
    local ok54 = g_game.getFeature(54) -- GameCreatureIcons
    rec("feature", "GameCreatureIcons(54)", ok54, tostring(ok54))

    for _, f in ipairs({ "icon_chat", "icon_trade", "icon_quest", "icon_tradequest", "icon_traveler", "icon_hireling" }) do
        local path = "/images/game/npcicons/" .. f .. ".png"
        rec("file", f, g_resources.fileExists(path), path)
    end

    local player = g_game.getLocalPlayer()
    if not player then
        return fail("player", "sem local player")
    end
    local pos = player:getPosition()
    rec("pos", "player", true, pos.x .. "," .. pos.y .. "," .. pos.z)

    local okSpec, specs = pcall(function()
        return g_map.getSpectators(pos, false)
    end)
    if not okSpec then
        return fail("spectators", specs)
    end

    local found = 0
    for _, c in ipairs(specs) do
        if c:isNpc() then
            found = found + 1
            local icon = c:getIcon() or -1
            rec("npc", c:getName(), icon > 0, "getIcon=" .. tostring(icon))
        end
    end
    rec("scan", "npcs", found > 0, found .. " NPCs no alcance")

    -- prova visual: o balao tem que estar desenhado sobre o NPC no shot
    shoot("npcs")
    scheduleEvent(finish, 800)
end

-- ===== fase 1: login @test2 =====

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(phaseCheck, 4000)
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
        rec("login", "characters", true, chars[1].name)
        local c = chars[1]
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
    rec("boot", "init", true, "modulo carregado")
    flush()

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
