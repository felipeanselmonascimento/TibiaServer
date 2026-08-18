-- E2E do Cap do inventario: cor e atualizacao do valor.
--
-- Reproduz os dois defeitos relatados em 2026-08-18:
--   (1) Cap verde sem bonus algum -- o 0xA0 de protocolo >=1281 nao traz total
--       cap, mas o parse aplicava setTotalCapacity(0) mesmo assim, e o
--       inventory.lua pinta verde quando total ~= base. Valida que depois de
--       stats chegarem total == base > 0 e a cor NAO e' o verde #44ad25.
--   (2) valor travado (jogar item da backpack no chao e o Cap: nao mudar).
--       Abre a backpack, joga o primeiro item no chao, espera o 0xA0 e valida
--       que o freeCap subiu e o texto do label acompanhou. Depois pega o item
--       de volta.
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_cap_probe.ps1);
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

local function colorHex(c)
    if type(c) == "string" then
        return c
    end
    if type(c) == "table" and c.r then
        return string.format("#%02x%02x%02x", c.r, c.g, c.b)
    end
    return tostring(c)
end

local function capState()
    local inv = modules.game_inventory
    local player = g_game.getLocalPlayer()
    local label = inv and inv.capLabel and inv.capLabel.label
    return {
        freeCap = math.floor(player:getFreeCapacity()),
        totalCap = math.floor(player:getTotalCapacity()),
        baseCap = math.floor(player:getBaseCapacity()),
        text = label and label:getText() or "<sem label>",
        color = label and colorHex(label:getColor()) or "<sem label>"
    }
end

local function fmt(s)
    return string.format("free=%d total=%d base=%d text='%s' color=%s",
        s.freeCap, s.totalCap, s.baseCap, s.text, s.color)
end

local function isGreen(color)
    return string.find(string.lower(color), "44ad25") ~= nil
end

-- ===== fase 3: pegar o item de volta e encerrar =====

local function phasePickBack(droppedId, slot)
    local player = g_game.getLocalPlayer()
    local tile = g_map.getTile(player:getPosition())
    local thing = tile and tile:getTopThing()
    if thing and thing:isItem() and thing:getId() == droppedId then
        pcall(function()
            g_game.move(thing, { x = 65535, y = slot, z = 0 }, thing:getCount())
        end)
        rec("restaura", "pick-back", true, "item " .. droppedId .. " de volta no slot " .. slot)
    else
        rec("restaura", "pick-back", false, "item nao achado no chao (segue no chao)")
    end
    finish()
end

-- ===== fase 2: estado inicial + jogar item equipado no chao =====

local function phaseTests()
    local player = g_game.getLocalPlayer()
    local before = capState()
    shoot("estado_inicial")
    rec("inicial", "estado", true, fmt(before))

    -- (1) verde indevido: depois do login (0xA0 + 0xA1 ja chegaram),
    -- total tem que ser == base e > 0, e a cor nao pode ser o verde de bonus
    rec("inicial", "total-igual-base", before.totalCap > 0 and before.totalCap == before.baseCap,
        fmt(before))
    rec("inicial", "nao-verde", not isGreen(before.color), before.color)
    rec("inicial", "label-bate", before.text == tostring(before.freeCap), fmt(before))

    -- (2) achar um item equipado para jogar no chao (mesmo caminho de peso/0xA0
    -- do "jogar da backpack"; nao depende da janela do container abrir)
    local item, slot
    for s = InventorySlotFirst, InventorySlotLast do
        local it = player:getInventoryItem(s)
        if it and not it:isContainer() then
            item, slot = it, s
            break
        end
    end
    if not item then
        -- so tem a backpack: serve tambem (o peso dela + conteudo some do char)
        item = player:getInventoryItem(InventorySlotBack)
        slot = InventorySlotBack
    end
    if not item then
        return fail("item", "nenhum item equipado para jogar no chao")
    end

    local droppedId = item:getId()
    rec("drop", "item", true, string.format("id=%d slot=%d count=%d",
        droppedId, slot, item:getCount()))
    g_game.move(item, player:getPosition(), item:getCount())

    scheduleEvent(function()
        local after = capState()
        shoot("depois_do_drop")

        -- o freeCap tem que subir (o item pesava algo) e o label acompanhar
        rec("drop", "freecap-subiu", after.freeCap > before.freeCap,
            string.format("antes=%d depois=%d", before.freeCap, after.freeCap))
        rec("drop", "label-acompanhou", after.text == tostring(after.freeCap),
            fmt(after))
        -- com o fix do parse, o 0xA0 do drop nao pode ter zerado o total
        rec("drop", "total-sobrevive", after.totalCap > 0 and after.totalCap == after.baseCap,
            fmt(after))
        rec("drop", "nao-verde", not isGreen(after.color), after.color)

        phasePickBack(droppedId, slot)
    end, 2500)
end

-- ===== fase 1: login @test2 =====

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(phaseTests, 4000)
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
