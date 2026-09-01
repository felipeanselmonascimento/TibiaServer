-- Sanidade do Weapon Proficiency (2026-09-01). Loga na @test3 com o Sorcerer 3 (god via
-- runner), garante uma arma na mao esquerda (/i wand se preciso), ganha XP com
-- /proficiency, abre a janela (mods/game_proficiency, a UI oficial do port) e confere:
-- lista de armas montada, XP da arma equipada no cache e o aviso 0x5C de ganho.

local RESULTS = {}
local WAND_ID = 3074 -- wand of vortex
local XP_GIVE = 5000

local function rec(kind, name, ok, detail)
    RESULTS[#RESULTS + 1] = { kind = kind, name = name, ok = ok and true or false,
        detail = detail and tostring(detail) or nil }
end

local function flush(done)
    if done then
        RESULTS[#RESULTS + 1] = { kind = "done", name = "done", ok = true }
    end
    pcall(function() g_resources.writeFileContents("/probe_results.json", json.encode(RESULTS)) end)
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

local function P()
    return modules.game_proficiency
end

local xpEvents = {}
local function onXp(...)
    xpEvents[#xpEvents + 1] = table.concat({ ... }, ",")
end

local function faseJanela(weaponId)
    local ok, err = pcall(function()
        P().requestOpenWindow()
        P().show()
    end)
    if not ok then
        return fail("abrir-janela", err)
    end
    scheduleEvent(function()
        local WP = P().WeaponProficiency
        local visible = WP.window and WP.window:isVisible()
        rec("janela", "aberta", visible, tostring(visible))
        local cats, weapons = 0, 0
        for _, list in pairs(WP.itemList or {}) do
            cats = cats + 1
            weapons = weapons + #list
        end
        rec("janela", "lista-de-armas", weapons > 100, cats .. " categorias, " .. weapons .. " armas (proficiency.json)")
        local cached = WP.cacheList and WP.cacheList[weaponId]
        rec("janela", "xp-da-arma-no-cache", cached ~= nil and (cached.exp or 0) > 0,
            cached and ("exp=" .. tostring(cached.exp)) or "arma " .. weaponId .. " sem cache")
        -- 0x5C so sai no caminho de kill; via /proficiency o XP chega no refresh 0xC4.
        -- Informativo: o que valida o ganho e o xp-da-arma-no-cache acima.
        rec("xp", "aviso-0x5C-informativo", true, #xpEvents .. " eventos: " .. table.concat(xpEvents, " | "))
        shoot("proficiency")
        flush(true)
        scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1500)
    end, 3500)
end

local function faseXp()
    connect(g_game, { onWeaponProficiencyExperience = onXp })
    local left = modules.game_inventory.getLeftSlotItem()
    if left then
        rec("arma", "equipada", true, "id=" .. left:getId())
        g_game.talk("/proficiency " .. XP_GIVE)
        scheduleEvent(function() faseJanela(left:getId()) end, 3000)
        return
    end
    -- sem arma: cria uma wand e veste
    g_game.talk("/i " .. WAND_ID)
    scheduleEvent(function()
        local wand
        for _, container in pairs(g_game.getContainers() or {}) do
            for _, it in ipairs(container:getItems() or {}) do
                if it:getId() == WAND_ID then
                    wand = it
                end
            end
        end
        if not wand then
            local p = g_game.getLocalPlayer()
            for slot = 1, 10 do
                local it = p and p:getInventoryItem(slot)
                if it and it:getId() == WAND_ID then
                    wand = it
                end
            end
        end
        if not wand then
            return fail("arma", "wand " .. WAND_ID .. " nao apareceu apos /i")
        end
        g_game.move(wand, { x = 65535, y = 6, z = 0 }, 1) -- mao esquerda
        scheduleEvent(function()
            local eq = modules.game_inventory.getLeftSlotItem()
            rec("arma", "equipada", eq ~= nil, eq and ("id=" .. eq:getId()) or "mao esquerda vazia")
            if not eq then
                return fail("equipar", "nao equipou a wand")
            end
            g_game.talk("/proficiency " .. XP_GIVE)
            scheduleEvent(function() faseJanela(eq:getId()) end, 3000)
        end, 2000)
    end, 2000)
end

local function faseInicial()
    if not P() then
        return fail("modulo", "mods/game_proficiency nao carregado")
    end
    -- abre a mochila para o /i ter onde cair
    local p = g_game.getLocalPlayer()
    local back = p and p:getInventoryItem(3)
    if back then
        pcall(function() g_game.open(back) end)
    end
    scheduleEvent(faseXp, 2000)
end

local function entrar()
    local chars = L().G.characters
    if not chars or #chars == 0 then
        return fail("charlist", "sem personagens")
    end
    local c = chars[1]
    for _, entry in ipairs(chars) do
        if entry.name == "Sorcerer 3" then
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
            return scheduleEvent(faseInicial, 5000)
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
            L().EnterGame.doLogin("@test3", "test")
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
