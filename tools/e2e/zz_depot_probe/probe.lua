-- E2E dos 6 lockers de deposito do templo de Targuna.
--
-- Pergunta: clicar com o botao direito no bau abre o deposito (e com ele o
-- Market)? O reclame do Felipe e' que em Targuna nao abre nada. O mapa esta'
-- igual ao de Thais (chao + counter + locker) e o servidor carrega os 6 como
-- container de deposito, entao a duvida e' o que o CLIENT escolhe no clique e o
-- que o servidor responde.
--
-- Conta @test3, personagem Knight 3, posto em 31941,31899,7 (o unico SQM de pe'
-- na frente do balcao) pelo run_depot_probe.ps1.

local RESULTS = {}
local LOCKERS = {
    { 31940, 31898, 7 }, { 31951, 31898, 7 },
    { 31940, 31900, 7 }, { 31951, 31900, 7 },
    { 31940, 31906, 7 }, { 31940, 31908, 7 },
}

local function rec(kind, name, ok, detail)
    RESULTS[#RESULTS + 1] = {
        kind = kind, name = name, ok = ok and true or false,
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

-- ===== coleta de eventos do servidor =====

local mensagens = {}
local containers = {}

local eventos = {
    onTextMessage = function(mode, text)
        mensagens[#mensagens + 1] = tostring(mode) .. ": " .. tostring(text)
    end,
}

local function descreverTile(pos)
    local tile = g_map.getTile(pos)
    if not tile then return "SEM TILE" end
    local ids = {}
    for _, t in ipairs(tile:getThings()) do
        local id = t:isCreature() and -1 or t:getId()
        ids[#ids + 1] = string.format("%d%s%s%s%s", id,
            t:isGround() and "[ground]" or "",
            t:isOnBottom() and "[bottom]" or "",
            t:isOnTop() and "[top]" or "",
            t:isContainer() and "[container]" or "")
    end
    local top = tile:getTopUseThing()
    return string.format("things=[%s] topUse=%s", table.concat(ids, " "),
        top and tostring(top:getId()) or "nil")
end

-- ===== fase 2: usar cada locker =====

local phaseMarket

local function usar(i)
    if i > #LOCKERS then
        return phaseMarket()
    end
    local p = LOCKERS[i]
    local pos = { x = p[1], y = p[2], z = p[3] }
    local nome = string.format("locker_%d_%d", p[1], p[2])

    rec("tile", nome, true, descreverTile(pos))

    local tile = g_map.getTile(pos)
    if not tile then
        rec("use", nome, false, "tile fora do alcance do client")
        return scheduleEvent(function() usar(i + 1) end, 500)
    end

    local thing = tile:getTopUseThing()
    if not thing then
        rec("use", nome, false, "getTopUseThing devolveu nil")
        return scheduleEvent(function() usar(i + 1) end, 500)
    end

    containers = {}
    mensagens = {}
    local ok, err = pcall(function() g_game.use(thing) end)
    if not ok then
        rec("use", nome, false, "g_game.use estourou: " .. tostring(err))
        return scheduleEvent(function() usar(i + 1) end, 500)
    end

    scheduleEvent(function()
        local abertos = {}
        for _, c in pairs(g_game.getContainers() or {}) do
            abertos[#abertos + 1] = tostring(c:getName())
        end
        local abriu = #abertos > 0
        rec("use", nome, abriu, string.format("usou id %d -> containers=[%s] msgs=[%s]",
            thing:getId(), table.concat(abertos, ", "), table.concat(mensagens, " | ")))
        if abriu then
            shoot(nome)
            -- fecha tudo antes do proximo
            for _, c in pairs(g_game.getContainers() or {}) do
                pcall(function() g_game.close(c) end)
            end
        else
            shoot("sem_abrir_" .. nome)
        end
        scheduleEvent(function() usar(i + 1) end, 800)
    end, 1500)
end

-- ===== fase 3: o icone de Market dentro do locker abre a janela? =====

phaseMarket = function()
    local pos = { x = 31940, y = 31906, z = 7 }
    local tile = g_map.getTile(pos)
    local thing = tile and tile:getTopUseThing()
    if not thing then
        rec("market", "locker", false, "locker de referencia sumiu")
        return flush(true)
    end
    pcall(function() g_game.use(thing) end)

    scheduleEvent(function()
        local locker, market
        for _, c in pairs(g_game.getContainers() or {}) do
            if c:getName():lower():find("locker") then locker = c end
        end
        if not locker then
            rec("market", "abrir_locker", false, "locker nao abriu na fase 3")
            return flush(true)
        end
        local dentro = {}
        for _, it in ipairs(locker:getItems() or {}) do
            dentro[#dentro + 1] = tostring(it:getId())
            if it:getId() == 12903 then market = it end
        end
        rec("market", "conteudo_locker", #dentro > 0, "ids=[" .. table.concat(dentro, " ") .. "]")
        if not market then
            rec("market", "item_market", false, "o item 12903 (market) nao esta dentro do locker")
            shoot("locker_sem_market")
            return flush(true)
        end
        rec("market", "item_market", true, "item 12903 presente")
        pcall(function() g_game.use(market) end)
        scheduleEvent(function()
            local m = modules.game_tibia_market
            local vis = m and m.marketWindow and m.marketWindow:isVisible()
            rec("market", "janela", vis and true or false,
                string.format("marketWindow visivel=%s msgs=[%s]", tostring(vis),
                    table.concat(mensagens, " | ")))
            shoot(vis and "market_aberto" or "market_nao_abriu")
            flush(true)
        end, 2500)
    end, 2000)
end

local function phaseUsar()
    local p = g_game.getLocalPlayer()
    rec("player", "posicao", true, p and string.format("%d,%d,%d",
        p:getPosition().x, p:getPosition().y, p:getPosition().z) or "?")
    shoot("chegada")
    usar(1)
end

-- ===== login =====

local function waitOnline(tries, cb)
    if g_game.isOnline() then
        return scheduleEvent(cb, 5000)
    end
    if tries > 60 then
        return fail("online", "timeout esperando entrar em jogo")
    end
    scheduleEvent(function() waitOnline(tries + 1, cb) end, 1000)
end

local function waitCharacters(tries, cb)
    local chars = L().G.characters
    if chars and #chars > 0 then
        local c
        for _, entry in ipairs(chars) do
            if entry.name == "Knight 3" then c = entry end
        end
        if not c then
            return fail("characters", "Knight 3 nao esta' na charlist")
        end
        local ok, err = pcall(function()
            L().CharacterList.doLoginNeutral(c.vocation or 0, {
                worldIp = c.worldIp, worldPort = c.worldPort,
                worldName = c.worldName, worldId = c.worldId,
                characterName = c.name
            })
        end)
        if not ok then return fail("doLoginNeutral", err) end
        return waitOnline(0, cb)
    end
    if tries > 30 then
        return fail("characters", "timeout esperando charlist")
    end
    scheduleEvent(function() waitCharacters(tries + 1, cb) end, 1000)
end

function init()
    connect(g_game, eventos)
    scheduleEvent(function()
        L().CharacterList.exitLagLoaded = true
        local ok, err = pcall(function()
            L().EnterGame.doLogin("@test3", "test")
        end)
        if not ok then return fail("doLogin", err) end
        waitCharacters(0, phaseUsar)
    end, 3000)
end
