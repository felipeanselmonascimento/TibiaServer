-- E2E da luta do Vladrukh (Bloody Tusks, 2026-09-01). Loga na @test2 com o Knight 2
-- (o runner poe o char em 32870,31422,11 — a 1a posicao da alavanca — no grupo god e
-- com TheFatherOfVampires = 1), puxa a alavanca criada no boot em 32869,31422,11, confere
-- que caiu na arena do z15, que o Vladrukh nasceu, que as 3 Blood Pools vieram aos 10 s,
-- anda ate o teleporte de saida (32918,31457,15) e confere a volta para a sala da
-- alavanca (32888,31423,11). As falas do boss chegam por onTextMessage.

local RESULTS = {}
local LEVER = { x = 32869, y = 31422, z = 11 }
local ARENA = { x0 = 32903, y0 = 31454, x1 = 32921, y1 = 31472, z = 15 }
local EXIT_TP = { x = 32918, y = 31457, z = 15 }
local EXIT_DEST = { x = 32888, y = 31423, z = 11 }
local MESSAGES = {}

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
    local okWrite, err = pcall(g_resources.writeFileContents, "/probe_results.json", payload)
    if not okWrite then
        g_logger.error("[vladrukh_probe] falha ao gravar resultados: " .. tostring(err))
    end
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
    MESSAGES[#MESSAGES + 1] = tostring(mode) .. ":" .. tostring(text)
    if #MESSAGES > 40 then
        table.remove(MESSAGES, 1)
    end
end

local function myPos()
    local p = g_game.getLocalPlayer()
    return p and p:getPosition() or { x = 0, y = 0, z = 0 }
end

local function posStr(p)
    return string.format("%d,%d,%d", p.x, p.y, p.z)
end

local function inArena(p)
    return p.z == ARENA.z and p.x >= ARENA.x0 and p.x <= ARENA.x1 and p.y >= ARENA.y0 and p.y <= ARENA.y1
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

local function terminar()
    rec("msgs", "servidor", true, table.concat(MESSAGES, " | "))
    flush(true)
    scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1500)
end

-- anda ate `dest` passo a passo (g_game.walk), desviando quando um bicho bloqueia
local function dirTo(dx, dy)
    if dx > 0 and dy < 0 then return NorthEast end
    if dx > 0 and dy > 0 then return SouthEast end
    if dx < 0 and dy < 0 then return NorthWest end
    if dx < 0 and dy > 0 then return SouthWest end
    if dx > 0 then return East end
    if dx < 0 then return West end
    if dy < 0 then return North end
    return South
end

