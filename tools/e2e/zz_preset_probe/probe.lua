-- E2E do botao de Equipment Preset da action bar.
--
-- O clique monta a lista de slots e chama `g_game.sendEquipmentPreset`
-- (actionbar.lua:2235) -- bind de C++ do client do RubinOT que aqui caia no auto-stub
-- do rubinot_compat: clique sem erro e sem efeito nenhum. Agora o compat implementa a
-- chamada como uma sequencia de `equipItemId`, que o `Game::playerEquipItem` do Canary
-- resolve achando o item na backpack (`searchForItem`, casamento de id + TIER EXATO) e
-- escolhendo o slot pelo tipo.
--
-- O probe repete a MESMA transformacao do actionbar (cache "equipSlotN" -> lista de
-- {slot,itemId,tier,identifier,smartMode}) e confere no corpo do personagem.
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_preset_probe.ps1).
-- Requer, na backpack do Druid 2 (@test2): o capacete 7992 e DUAS terra boots (813,
-- classificacao 2) -- uma tier 3 e uma tier 0. O personagem veste 3355 na cabeca e
-- 3554 nos pes.

local CHAR = "Druid 2"

local HELMET = 7992 -- na backpack, sem classificacao (tier sempre 0)
local WORN_HELMET = 3355 -- vestido no comeco
local BOOTS = 813 -- terra boots, classificacao 2: o servidor exige tier exato
local WORN_BOOTS = 3554 -- vestido no comeco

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

local function worn(slot)
    local player = g_game.getLocalPlayer()
    return player and player:getInventoryItem(slot) or nil
end

local function wornId(slot)
    local item = worn(slot)
    return item and item:getId() or 0
end

local function wornTier(slot)
    local item = worn(slot)
    return item and item:getTier() or 0
end

local function describe(slot)
    return "veste " .. wornId(slot) .. " tier " .. wornTier(slot)
end

local function countInContainers(itemId, tier)
    local n = 0
    for _, container in pairs(g_game.getContainers()) do
        for _, item in pairs(container:getItems()) do
            if item:getId() == itemId and (tier == nil or item:getTier() == tier) then
                n = n + 1
            end
        end
    end
    return n
end

-- a transformacao do actionbar.lua:2222-2234, palavra por palavra
local function apply(preset)
    local payload = {}
    for key, entry in pairs(preset) do
        table.insert(payload, {
            slot = tonumber(string.match(key, "%d+")),
            itemId = entry.itemId,
            tier = entry.tier,
            identifier = entry.identifier,
            smartMode = entry.smartMode
        })
    end
    g_game.sendEquipmentPreset(payload)
end

local function slotEntry(itemId, tier)
    return { itemId = itemId, tier = tier or 0, identifier = "", smartMode = false }
end

-- ===== fase 5: repetir o mesmo preset nao desequipa =====

local function phaseIdempotent()
    rec("toggle", "pes-continuam-813-tier-0", wornId(8) == BOOTS and wornTier(8) == 0, describe(8))
    rec("toggle", "cabeca-continua-" .. HELMET, wornId(1) == HELMET, describe(1))

    shoot("depois_do_repeat")
    finish()
end

local function phaseRepeat()
    apply({
        equipSlot1 = slotEntry(HELMET),
        equipSlot8 = slotEntry(BOOTS, 0)
    })
    scheduleEvent(phaseIdempotent, 2500)
end

-- ===== fase 4: mesmo id, tier 0 -- tem que TROCAR a peca =====

local function phaseAfterTier0()
    shoot("depois_do_tier0")

    rec("tier", "trocou-para-813-tier-0", wornId(8) == BOOTS and wornTier(8) == 0, describe(8))
    rec("tier", "tier-3-voltou-para-a-bag", countInContainers(BOOTS, 3) > 0,
        countInContainers(BOOTS, 3) .. " tier 3 na bag")

    scheduleEvent(phaseRepeat, 500)
end

local function phaseTier0()
    -- mesmo item id do que ja' esta' no pe, tier diferente: e' OUTRA peca e tem que
    -- trocar. Era exatamente aqui que um "tier == 0 conta como igual" travava.
    apply({ equipSlot8 = slotEntry(BOOTS, 0) })
    scheduleEvent(phaseAfterTier0, 2500)
end

-- ===== fase 3: preset com tier 3 =====

local function phaseAfterTier3()
    shoot("depois_do_tier3")

    rec("preset", "cabeca-vestiu-" .. HELMET, wornId(1) == HELMET, describe(1))
    rec("tier", "pes-vestiram-813", wornId(8) == BOOTS, describe(8))
    rec("tier", "pes-com-tier-3", wornTier(8) == 3, describe(8))

    scheduleEvent(phaseTier0, 500)
end

local function phaseTier3()
    apply({
        equipSlot1 = slotEntry(HELMET),
        equipSlot8 = slotEntry(BOOTS, 3)
    })
    scheduleEvent(phaseAfterTier3, 3000)
end

-- ===== fase 2: estado inicial e seed =====

local function phaseCheckSeed()
    local bind = rawget(g_game, "sendEquipmentPreset")
    rec("bind", "sendEquipmentPreset-implementado", type(bind) == "function"
        and debug.getinfo(bind).what == "Lua",
        bind and debug.getinfo(bind).what or "ausente")

    local tt = g_things.getThingType(BOOTS, ThingCategoryItem)
    rec("bind", "813-e-classificado", tt ~= nil and tt:getClassification() > 0,
        tt and ("classificacao " .. tt:getClassification()) or "sem thingtype")

    if countInContainers(HELMET) == 0 then
        return fail("seed", "capacete " .. HELMET .. " nao esta' na backpack aberta")
    end
    if countInContainers(BOOTS, 3) == 0 or countInContainers(BOOTS, 0) == 0 then
        return fail("seed", "faltam as duas terra boots: tier3=" .. countInContainers(BOOTS, 3)
            .. " tier0=" .. countInContainers(BOOTS, 0))
    end

    rec("antes", "cabeca-e-" .. WORN_HELMET, wornId(1) == WORN_HELMET, describe(1))
    rec("antes", "pes-sao-" .. WORN_BOOTS, wornId(8) == WORN_BOOTS, describe(8))

    shoot("antes_do_preset")
    scheduleEvent(phaseTier3, 300)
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
        return scheduleEvent(phaseCheckSeed, 1500)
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
