-- E2E do evento The Lightbearer (Temple of Light, 8.54). Loga na @test2 com o
-- Knight 2 (runner poe o char ao lado do Lucius de Yalahar, grupo god, storages
-- 42504-42506 e kv zerados) e roda: /lightbearer start -> viagem com o Lucius ->
-- tocha no templo -> acende 2 bacias (Dwacatra e Plains of Havoc) -> status ->
-- /lightbearer win -> estatua (trofeu de prata) -> e2e-golden -> estatua de novo
-- (ouro + crown) -> start/fail (Eclipse Knights no lado ruim) -> tocha com evento
-- inativo. Armadilhas ja pagas: abrir a mochila (findPlayerItem nao ve container
-- fechado) e falar com NPC pos-greet por TALKTYPE_PRIVATE_PN.

local RESULTS = {}
local MESSAGES = {}
local NPC_TALK = {}

local POS = {
    lucius_yalahar = { x = 32893, y = 31089, z = 7 },
    temple_arrival = { x = 31984, y = 32044, z = 7 },
    lucius_temple = { x = 31971, y = 32047, z = 6 },
    basin_dwacatra = { x = 32599, y = 31899, z = 14 },
    stand_dwacatra = { x = 32600, y = 31900, z = 14 },
    basin_poh = { x = 32829, y = 32355, z = 7 },
    stand_poh = { x = 32830, y = 32356, z = 7 },
    statue = { x = 31975, y = 32040, z = 6 },
    stand_statue = { x = 31975, y = 32041, z = 6 },
    bad_side = { x = 31950, y = 32063, z = 7 },
}

local function rec(kind, name, ok, detail)
    RESULTS[#RESULTS + 1] = { kind = kind, name = name, ok = ok and true or false,
        detail = detail and tostring(detail) or nil }
end

