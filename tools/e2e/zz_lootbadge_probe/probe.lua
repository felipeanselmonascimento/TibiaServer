-- E2E do badge de loot container (2026-08-27): a bp assigned no Manage
-- Containers ganha o icone icon-loot-container no canto do slot (updateFlags
-- do gamelib), alimentado pelos binds novos Item:getQuickLootFlags/
-- getObtainFlags (parse do container type Manager no 0x6...).
--
-- Roteiro: loga @test2, pega o container do slot das costas, atribui como
-- loot container da categoria DEFAULT via g_game.openContainerQuickLoot
-- (mesmo caminho do Manage Containers), espera o updateThing do servidor e
-- confere flags + badge visivel no slot do inventario; depois limpa e
-- confere que o badge some.

local RESULTS = {}

local function rec(kind, name, ok, detail)
    RESULTS[#RESULTS + 1] = { kind = kind, name = name, ok = ok and true or false,
        detail = detail and tostring(detail) or nil }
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

local SLOT_BACK = InventorySlotBack or 3

local function slotWidget()
    local inv = modules.game_inventory
    local panel = inv and (inv.inventoryPanel or (inv.getInventoryPanel and inv.getInventoryPanel()))
    if not panel then
        -- fallback: procurar na arvore
        panel = g_ui.getRootWidget():recursiveGetChildById("inventoryPanel")
    end
    return panel and panel:getChildById("slot" .. SLOT_BACK)
end

local function medir(tag)
    local player = g_game.getLocalPlayer()
    local item = player:getInventoryItem(SLOT_BACK)
    local w = slotWidget()
    local badge = w and w.quicklootflags
    local flags = item and item.getQuickLootFlags and item:getQuickLootFlags() or "sem-bind"
    local obtain = item and item.getObtainFlags and item:getObtainFlags() or "sem-bind"
    rec(tag, "estado", true, string.format(
        "itemId=%s lootFlags=%s obtainFlags=%s badge=%s badgeVisivel=%s tooltip=%s",
        tostring(item and item:getId()), tostring(flags), tostring(obtain),
        tostring(badge ~= nil), tostring(badge and badge:isVisible()),
        badge and tostring(badge:getTooltip()):gsub("\n", "|") or "-"))
    return item, badge, flags, obtain
end

local function faseLimpar()
    -- action 1 = limpar loot container, action 5 = limpar obtain container:
    -- o badge so' some quando os DOIS flags zeram (regra do updateFlags)
    local dummy = { x = 65535, y = SLOT_BACK, z = 0 }
    g_game.openContainerQuickLoot(1, ObjectCategory.OBJECTCATEGORY_DEFAULT, dummy, 0, 0, false)
    g_game.openContainerQuickLoot(5, ObjectCategory.OBJECTCATEGORY_DEFAULT, dummy, 0, 0, false)
    scheduleEvent(function()
        local item, badge, flags, obtain = medir("apos-clear")
        shoot("apos_clear")
        rec("clear", "flags-zeraram", flags == 0 and obtain == 0,
            "lootFlags=" .. tostring(flags) .. " obtainFlags=" .. tostring(obtain))
        rec("clear", "badge-sumiu", badge ~= nil and not badge:isVisible(),
            "visivel=" .. tostring(badge and badge:isVisible()))
        flush(true)
        scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1000)
    end, 2500)
end

local function faseAssign()
    local player = g_game.getLocalPlayer()
    local item = player:getInventoryItem(SLOT_BACK)
    if not item then
        return fail("sem-container", "slot das costas vazio")
    end
    if not item.getQuickLootFlags then
        return fail("sem-bind", "Item:getQuickLootFlags nao existe (build velho?)")
    end

    medir("antes")
    shoot("antes")

    -- action 0 = atribuir loot container, action 4 = obtain (mesmo caminho do
    -- Manage Containers) — cobre os dois lados do badge
    local pos = { x = 65535, y = SLOT_BACK, z = 0 }
    g_game.openContainerQuickLoot(0, ObjectCategory.OBJECTCATEGORY_DEFAULT, pos, item:getId(), 0, false)
    g_game.openContainerQuickLoot(4, ObjectCategory.OBJECTCATEGORY_DEFAULT, pos, item:getId(), 0, false)

    scheduleEvent(function()
        local item2, badge, flags, obtain = medir("apos-assign")
        shoot("apos_assign")
        local flagsOk = type(flags) == "number" and flags > 0
        rec("assign", "flags-chegaram", flagsOk and type(obtain) == "number" and obtain > 0,
            "lootFlags=" .. tostring(flags) .. " obtainFlags=" .. tostring(obtain))
        rec("assign", "badge-visivel", badge ~= nil and badge:isVisible(),
            "badge=" .. tostring(badge ~= nil) .. " visivel=" .. tostring(badge and badge:isVisible()))
        rec("assign", "tooltip-loot", badge ~= nil and tostring(badge:getTooltip()):find("Loot container") ~= nil,
            badge and tostring(badge:getTooltip()):gsub("\n", "|") or "-")
        flush()
        faseLimpar()
    end, 2500)
end

local function entrar()
    local chars = L().G.characters
    if not chars or #chars == 0 then
        return fail("charlist", "sem personagens")
    end
    local c = chars[1]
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
            return scheduleEvent(faseAssign, 4000)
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
