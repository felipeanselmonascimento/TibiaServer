-- E2E do Boss Cooldowns (2026-08-27): a janela vinha VAZIA porque o formato do
-- onBossCooldown nao casava e o servidor so' manda bosses ja' mortos. A ponte
-- nova monta o catalogo (Archfoe + 4 Nemesis) do staticdata. Este probe:
--   1. dump das categorias de bosses conhecidos (valida o enum do staticdata)
--   2. confere a janela populada em jogo apos o 0xBD do login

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

local CONHECIDOS = {
    ["drume"] = "archfoe", ["duke krule"] = "archfoe", ["ahau"] = "archfoe",
    ["morgaroth"] = "nemesis", ["gnomevil"] = "bane", ["oodok witchmaster"] = "bane",
    ["goshnar's megalomania"] = "nemesis", ["world devourer"] = "nemesis"
}

local function dumpCategorias()
    local races = g_things.getAllRaces and g_things.getAllRaces() or {}
    rec("staticdata", "total-racas", #races > 0, "racas=" .. #races)
    local bosses, porCat = 0, {}
    for _, r in ipairs(races) do
        if r.boss then
            bosses = bosses + 1
            porCat[r.category] = (porCat[r.category] or 0) + 1
            local esperado = CONHECIDOS[r.name:lower()]
            if esperado then
                rec("categoria", r.name, true,
                    string.format("category=%s hasCategory=%s esperado=%s",
                        tostring(r.category), tostring(r.hasCategory), esperado))
            end
        end
    end
    for _, r in ipairs(races) do
        if r.boss and (r.name:lower():find("ferumbras") or r.raceId == 1969 or r.raceId == 1304 or r.raceId == 1228) then
            rec("ficha", r.name, true, string.format("raceId=%d category=%d", r.raceId, r.category))
        end
    end
    local resumo = {}
    for c, n in pairs(porCat) do resumo[#resumo + 1] = c .. "=" .. n end
    table.sort(resumo)
    rec("staticdata", "bosses", bosses > 0,
        string.format("bosses=%d porCategoria={%s}", bosses, table.concat(resumo, " ")))
end

local function conferirJanela()
    local BC = modules.game_analyser.BossCooldown
    if not BC then
        return fail("bosscooldown", "classe ausente")
    end
    local n = BC.cooldown and #BC.cooldown or 0
    local nw = BC.widgets and #BC.widgets or 0
    -- esperado: 4 Nemesis fixos ("No Cooldown") + Drume semeado com 1h
    rec("janela", "lista-populada", n == 5, "entradas=" .. n .. " widgets=" .. nw)
    local nomes, drume = {}, nil
    for i = 1, n do
        nomes[#nomes + 1] = tostring(BC.cooldown[i].name)
    end
    rec("janela", "nomes", true, table.concat(nomes, ", "))
    for _, w in ipairs(BC.widgets or {}) do
        if tostring(w.name):lower() == "drume" then
            drume = w
        end
    end
    rec("janela", "drume-com-cooldown", drume ~= nil and drume.bossNCooldown:getText():find("min") ~= nil,
        drume and drume.bossNCooldown:getText() or "drume ausente")
    local semCd = 0
    for _, w in ipairs(BC.widgets or {}) do
        if w.bossNCooldown:getText() == "No Cooldown" then
            semCd = semCd + 1
        end
    end
    rec("janela", "nemesis-no-cooldown", semCd == 4, "noCooldown=" .. semCd)
    -- abrir a janela do Boss Cooldowns para o screenshot
    pcall(function()
        local win = BC.window
        if win then win:open() end
    end)
    scheduleEvent(function()
        shoot("janela")
        flush(true)
        scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1000)
    end, 1500)
end

local function entrar()
    local chars = L().G.characters
    if not chars or #chars == 0 then
        return fail("charlist", "sem personagens")
    end
    local c = chars[1]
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
            dumpCategorias()
            flush()
            return scheduleEvent(conferirJanela, 5000)
        end
        if t > 60 then
            return fail("online", "timeout")
        end
        scheduleEvent(function() esperar(t + 1) end, 1000)
    end
    esperar(0)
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
        if not ok then
            return fail("doLogin", err)
        end
        local function esperarLista(t)
            local chars = L().G.characters
            if chars and #chars > 0 then
                return entrar()
            end
            if t > 30 then
                return fail("charlist", "timeout")
            end
            scheduleEvent(function() esperarLista(t + 1) end, 1000)
        end
        esperarLista(0)
    end, 8000)
end
