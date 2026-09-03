-- E2E das Linked Tasks (port RubinOT, geografia real importada do cache deles).
-- Loga na @test2 com o Knight 2 (runner poe god) e roda a cadeia na Lothlorien's
-- Room (ilha flutuante z3), depois portal do museu -> hub e anel verde/laranja.
--   /ltask tp room1 + pedra 1 -> task Goblin inicia
--   /m Goblin,2 + mata -> kill credit real
--   /ltask kills 100 + pedra -> recompensa
--   pedra 2 -> Troll (cadeia) ; !task clear
--   /ltask completeroom 1 + bau -> premio; de novo -> ja aberto
--   pedra da sala 2 sem destravar? (sala 2 destrava ao completar a 1 — testa o anel)
--   sala 3: NPC Morgul's Collector + bau
--   museu: pisa no portal deles -> hub; anel verde -> room1; anel laranja (sala 2
--   liberada pela sala 1 completa) -> room2
-- Banco/storages/inbox o runner confere no MySQL depois.

local RESULTS = {}
local STONE1 = { x = 11924, y = 12327, z = 3 } -- pedra da task 1 (Goblin)
local STONE1_STAND = { x = 11924, y = 12328, z = 3 }
local STONE2 = { x = 11929, y = 12330, z = 3 } -- pedra da task 2 (Troll)
local STONE2_STAND = { x = 11929, y = 12331, z = 3 }
local STONE_IDS = {}
for id = 55332, 55351 do
    STONE_IDS[id] = true
end
local CHEST1 = { x = 11932, y = 12339, z = 3 }
local CHEST1_STAND = { x = 11932, y = 12341, z = 3 }
local CHEST1_ID = 55298
local ROOM3_STONE = { x = 12176, y = 12359, z = 3 }
local ROOM3_CHEST = { x = 12173, y = 12349, z = 3 }
local ROOM3_CHEST_ID = 55302
local MUSEUM_STAND = { x = 32206, y = 32313, z = 5 }
local HUB = { x = 12195, y = 12441, z = 7 }
local GREEN_RING_STAND = { x = 12201, y = 12438, z = 7 }
local ORANGE_RING_STAND = { x = 12198, y = 12437, z = 7 }
local ROOM1_ARRIVAL = "11932,12333,3"
local ROOM2_ARRIVAL = "12045,12334,2"

