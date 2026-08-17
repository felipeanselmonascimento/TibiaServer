-- E2E probe do sistema de Imbuement (mods/game_tibia_imbui).
-- Valida: janela do shrine (onOpenImbuementWindow), selecao de item via 0xB2
-- (onImbuementItem com catalogo por categoria â€” o campo .type do cast),
-- apply/clear de imbuement no item, criacao de scroll imbuido (blank scroll)
-- e uso do scroll no item. Requer zz_imbue_e2e.lua no server (conta @test3)
-- e percent=100 nas bases de imbuements.xml.
-- Char: Sorcerer 3. Resultado em /probe_results.json (ver run_imbue_probe.ps1).

local RESULTS = {}

local RES_BANK, RES_INV = 0, 1

local BLADE_ID = 43864
local BLANK_SCROLL_ID = 51442
local TEETH_ID = 9685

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

local function IM()
    return modules.game_imbuing.Imbuement
end

local function II()
    return modules.game_imbuing.ImbuementItem
end

local function IS()
    return modules.game_imbuing.ImbuementScroll
end

local function res(t)
    local p = g_game.getLocalPlayer()
    return p and p:getResourceValue(t) or -1
end

local function money()
    return res(RES_BANK) + res(RES_INV)
end

local function say(text)
    g_game.talk(text)
end

-- acha um item pelos containers abertos; devolve o proprio Item (com posicao)
local function findContainerItem(itemId)
    for _, container in pairs(g_game.getContainers()) do
        for _, item in ipairs(container:getItems()) do
            if item:getId() == itemId then
                return item
            end
        end
    end
    return nil
end

local function countContainerItems(itemId)
    local total = 0
    for _, container in pairs(g_game.getContainers()) do
        for _, item in ipairs(container:getItems()) do
            if item:getId() == itemId then
                total = total + item:getCount()
            end
        end
    end
    return total
end

local function imbuementsByType(list)
    local byType = { [0] = 0, [1] = 0, [2] = 0 }
    for _, imbu in pairs(list or {}) do
        if type(imbu) == "table" and imbu.type then
            byType[imbu.type] = (byType[imbu.type] or 0) + 1
        end
    end
    return byType
end

local function findImbuement(list, wantedType, namePart)
    for _, imbu in pairs(list or {}) do
        if type(imbu) == "table" and imbu.type == wantedType and tostring(imbu.name):find(namePart) then
            return imbu
        end
    end
    return nil
end

-- ===== fase 8: usar o scroll imbuido no item =====

local function phaseUseScroll(scrollItemId)
    local scroll = findContainerItem(scrollItemId)
    local blade = findContainerItem(BLADE_ID)
    if not scroll or not blade then
        return fail("scroll-uso", string.format("scroll=%s blade=%s", tostring(scroll), tostring(blade)))
    end

    g_game.useWith(scroll, blade)

    scheduleEvent(function()
        -- reabrir o item para conferir o slot ativo
        local blade2 = findContainerItem(BLADE_ID)
        if not blade2 then
            return fail("scroll-uso-reabrir", "blade sumiu?")
        end
        g_game.selectImbuementItem(blade2:getId(), blade2:getPosition(), blade2:getStackPos())
        scheduleEvent(function()
            local slot0 = II().activeSlots.slot0
            local active = slot0 and slot0[1] and slot0[1].id ~= 0
            rec("scroll", "aplicado-no-item", active and true or false,
                active and string.format("slot0=%s", slot0[1].name) or "slot0 vazio")
            shoot("scroll_applied")
            flush(true)
            scheduleEvent(function()
                g_game.safeLogout()
            end, 1000)
        end, 2500)
    end, 2500)
end

-- ===== fase 7: criar scroll imbuido (blank scroll + powerful vampirism) =====