local function flush(done)
    if done then
        RESULTS[#RESULTS + 1] = { kind = "done", name = "done", ok = true }
    end
    local okEnc, payload = pcall(json.encode, RESULTS)
    if not okEnc then
        local parts = {}
        for _, r in ipairs(RESULTS) do
            local d = tostring(r.detail or ""):gsub('[%c"\\]', " ")
            parts[#parts + 1] = string.format('{"kind":"%s","name":"%s","ok":%s,"detail":"%s"}', r.kind, r.name, tostring(r.ok), d)
        end
        payload = "[" .. table.concat(parts, ",") .. "]"
    end
    pcall(g_resources.writeFileContents, "/probe_results.json", payload)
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
    scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1500)
end

local function L()
    return modules.client_login
end

local function onTextMessage(mode, text)
    MESSAGES[#MESSAGES + 1] = tostring(text)
    if #MESSAGES > 80 then
        table.remove(MESSAGES, 1)
    end
end

local function onTalk(name, level, mode, text, channelId, pos)
    NPC_TALK[#NPC_TALK + 1] = tostring(name) .. ": " .. tostring(text)
    if #NPC_TALK > 40 then
        table.remove(NPC_TALK, 1)
    end
end

local function msgHas(list, needle)
    for _, m in ipairs(list) do
        if m:find(needle, 1, true) then
            return true
        end
    end
    return false
end

local function myPos()
    local p = g_game.getLocalPlayer()
    return p and p:getPosition() or { x = 0, y = 0, z = 0 }
end

local function posStr(p)
    return string.format("%d,%d,%d", p.x, p.y, p.z)
end

local function at(pos, tol)
    tol = tol or 0
    local me = myPos()
    return me.z == pos.z and math.abs(me.x - pos.x) <= tol and math.abs(me.y - pos.y) <= tol
end

local function say(text)
    pcall(function() g_game.talk(text) end)
end

local function npcSay(name, text)
    local ok = pcall(function() g_game.talkPrivate(MessageModes.NpcTo, name, text) end)
    if not ok then
        say(text)
    end
end

local function goPos(pos)
    say(string.format("/pos %d, %d, %d", pos.x, pos.y, pos.z))
end

local function countByName(name)
    local n = 0
    for _, c in ipairs(g_map.getSpectators(myPos(), false) or {}) do
        if c:isMonster() and c:getName():lower() == name:lower() then
            n = n + 1
        end
    end
    return n
end

local function hasItem(id)
    return g_game.findPlayerItem(id, -1) ~= nil
end

local function useItemOnTile(itemId, pos)
    local item = g_game.findPlayerItem(itemId, -1)
    if not item then
        return false, "item " .. itemId .. " ausente"
    end
    local tile = g_map.getTile(pos)
    if not tile then
        return false, "sem tile em " .. posStr(pos)
    end
    local target = tile:getTopUseThing()
    if not target then
        return false, "sem alvo em " .. posStr(pos)
    end
    local ok, err = pcall(function() g_game.useWith(item, target) end)
    return ok, err
end

local function useTileTop(pos)
    local tile = g_map.getTile(pos)
    if not tile then
        return false, "sem tile em " .. posStr(pos)
    end
    local thing = tile:getTopUseThing()
    if not thing then
        return false, "sem thing em " .. posStr(pos)
    end
    local ok, err = pcall(function() g_game.use(thing) end)
    return ok, err
end

local function terminar()
    rec("msgs", "servidor", true, table.concat(MESSAGES, " | "))
    flush(true)
    scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1500)
end

-- ------------------------------------------------------------------- fases
local function faseFail()
    say("/lightbearer start 1")
    scheduleEvent(function()
        say("/lightbearer fail")
        scheduleEvent(function()
            rec("fail", "aviso-falha", msgHas(MESSAGES, "Strong demonic creatures"), "")
            goPos(POS.bad_side)
            scheduleEvent(function()
                local knights = countByName("Eclipse Knight")
                rec("fail", "eclipse-knights", knights >= 1, knights .. " Eclipse Knight no lado ruim")
                shoot("badside")
                -- tocha com evento inativo
                local ok = useItemOnTile(9042, POS.basin_dwacatra)
                goPos(POS.stand_dwacatra)
                scheduleEvent(function()
                    local ok2 = useItemOnTile(9042, POS.basin_dwacatra)
                    scheduleEvent(function()
                        rec("fail", "tocha-fora-do-evento", msgHas(MESSAGES, "rests cold"), ok2 and "" or "useWith falhou")
                        terminar()
                    end, 2000)
                end, 1500)
            end, 2000)
        end, 2500)
    end, 2000)
end

local function faseGolden()
    say("/lightbearer e2e-golden")
    scheduleEvent(function()
        local ok = useTileTop(POS.statue)
        scheduleEvent(function()
            rec("estatua", "golden-trophy", hasItem(9626), "")
            rec("estatua", "crown-backpack", hasItem(9605), "")
            rec("estatua", "fala-true-lightbearer", msgHas(MESSAGES, "TRUE Lightbearer"), "")
            shoot("golden")
            flush()
            faseFail()
        end, 2500)
    end, 2000)
end

local function faseEstatua()
    goPos(POS.stand_statue)
    scheduleEvent(function()
        local ok, err = useTileTop(POS.statue)
        scheduleEvent(function()
            rec("estatua", "silver-trophy", hasItem(9627), ok and "" or tostring(err))
            rec("estatua", "brocade-backpack", hasItem(8860), "")
            rec("estatua", "shards", hasItem(9615), "")
            local ok2 = useTileTop(POS.statue)
            scheduleEvent(function()
                rec("estatua", "repeticao-barrada", msgHas(MESSAGES, "already rewarded"), "")
                flush()
                faseGolden()
            end, 2000)
        end, 2500)
    end, 2000)
end

local function faseBacias()
    goPos(POS.stand_dwacatra)
    scheduleEvent(function()
        local ok, err = useItemOnTile(9042, POS.basin_dwacatra)
        scheduleEvent(function()
            rec("bacia", "dwacatra-acesa", msgHas(MESSAGES, "keeps the basin burning"), ok and "" or tostring(err))
            rec("bacia", "credito-1", msgHas(MESSAGES, "(1/10 this year)"), "")
            goPos(POS.stand_poh)
            scheduleEvent(function()
                local ok2, err2 = useItemOnTile(9042, POS.basin_poh)
                scheduleEvent(function()
                    rec("bacia", "credito-2", msgHas(MESSAGES, "(2/10 this year)"), ok2 and "" or tostring(err2))
                    say("/lightbearer status")
                    scheduleEvent(function()
                        rec("evento", "status", msgHas(MESSAGES, "active=1"), "")
                        say("/lightbearer win")
                        scheduleEvent(function()
                            rec("evento", "aviso-vitoria", msgHas(MESSAGES, "Lightbearers have prevailed"), "")
                            flush()
                            faseEstatua()
                        end, 2500)
                    end, 2000)
                end, 2500)
            end, 2000)
        end, 3000)
    end, 2000)
end

local function faseTocha()
    goPos(POS.lucius_temple)
    scheduleEvent(function()
        say("hi")
        scheduleEvent(function()
            rec("templo", "greet-templo", msgHas(NPC_TALK, "Welcome to the Temple of Light"), "")
            npcSay("Lucius", "mission")
            scheduleEvent(function()
                npcSay("Lucius", "yes")
                scheduleEvent(function()
                    rec("templo", "tocha-recebida", hasItem(9042), msgHas(NPC_TALK, "magical torch") and "fala ok" or "sem fala")
                    flush()
                    faseBacias()
                end, 3000)
            end, 2500)
        end, 2500)
    end, 2000)
end

local function faseViagem()
    say("hi")
    scheduleEvent(function()
        rec("lucius", "greet-yalahar", msgHas(NPC_TALK, "veil between the worlds"), table.concat(NPC_TALK, " | "))
        npcSay("Lucius", "yes")
        scheduleEvent(function()
            local chegou = at(POS.temple_arrival, 2)
            rec("lucius", "viagem-templo", chegou, "pos=" .. posStr(myPos()))
            if not chegou then
                return fail("viagem", "nao chegou no templo; pos=" .. posStr(myPos()))
            end
            shoot("templo")
            flush()
            faseTocha()
        end, 3000)
    end, 2500)
end

local function comecar()
    connect(g_game, { onTextMessage = onTextMessage, onTalk = onTalk })
    pcall(function()
        local lp = g_game.getLocalPlayer()
        local bp = lp and lp:getInventoryItem(InventorySlotBack)
        if bp then
            g_game.open(bp)
        end
    end)
    say("/lightbearer stop")
    scheduleEvent(function()
        say("/lightbearer start 1")
        scheduleEvent(function()
            rec("evento", "aviso-inicio", msgHas(MESSAGES, "Lucius calls for Lightbearers"), "")
            rec("inicio", "posicao-lucius", at(POS.lucius_yalahar, 3), "pos=" .. posStr(myPos()))
            faseViagem()
        end, 2000)
    end, 1500)
end

local function entrar()
    local chars = L().G.characters
    if not chars or #chars == 0 then
        return fail("charlist", "sem personagens")
    end
    local c = chars[1]
    for _, entry in ipairs(chars) do
        if entry.name == "Knight 2" then
            c = entry
        end
    end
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
            return scheduleEvent(comecar, 5000)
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