local function andarAte(dest, tentativa, depois, ultimo)
    tentativa = tentativa or 0
    local me = myPos()
    if me.x == dest.x and me.y == dest.y and me.z == dest.z then
        return depois(true)
    end
    if me.z ~= dest.z then
        return depois(false, "mudou de andar em " .. posStr(me))
    end
    if tentativa > 60 then
        return depois(false, "nao chegou: " .. posStr(me))
    end
    local dx, dy = dest.x - me.x, dest.y - me.y
    local dir
    if ultimo and ultimo.x == me.x and ultimo.y == me.y and ultimo.dir then
        -- nao saiu do lugar: tenta pelas laterais
        local alt = { North, East, South, West, NorthEast, SouthEast, SouthWest, NorthWest }
        dir = alt[(tentativa % #alt) + 1]
    else
        dir = dirTo(dx, dy)
    end
    pcall(function() g_game.walk(dir) end)
    scheduleEvent(function() andarAte(dest, tentativa + 1, depois, { x = me.x, y = me.y, dir = dir }) end, 450)
end

local function faseSaida()
    andarAte(EXIT_TP, 0, function(chegou, detail)
        -- ao pisar no teleporte o MoveEvent joga para a sala da alavanca (z11)
        scheduleEvent(function()
            local me = myPos()
            local voltou = me.z == EXIT_DEST.z and math.abs(me.x - EXIT_DEST.x) <= 2 and math.abs(me.y - EXIT_DEST.y) <= 2
            rec("saida", "teleporte-volta", voltou, "pos=" .. posStr(me) .. (detail and (" " .. detail) or ""))
            shoot("saida")
            terminar()
        end, 2500)
    end)
end

local NPC_TALK = {}
local function onTalk(name, level, mode, text, channelId, pos)
    NPC_TALK[#NPC_TALK + 1] = tostring(name) .. ": " .. tostring(text)
    if #NPC_TALK > 30 then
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

local function corpseNear(center, radius, corpseId)
    for dx = -radius, radius do
        for dy = -radius, radius do
            local tile = g_map.getTile({ x = center.x + dx, y = center.y + dy, z = center.z })
            if tile then
                for _, item in ipairs(tile:getItems() or {}) do
                    if item:getId() == corpseId then
                        return item, { x = center.x + dx, y = center.y + dy, z = center.z }
                    end
                end
            end
        end
    end
    return nil
end

-- ciclo completo: fase 2 -> /kill essencias -> boss volta -> /kill boss -> loot/storage -> NPC
local function faseNpc()
    -- da sala da alavanca ate a frente da Anaztassja (32893,31417,11)
    andarAte({ x = 32893, y = 31419, z = 11 }, 0, function(chegou, det)
        rec("npc", "chegou-na-anaztassja", chegou, "pos=" .. posStr(myPos()) .. (det and (" " .. det) or ""))
        connect(g_game, { onTalk = onTalk })
        g_game.talk("hi")
        scheduleEvent(function()
            local greet = msgHas(NPC_TALK, "Ask me for your {reward}") or msgHas(NPC_TALK, "Ask me for your reward")
            rec("npc", "greet-reward", greet, table.concat(NPC_TALK, " | "))
            -- depois do greet o npc so aceita TALKTYPE_PRIVATE_PN (canal de NPC)
            local okT, errT = pcall(function()
                g_game.talkPrivate(MessageModes.NpcTo, "Anaztassja Moroia", "reward")
            end)
            if not okT then
                rec("npc", "talkPrivate", false, errT)
                g_game.talk("reward")
            end
            scheduleEvent(function()
                local gave = msgHas(NPC_TALK, "Take this beast")
                rec("npc", "montaria-entregue", gave, table.concat(NPC_TALK, " | "))
                shoot("npc")
                terminar()
            end, 8000)
        end, 3000)
    end)
end

local function faseCompleta()
    local boss = countByName("Vladrukh")
    local bats = countByName("Vampire Bat")
    local ess = countByName("Vampiric Essence")
    rec("fase2", "boss-sumiu", boss == 0, boss .. " Vladrukh")
    rec("fase2", "morcegos", bats == 4, bats .. " Vampire Bat (esperado 4)")
    rec("fase2", "essencias", ess == 4, ess .. " Vampiric Essence (esperado 4)")
    flush()
    -- as essencias de y=31457/31469 estao a 6 SQMs do centro: todas a vista daqui
    g_game.talk("/kill Vampiric Essence")
    scheduleEvent(function()
        local boss2 = countByName("Vladrukh")
        local bats2 = countByName("Vampire Bat")
        local ess2 = countByName("Vampiric Essence")
        rec("fase3", "essencias-mortas", ess2 == 0, ess2 .. " Vampiric Essence")
        rec("fase3", "boss-voltou", boss2 == 1, boss2 .. " Vladrukh")
        rec("fase3", "morcegos-sumiram", bats2 == 0, bats2 .. " Vampire Bat")
        rec("fase3", "fala-volta", msgHas(MESSAGES, "makes me stronger"), "mensagens=" .. #MESSAGES)
        shoot("boss-volta")
        flush()
        g_game.talk("/kill Vladrukh")
        scheduleEvent(function()
            local boss3 = countByName("Vladrukh")
            local pools3 = countByName("Blood Pool")
            rec("morte", "boss-morto", boss3 == 0, boss3 .. " Vladrukh")
            rec("morte", "pocas-sumiram", pools3 == 0, pools3 .. " Blood Pool")
            rec("morte", "aviso-quest", msgHas(MESSAGES, "is no more"), "")
            rec("morte", "aviso-lever", msgHas(MESSAGES, "seconds to leave the room"), "")
            local corpse, cpos = corpseNear({ x = 32912, y = 31463, z = 15 }, 3, 51572)
            rec("morte", "corpo-51572", corpse ~= nil, cpos and posStr(cpos) or "sem corpo a 3 SQMs do centro")
            local lootMsg = nil
            for _, m in ipairs(MESSAGES) do
                if m:find("Loot of", 1, true) then lootMsg = m end
            end
            rec("morte", "loot-mensagem", lootMsg ~= nil, lootMsg or "sem 'Loot of' nas mensagens")
            shoot("morte")
            flush()
            andarAte(EXIT_TP, 0, function(chegou, detail)
                scheduleEvent(function()
                    local me = myPos()
                    local voltou = me.z == EXIT_DEST.z and math.abs(me.x - EXIT_DEST.x) <= 2 and math.abs(me.y - EXIT_DEST.y) <= 2
                    rec("saida", "teleporte-volta", voltou, "pos=" .. posStr(me) .. (detail and (" " .. detail) or ""))
                    flush()
                    faseNpc()
                end, 2500)
            end)
        end, 4000)
    end, 5000)
end

local function faseArena()
    local me = myPos()
    rec("arena", "teleporte-entrada", inArena(me), "pos=" .. posStr(me))
    if not inArena(me) then
        return fail("arena", "nao caiu na arena; pos=" .. posStr(me) .. " msgs=" .. table.concat(MESSAGES, " | "))
    end
    scheduleEvent(function()
        local boss = countByName("Vladrukh")
        rec("arena", "vladrukh-nasceu", boss == 1, boss .. " Vladrukh a vista")
        shoot("boss")
        flush()
        scheduleEvent(function()
            -- as pocas de y=31459 ficam a 10 SQMs da entrada (fora da vista): conta do centro
            andarAte({ x = 32912, y = 31463, z = 15 }, 0, function(chegou, det)
            local pools = countByName("Blood Pool")
            rec("arena", "blood-pools", pools == 3, pools .. " Blood Pool (esperado 3 aos 10 s) de " .. posStr(myPos()) .. (det and (" " .. det) or ""))
            local fala = false
            for _, m in ipairs(MESSAGES) do
                if m:find("Vladrukh:") then fala = true end
            end
            rec("arena", "fala-do-boss", fala, "mensagens=" .. #MESSAGES)
            shoot("pools")
            flush()
            if os.getenv("VLADRUKH_PROBE_FULL") == "1" then
                scheduleEvent(faseCompleta, 150000 - 16000)
                return
            end
            if os.getenv("VLADRUKH_PROBE_PHASE2") == "1" then
                -- fase 2: aos 140 s da entrada o boss some e entram 4 morcegos + 4 essencias
                scheduleEvent(function()
                    local boss = countByName("Vladrukh")
                    local bats = countByName("Vampire Bat")
                    local ess = countByName("Vampiric Essence")
                    rec("fase2", "boss-sumiu", boss == 0, boss .. " Vladrukh")
                    rec("fase2", "morcegos", bats == 4, bats .. " Vampire Bat (esperado 4)")
                    rec("fase2", "essencias", ess == 4, ess .. " Vampiric Essence (esperado 4)")
                    local fala = false
                    for _, m in ipairs(MESSAGES) do
                        if m:find("dissolves into a swarm") then fala = true end
                    end
                    rec("fase2", "aviso", fala, "mensagens=" .. #MESSAGES)
                    shoot("fase2")
                    flush()
                    faseSaida()
                end, 150000 - 16000)
                return
            end
            faseSaida()
            end)
        end, 12000)
    end, 4000)
end

local function faseNpcOnly()
    connect(g_game, { onTextMessage = onTextMessage })
    faseNpc()
end

local function faseAlavanca()
    connect(g_game, { onTextMessage = onTextMessage })
    local me = myPos()
    rec("alavanca", "posicao", me.x == LEVER.x + 1 and me.y == LEVER.y and me.z == LEVER.z, "pos=" .. posStr(me))
    local tile = g_map.getTile(LEVER)
    if not tile then
        return fail("alavanca", "sem tile em " .. posStr(LEVER))
    end
    local ids, lever = {}, nil
    for _, item in ipairs(tile:getItems() or {}) do
        ids[#ids + 1] = item:getId()
        if item:getId() == 2772 or item:getId() == 2773 then
            lever = item
        end
    end
    rec("alavanca", "item-no-chao", lever ~= nil, "ids=" .. table.concat(ids, ","))
    if not lever then
        return fail("alavanca", "alavanca 2772 ausente (ids " .. table.concat(ids, ",") .. ")")
    end
    local ok, err = pcall(function() g_game.use(lever) end)
    if not ok then
        return fail("use", err)
    end
    scheduleEvent(faseArena, 4000)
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
            if os.getenv("VLADRUKH_PROBE_NPCONLY") == "1" then
                return scheduleEvent(faseNpcOnly, 5000)
            end
            return scheduleEvent(faseAlavanca, 5000)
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