local function phaseScrollCreate()
    -- garantir estado limpo (sem imbuingItem pendurado no server)
    g_game.closeImbuingWindow()
    scheduleEvent(function()
        say("!imbuetest open")
    end, 800)
    scheduleEvent(function()
        local moneyBefore = money()
        local blanksBefore = countContainerItems(BLANK_SCROLL_ID)
        local teethBefore = countContainerItems(TEETH_ID)

        g_game.selectImbuementScroll()

        scheduleEvent(function()
            local byType = imbuementsByType(IS().availableImbuements)
            rec("scroll", "catalogo", (byType[1] or 0) > 0 and (byType[2] or 0) > 0,
                string.format("intricate=%d powerful=%d", byType[1] or 0, byType[2] or 0))
            shoot("scroll_catalog")

            -- RENDER: a aba default (powerful) tem que criar TODOS os widgets
            local list = IS().window and IS().window:recursiveGetChildById("imbuementsList")
            local children = list and list:getChildren() or {}
            rec("scroll", "widgets-renderizados", #children == (byType[2] or 0),
                string.format("widgets=%d esperado=%d", #children, byType[2] or 0))

            local powerful = findImbuement(IS().availableImbuements, 2, "Vampirism")
            if not powerful then
                return fail("scroll-vampirism", "powerful vampirism nao esta' no catalogo")
            end

            g_game.applyImbuement(0, powerful.id)

            scheduleEvent(function()
                local moneyAfter = money()
                local blanksAfter = countContainerItems(BLANK_SCROLL_ID)
                local created = countContainerItems(51464) -- powerful vampirism scroll
                local teethAfter = countContainerItems(TEETH_ID)
                rec("scroll", "criado", blanksAfter == blanksBefore - 1 and created >= 1,
                    string.format("blanks %d->%d, scroll51464=%d, teeth %d->%d, money %d->%d (esperado -200000)",
                        blanksBefore, blanksAfter, created, teethBefore, teethAfter, moneyBefore, moneyAfter))
                shoot("scroll_created")
                phaseUseScroll(51464)
            end, 3000)
        end, 2500)
    end, 2500)
end

-- ===== fase 6: limpar o imbuement do item =====

local function phaseClear()
    local moneyBefore = money()

    g_game.clearImbuement(0)

    scheduleEvent(function()
        local blade = findContainerItem(BLADE_ID)
        if not blade then
            return fail("clear-reabrir", "blade nao encontrada")
        end
        g_game.selectImbuementItem(blade:getId(), blade:getPosition(), blade:getStackPos())
        scheduleEvent(function()
            local slot0 = II().activeSlots.slot0
            local cleared = not (slot0 and slot0[1] and slot0[1].id ~= 0)
            rec("clear", "slot-limpo", cleared,
                string.format("money %d->%d (esperado -15000)", moneyBefore, money()))
            shoot("after_clear")
            phaseScrollCreate()
        end, 2500)
    end, 2500)
end

-- ===== fase 5: aplicar Vampirism basic no slot 0 =====

local function phaseApply()
    local basic = findImbuement(II().availableImbuements, 0, "Vampirism")
    if not basic then
        return fail("apply-vampirism", "basic vampirism nao esta' no catalogo do item")
    end

    local moneyBefore = money()
    local teethBefore = countContainerItems(TEETH_ID)

    g_game.applyImbuement(0, basic.id)

    scheduleEvent(function()
        local blade = findContainerItem(BLADE_ID)
        if not blade then
            return fail("apply-reabrir", "blade nao encontrada")
        end
        g_game.selectImbuementItem(blade:getId(), blade:getPosition(), blade:getStackPos())
        scheduleEvent(function()
            local slot0 = II().activeSlots.slot0
            local active = slot0 and slot0[1] and slot0[1].id ~= 0
            local teethAfter = countContainerItems(TEETH_ID)
            rec("apply", "slot0-ativo", active and teethAfter == teethBefore - 25,
                string.format("%s | teeth %d->%d (esperado -25), money %d->%d (esperado -5000)",
                    active and slot0[1].name or "slot vazio", teethBefore, teethAfter, moneyBefore, money()))
            shoot("after_apply")
            phaseClear()
        end, 2500)
    end, 2500)
end

-- ===== fase 4: selecionar o item (0xB2 action 1) =====

local function phaseSelectItem(tries)
    tries = tries or 0

    local blade = findContainerItem(BLADE_ID)
    if not blade then
        if tries < 5 then
            -- container pode demorar/ter falhado; tenta reabrir
            local lp = g_game.getLocalPlayer()
            local back = lp and lp:getInventoryItem(3)
            if back then
                g_game.open(back)
            end
            scheduleEvent(function() phaseSelectItem(tries + 1) end, 2000)
            return
        end
        local n = 0
        for _ in pairs(g_game.getContainers()) do
            n = n + 1
        end
        return fail("select-item", string.format("blade nao esta' em container aberto (containers=%d)", n))
    end

    g_game.selectImbuementItem(blade:getId(), blade:getPosition(), blade:getStackPos())

    scheduleEvent(function()
        local imbuements = II().availableImbuements
        local byType = imbuementsByType(imbuements)
        local visible = IM().window and IM().window:isVisible()
        -- blade tem life leech + mana leech + crit + skillboost sword no XML
        rec("item", "catalogo-por-categoria", (byType[0] or 0) > 0 and (byType[1] or 0) > 0 and (byType[2] or 0) > 0,
            string.format("visivel=%s basic=%d intricate=%d powerful=%d slots=%d",
                tostring(visible), byType[0] or 0, byType[1] or 0, byType[2] or 0, II().slots))
        shoot("item_catalog")

        if (byType[0] or 0) == 0 then
            return fail("item-catalogo", "catalogo basic vazio (campo type?)")
        end

        -- RENDER: todos os widgets da aba basic tem que existir (o loop de
        -- criacao morria no 1o widget quando needItems vinha como lista) e o
        -- clique num widget tem que montar os materiais com contagem X/Y
        local list = IM().selectImbue:recursiveGetChildById("imbuementsList")
        local children = list and list:getChildren() or {}
        rec("item", "widgets-renderizados", #children == (byType[0] or 0),
            string.format("widgets=%d esperado=%d", #children, byType[0] or 0))

        if children[1] then
            local okClick, errClick = pcall(function()
                children[1].onClick()
            end)
            local reqItem = IM().selectImbue:recursiveGetChildById("requiredItems")
            local countTxt = reqItem and reqItem:getChildById("item1") and reqItem:getChildById("item1").count:getText() or "?"
            rec("item", "clique-no-widget", okClick and countTxt:find("^%d+/%d+$") ~= nil,
                string.format("err=%s materiais=%s", tostring(errClick), countTxt))
            shoot("item_widget_click")
        end

        phaseApply()
    end, 2500)
end

-- ===== fase 3: abrir a mochila (para achar os itens com posicao) =====

local function phaseOpenBackpack()
    local lp = g_game.getLocalPlayer()
    local back = lp and lp:getInventoryItem(3) -- InventorySlotBack
    if not back then
        return fail("backpack", "sem mochila no slot")
    end
    g_game.open(back)
    scheduleEvent(phaseSelectItem, 2500)
end

-- ===== fase 2: seed + janela do shrine =====

local function waitWindow(tries)
    local visible = IM().window and IM().window:isVisible()
    if visible then
        rec("janela", "abriu", true)
        shoot("imbue_open")
        phaseOpenBackpack()
        return
    end
    if tries > 15 then
        return fail("janela", "onOpenImbuementWindow nao chegou")
    end
    scheduleEvent(function() waitWindow(tries + 1) end, 1000)
end

local function phaseSeed()
    if not modules.game_imbuing then
        return fail("modulo", "game_tibia_imbui nao carregado")
    end
    say("!imbuetest seed")
    waitWindow(0)
end

-- ===== fases 0-1: login @test3 / Sorcerer 3 =====

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(phaseSeed, 3000)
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
        local c = nil
        for _, entry in ipairs(chars) do
            if entry.name == "Sorcerer 3" then
                c = entry
            end
        end
        if not c then
            return fail("characters", "Sorcerer 3 nao esta' na charlist")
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
            L().EnterGame.doLogin("@test3", "test")
        end)
        rec("login", "doLogin", ok, err)
        flush()
        if not ok then
            return fail("doLogin", err)
        end
        waitCharacters(0)
    end, 8000)
end

function terminate()
end
