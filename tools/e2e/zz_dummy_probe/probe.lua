-- E2E do Auto Training do game_helper com exercise dummy CUSTOM.
--
-- O `getExerciseDummy` do helper procura o dummy no chao com `g_map.findItemsById`
-- sobre uma lista fechada de ids, e a lista decompilada trazia os ids do RubinOT
-- (61621..65902) -- que nao existem no nosso datapack. Quem comprava um dummy custom
-- na loja ("Rubini Exercise Dummy" 55100, "Twin Lords" 54993, ...) so' ouvia
-- "No exercise dummy found." e via o Auto Training se desmarcar sozinho. A lista
-- agora sai do items.xml (tools/gen_helper_training_ids.py).
--
-- O probe loga no Druid 2 (@test2), larga um 55100 no chao do templo de Thais (PZ,
-- que o exercise_training_weapons.lua exige), confere que o helper acha o dummy e
-- usa o exercise rod nele -- o segundo uso tem que responder "You are already
-- training!", que e' a prova de que o treino comecou de verdade.
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_dummy_probe.ps1).
-- Requer o Druid 2 no templo de Thais com um 55100 e exercise rods (28556) na bag.

local CHAR = "Druid 2"
local DUMMY = 55100 -- rubini exercise dummy (loja: House Customs > Dummies)
local ROD = 28556 -- exercise rod, allowFarUse

local RESULTS = {}
local MESSAGES = {}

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

local function finish()
    flush(true)
    scheduleEvent(function()
        pcall(function() g_game.safeLogout() end)
    end, 1000)
end

local function sawMessage(needle)
    for _, text in ipairs(MESSAGES) do
        if text:find(needle, 1, true) then
            return true
        end
    end
    return false
end

local function findInContainers(itemId)
    for _, container in pairs(g_game.getContainers()) do
        for _, item in pairs(container:getItems()) do
            if item:getId() == itemId then
                return item
            end
        end
    end
    return nil
end

-- ===== fase 5: recolher o dummy do chao =====

local function phaseCleanup()
    -- o dummy pode ter caido num SQM vizinho (ver tryDrop); o proprio helper diz onde
    local onGround = H().getExerciseDummy()

    if onGround and onGround:getId() == DUMMY then
        -- de volta para a backpack (x=0xFFFF, y=0x40+containerId, z=slot)
        g_game.move(onGround, { x = 0xFFFF, y = 0x40, z = 0 }, 1)
    end

    rec("cleanup", "dummy-recolhido", onGround ~= nil)
    scheduleEvent(finish, 1500)
end

-- ===== fase 4: segundo uso prova que o treino comecou =====

local function phaseTrainingStarted()
    shoot("treinando")

    rec("treino", "sem-recusa-do-servidor",
        not sawMessage("not a training weapon") and not sawMessage("Get closer")
        and not sawMessage("protection zone") and not sawMessage("inside the house"),
        table.concat(MESSAGES, " | "))
    rec("treino", "segundo-uso-diz-already-training", sawMessage("already training"),
        table.concat(MESSAGES, " | "))

    scheduleEvent(phaseCleanup, 500)
end

local function phaseUseAgain()
    local dummy = H().getExerciseDummy()
    if dummy then
        g_game.useInventoryItemWith(ROD, dummy)
    end
    scheduleEvent(phaseTrainingStarted, 2000)
end

-- ===== fase 3: o helper acha o dummy e treina nele =====

local function phaseFindDummy()
    local dummy = H().getExerciseDummy()

    rec("dummy", "getExerciseDummy-achou", dummy ~= nil,
        dummy and ("id " .. dummy:getId()) or "nil")

    if not dummy then
        return fail("dummy", "helper nao achou o " .. DUMMY .. " no chao")
    end

    rec("dummy", "e-o-dummy-custom-" .. DUMMY, dummy:getId() == DUMMY, "id " .. dummy:getId())

    shoot("dummy_no_chao")

    MESSAGES = {}
    g_game.useInventoryItemWith(ROD, dummy)

    scheduleEvent(phaseUseAgain, 2000)
end

-- ===== fase 2: largar o dummy no chao =====

local function phaseDropDummy()
    local before = H().getExerciseDummy()
    rec("baseline", "sem-dummy-antes", before == nil,
        before and ("achou id " .. before:getId()) or "nenhum")

    local player = g_game.getLocalPlayer()
    if player:getInventoryCount(ROD, 0) == 0 then
        return fail("seed", "sem exercise rod (" .. ROD .. ") na bag")
    end

    local item = findInContainers(DUMMY)
    if not item then
        return fail("seed", "dummy " .. DUMMY .. " nao esta' na backpack aberta")
    end

    -- o templo de Thais e' cheio (tapete + pilhas): largar em cima do proprio SQM
    -- responde "There is not enough room". Tenta o proprio tile e depois os vizinhos
    -- ate' o helper enxergar o dummy no chao.
    local spots = {
        { x = 0, y = 0 }, { x = 1, y = 0 }, { x = -1, y = 0 }, { x = 0, y = 1 },
        { x = 0, y = -1 }, { x = 1, y = 1 }, { x = -1, y = -1 }, { x = 1, y = -1 },
        { x = -1, y = 1 }
    }

    local function tryDrop(index)
        if H().getExerciseDummy() then
            return phaseFindDummy()
        end

        local spot = spots[index]
        if not spot then
            return fail("drop", "nao consegui largar o dummy em nenhum SQM vizinho: "
                .. table.concat(MESSAGES, " | "))
        end

        local pos = player:getPosition()
        local target = { x = pos.x + spot.x, y = pos.y + spot.y, z = pos.z }

        local current = findInContainers(DUMMY)
        if current then
            g_game.move(current, target, 1)
        end

        scheduleEvent(function() tryDrop(index + 1) end, 1200)
    end

    MESSAGES = {}
    tryDrop(1)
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
        rec("backpack", "container-aberto", true, containerCount() .. " container(s)")
        return scheduleEvent(phaseDropDummy, 1500)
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
        connect(g_game, {
            onTextMessage = function(mode, text)
                MESSAGES[#MESSAGES + 1] = tostring(text)
            end
        })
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
        if not H() or not H().getExerciseDummy then
            return fail("game_helper", "getExerciseDummy ausente")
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