local MESSAGES = {}
local function onTextMessage(mode, text)
    MESSAGES[#MESSAGES + 1] = tostring(text)
    if #MESSAGES > 60 then
        table.remove(MESSAGES, 1)
    end
end

local function sawMessage(pattern)
    for _, m in ipairs(MESSAGES) do
        if m:find(pattern) then
            return m
        end
    end
    return nil
end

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
end

local function L()
    return modules.client_login
end

local function itemAt(pos, wantedId)
    local tile = g_map.getTile(pos)
    if not tile then
        return false, "sem tile"
    end
    local ids = {}
    for _, item in ipairs(tile:getItems() or {}) do
        ids[#ids + 1] = item:getId()
        if wantedId == true and STONE_IDS[item:getId()] then
            return true, item
        end
        if item:getId() == wantedId then
            return true, item
        end
    end
    return false, table.concat(ids, ",")
end

local function useAt(pos, wantedId)
    local ok, item = itemAt(pos, wantedId)
    if not ok then
        return false, item
    end
    g_game.use(item)
    return true
end

local function myPos()
    local p = g_game.getLocalPlayer():getPosition()
    return string.format("%d,%d,%d", p.x, p.y, p.z)
end

local steps = {}
local si = 0
local function nextStep(delay)
    si = si + 1
    if not steps[si] then
        return
    end
    scheduleEvent(function()
        local ok, err = pcall(steps[si])
        if not ok then
            fail("step-" .. si, err)
        end
    end, delay or 1600)
end

-- 1) Lothlorien's Room: pedra 1
steps[#steps + 1] = function()
    g_game.talk("/ltask tppos " .. STONE1_STAND.x .. "," .. STONE1_STAND.y .. "," .. STONE1_STAND.z)
    nextStep(2000)
end
steps[#steps + 1] = function()
    local okS, det = itemAt(STONE1, true)
    rec("mapa", "pedra-task1", okS, tostring(det))
    g_game.talk("!task clear")
    scheduleEvent(function()
        MESSAGES = {}
        local okU, errU = useAt(STONE1, true)
        if not okU then
            return fail("use-pedra1", errU)
        end
        nextStep(2000)
    end, 900)
end
steps[#steps + 1] = function()
    rec("task", "start-goblin", sawMessage("Linked Task started: Goblin") ~= nil, table.concat(MESSAGES, " | "))
    -- 2) kill credit real na praca central
    MESSAGES = {}
    g_game.talk("/ltask tppos 11932,12335,3")
    scheduleEvent(function()
        g_game.talk("/m Goblin,2")
        nextStep(2200)
    end, 1200)
end
steps[#steps + 1] = function()
    local player = g_game.getLocalPlayer()
    local target
    for _, c in ipairs(g_map.getSpectators(player:getPosition(), false) or {}) do
        if c:isMonster() and c:getName():lower() == "goblin" then
            target = c
        end
    end
    if not target then
        return fail("summon-goblin", "sem goblin; msgs=" .. table.concat(MESSAGES, " | "))
    end
    g_game.setChaseMode(ChaseOpponent)
    g_game.attack(target)
    local tries = 0
    local function waitKill()
        tries = tries + 1
        local msg = sawMessage("Linked Task Goblin: 1/100")
        if msg then
            rec("task", "kill-credit", true, msg)
            return nextStep(500)
        end
        if tries > 30 then
            rec("task", "kill-credit", false, "sem 1/100; msgs=" .. table.concat(MESSAGES, " | "))
            return nextStep(500)
        end
        scheduleEvent(waitKill, 1000)
    end
    waitKill()
end
steps[#steps + 1] = function()
    -- 3) completa e clica a pedra de novo
    MESSAGES = {}
    g_game.talk("/ltask kills 100")
    scheduleEvent(function()
        g_game.talk("/ltask tppos " .. STONE1_STAND.x .. "," .. STONE1_STAND.y .. "," .. STONE1_STAND.z)
        scheduleEvent(function()
            useAt(STONE1, true)
            nextStep(2200)
        end, 1200)
    end, 900)
end
steps[#steps + 1] = function()
    rec("task", "complete-goblin", sawMessage("Linked Task complete: Goblin") ~= nil, table.concat(MESSAGES, " | "))
    rec("task", "recompensa-exp", sawMessage("experience") ~= nil, sawMessage("Rewards") or "?")
    -- 4) cadeia: pedra 2 = Troll
    MESSAGES = {}
    g_game.talk("/ltask tppos " .. STONE2_STAND.x .. "," .. STONE2_STAND.y .. "," .. STONE2_STAND.z)
    scheduleEvent(function()
        useAt(STONE2, true)
        nextStep(2000)
    end, 1200)
end
steps[#steps + 1] = function()
    rec("task", "cadeia-troll", sawMessage("Linked Task started: Troll") ~= nil, table.concat(MESSAGES, " | "))
    MESSAGES = {}
    g_game.talk("!task clear")
    nextStep(1500)
end
steps[#steps + 1] = function()
    rec("task", "clear", sawMessage("cancelled") ~= nil, table.concat(MESSAGES, " | "))
    -- 5) bau da sala 1
    MESSAGES = {}
    g_game.talk("/ltask completeroom 1")
    scheduleEvent(function()
        g_game.talk("/ltask tppos " .. CHEST1_STAND.x .. "," .. CHEST1_STAND.y .. "," .. CHEST1_STAND.z)
        scheduleEvent(function()
            local okU, errU = useAt(CHEST1, CHEST1_ID)
            if not okU then
                rec("bau", "achar-bau", false, tostring(errU))
            end
            nextStep(2200)
        end, 1200)
    end, 900)
end
steps[#steps + 1] = function()
    rec("bau", "premio", sawMessage("You open the reward chest") ~= nil, table.concat(MESSAGES, " | "))
    MESSAGES = {}
    useAt(CHEST1, CHEST1_ID)
    nextStep(1800)
end
steps[#steps + 1] = function()
    rec("bau", "ja-aberto", sawMessage("already claimed") ~= nil, table.concat(MESSAGES, " | "))
    -- 6) sala 3: NPC + bau (so presenca)
    g_game.talk("/ltask tp room3")
    nextStep(2500)
end
steps[#steps + 1] = function()
    local okC, detC = itemAt(ROOM3_CHEST, ROOM3_CHEST_ID)
    rec("mapa", "bau-sala3", okC, tostring(detC))
    local okS = itemAt(ROOM3_STONE, true)
    rec("mapa", "pedra-sala3", okS and true or false, myPos())
    -- desde os displays dos pedestais ha varios NPCs na sala; o check e' o Collector estar entre eles
    local npcNames = {}
    for _, c in ipairs(g_map.getSpectators(g_game.getLocalPlayer():getPosition(), false) or {}) do
        if c:isNpc() then
            npcNames[#npcNames + 1] = c:getName()
        end
    end
    local hasCollector = false
    for _, name in ipairs(npcNames) do
        if name == "Morgul's Collector" then
            hasCollector = true
            break
        end
    end
    rec("mapa", "npc-collector", hasCollector, table.concat(npcNames, ", "))
    shoot("room3")
    flush()
    -- 7) museu -> portal deles -> hub
    g_game.talk("/ltask tppos " .. MUSEUM_STAND.x .. "," .. MUSEUM_STAND.y .. "," .. MUSEUM_STAND.z)
    nextStep(2200)
end
steps[#steps + 1] = function()
    rec("portal", "museu", myPos() == "32206,32313,5", myPos())
    shoot("museu")
    g_game.walk(North) -- pisa no glow 29980 (32206,32312,5)
    nextStep(3000)
end
steps[#steps + 1] = function()
    rec("portal", "museu-para-hub", myPos() == string.format("%d,%d,%d", HUB.x, HUB.y, HUB.z), myPos())
    -- 8) anel verde -> room 1
    g_game.talk("/ltask tppos " .. GREEN_RING_STAND.x .. "," .. GREEN_RING_STAND.y .. "," .. GREEN_RING_STAND.z)
    scheduleEvent(function()
        g_game.walk(North)
        nextStep(3000)
    end, 1200)
end
steps[#steps + 1] = function()
    rec("portal", "anel-verde-room1", myPos() == ROOM1_ARRIVAL, myPos())
    -- 9) anel laranja -> room 2 (liberado: sala 1 esta completa via completeroom)
    MESSAGES = {}
    g_game.talk("/ltask tppos " .. ORANGE_RING_STAND.x .. "," .. ORANGE_RING_STAND.y .. "," .. ORANGE_RING_STAND.z)
    scheduleEvent(function()
        g_game.walk(North)
        nextStep(3000)
    end, 1200)
end
steps[#steps + 1] = function()
    rec("portal", "anel-laranja-room2", myPos() == ROOM2_ARRIVAL, myPos() .. " msgs=" .. table.concat(MESSAGES, " | "))
    shoot("fim")
    flush(true)
    scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1000)
end

local function faseTasks()
    connect(g_game, { onTextMessage = onTextMessage })
    nextStep(500)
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
            return scheduleEvent(faseTasks, 5000)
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
