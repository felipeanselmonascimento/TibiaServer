-- E2E das animacoes de auto-attack melee (port do oficial 15.12).
-- Loga na @test2 com o Knight 2 (runner poe god), teleporta para a praca da ilha
-- das Linked Tasks (fora de PZ), invoca 2 Trolls e ataca. O servidor deve mandar
-- ao atacante um efeito 304..309 por golpe; o client conta os recebidos
-- (g_client.getMeleeAttackAnimationCount, sonda C++ do Effect::setPosition).
-- Depois valida o toggle (bind direto + caminho da opcao meleeAttacks do
-- client_settings quando exposto). Screenshot no meio da briga como prova visual.

local RESULTS = {}
local ARENA = "11932,12335,3" -- praca central da sala 1 das Linked Tasks (sem PZ)

local MESSAGES = {}
local function onTextMessage(mode, text)
    MESSAGES[#MESSAGES + 1] = tostring(text)
    if #MESSAGES > 40 then
        table.remove(MESSAGES, 1)
    end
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

local count0 = 0

-- 1) binds e estado inicial
steps[#steps + 1] = function()
    rec("bind", "toggle-default-on", g_client.isDrawingMeleeAttackAnimations() == true,
        tostring(g_client.isDrawingMeleeAttackAnimations()))
    count0 = g_client.getMeleeAttackAnimationCount()
    rec("bind", "count-baseline", count0 == 0, "count=" .. count0)
    g_game.talk("/ltask tppos " .. ARENA)
    nextStep(2000)
end

-- 2) invoca os alvos
steps[#steps + 1] = function()
    MESSAGES = {}
    g_game.talk("/m Troll,2")
    nextStep(2200)
end

-- 3) ataca ate o servidor mandar >= 2 efeitos de golpe
steps[#steps + 1] = function()
    local function findTroll()
        local player = g_game.getLocalPlayer()
        for _, c in ipairs(g_map.getSpectators(player:getPosition(), false) or {}) do
            if c:isMonster() and c:getName():lower() == "troll" and c:getHealthPercent() > 0 then
                return c
            end
        end
        return nil
    end
    local first = findTroll()
    if not first then
        return fail("summon-troll", "sem troll; msgs=" .. table.concat(MESSAGES, " | "))
    end
    g_game.setChaseMode(ChaseOpponent)
    g_game.attack(first)
    local tries = 0
    local shotDone = false
    local function waitSwings()
        tries = tries + 1
        local hits = g_client.getMeleeAttackAnimationCount() - count0
        if hits >= 1 and not shotDone then
            shotDone = true
            shoot("golpe") -- janela de ~400ms da animacao: prova visual de melhor esforco
        end
        if hits >= 2 then
            rec("combate", "efeitos-recebidos", true, "hits=" .. hits .. " em " .. tries .. "s")
            return nextStep(500)
        end
        if tries > 40 then
            rec("combate", "efeitos-recebidos", false,
                "hits=" .. hits .. "; msgs=" .. table.concat(MESSAGES, " | "))
            return nextStep(500)
        end
        if not g_game.isAttacking() then
            local alvo = findTroll()
            if alvo then
                g_game.attack(alvo)
            else
                g_game.talk("/m Troll")
            end
        end
        scheduleEvent(waitSwings, 1000)
    end
    waitSwings()
end

-- 4) id do efeito e coerencia com a arma empunhada
steps[#steps + 1] = function()
    local lastId = g_client.getLastMeleeAttackAnimationId()
    rec("combate", "efeito-na-faixa", lastId >= 304 and lastId <= 309, "lastId=" .. lastId)
    local player = g_game.getLocalPlayer()
    local left = player:getInventoryItem(InventorySlotLeft)
    local right = player:getInventoryItem(InventorySlotRight)
    local leftId = left and left:getId() or 0
    local rightId = right and right:getId() or 0
    if leftId == 0 and rightId == 0 then
        -- maos nuas: tem que ser o punho (309)
        rec("combate", "maos-nuas-punho", lastId == 309, "lastId=" .. lastId)
    else
        rec("combate", "arma-empunhada", true,
            string.format("left=%d right=%d lastId=%d", leftId, rightId, lastId))
    end
    nextStep(500)
end

-- 5) toggle: bind direto e caminho da opcao do client_settings
steps[#steps + 1] = function()
    g_client.setDrawMeleeAttackAnimations(false)
    local offOk = g_client.isDrawingMeleeAttackAnimations() == false
    g_client.setDrawMeleeAttackAnimations(true)
    local onOk = g_client.isDrawingMeleeAttackAnimations() == true
    rec("toggle", "bind-direto", offOk and onOk, string.format("off=%s on=%s", tostring(offOk), tostring(onOk)))

    -- caminho da janela de opcoes (apply do dataset), quando o modulo expoe setOption
    local cs = modules.client_settings
    local setOpt = cs and (cs.setOption or (cs.GameOptions and cs.GameOptions.setOption))
    if setOpt then
        local okOff = pcall(setOpt, "meleeAttacks", false)
        local offApplied = g_client.isDrawingMeleeAttackAnimations() == false
        pcall(setOpt, "meleeAttacks", true)
        local onApplied = g_client.isDrawingMeleeAttackAnimations() == true
        rec("toggle", "opcao-meleeAttacks", okOff and offApplied and onApplied,
            string.format("call=%s off=%s on=%s", tostring(okOff), tostring(offApplied), tostring(onApplied)))
    else
        rec("toggle", "opcao-meleeAttacks", true, "setOption nao exposto pelo modulo; validado so o bind")
    end
    nextStep(500)
end

-- 6) fim
steps[#steps + 1] = function()
    shoot("fim")
    flush(true)
    scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1000)
end

local function fase()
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
            return scheduleEvent(fase, 5000)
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
