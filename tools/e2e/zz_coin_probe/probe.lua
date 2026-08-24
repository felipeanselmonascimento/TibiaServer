-- E2E do "use" em 100 gold coins: sem mira + conversao em platinum.
--
-- O appearances oficial traz gold/platinum/crystal coin com a flag `multiuse`,
-- e todo caminho de use do client (menu, clique classico, smart click) abre a
-- MIRA quando isMultiUse() — a "garrinha". O fix tira a flag das tres moedas
-- (tools/items_flag.py, mesmo remedio da tocha da Newhaven); o servidor ja
-- trocava certo (change_gold.lua). Este probe loga no Druid 2 (que ganhou 100
-- gold via banco), abre a backpack, valida isMultiUse()==false nas moedas e da
-- g_game.use na pilha de 100 — tem que virar platinum.
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_coin_probe.ps1).

local CHAR = "Druid 2"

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

local function findInContainers(itemId, minCount)
    for _, container in pairs(g_game.getContainers()) do
        for _, item in ipairs(container:getItems()) do
            if item:getId() == itemId and (not minCount or item:getCount() >= minCount) then
                return item
            end
        end
    end
    return nil
end

-- ===== fase 3: depois do use =====

local function phaseAfterUse()
    shoot("depois_do_use")

    local platinum = findInContainers(3035)
    rec("troca", "virou-platinum", platinum ~= nil,
        platinum and ("platinum x" .. platinum:getCount()) or "sem platinum nos containers")

    local gold100 = findInContainers(3031, 100)
    rec("troca", "pilha-de-100-sumiu", gold100 == nil)

    finish()
end

-- ===== fase 2: achar as moedas e usar =====

local function phaseUse()
    -- a flag multiuse e' a condicao exata da mira em todos os caminhos de use
    for _, id in ipairs({ 3031, 3035, 3043 }) do
        local tt = g_things.getThingType(id, ThingCategoryItem)
        rec("flag", "sem-multiuse-" .. id, tt ~= nil and not tt:isMultiUse())
    end

    local gold = findInContainers(3031, 100)
    if not gold then
        return fail("gold", "pilha de 100 gold nao achada nos containers abertos")
    end

    shoot("antes_do_use")
    g_game.use(gold)
    scheduleEvent(phaseAfterUse, 2000)
end

-- ===== fase 1b: abrir a backpack =====

local function phaseOpenBackpack()
    local player = g_game.getLocalPlayer()
    local bp = player and player:getInventoryItem(InventorySlotBack)
    if not bp then
        return fail("backpack", "sem backpack equipada")
    end
    g_game.open(bp)
    scheduleEvent(phaseUse, 2000)
end

-- ===== fase 1: login =====

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(phaseOpenBackpack, 4000)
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
