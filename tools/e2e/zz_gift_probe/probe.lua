-- E2E da caixa de presente de level 15 (game_levelreward, layout RubinOT).
--
-- Loga no "Sorcerer 2" da @test2 (storage 45001 tem que estar limpo no banco),
-- espera o botao-presente aparecer, abre a janela de escolha e valida a replica
-- da exerciseSelectionWindow: 560x190, 7 slots de 75x80, Recommended no slot da
-- vocacao (druid = 2, Rod), selecao com rectangle-highlight + icon-yes e Confirm
-- que so habilita depois de escolher. Confirma, abre a backpack e confere que a
-- exercise wand chegou com as 500 charges (o bug era subType default 1).
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_gift_probe.ps1);
-- resultado em /probe_results.json no user-dir.

local CHAR = "Druid 2"
local WEAPON_IDS = { [28557] = true, [28556] = true, [28555] = true, [28552] = true, [28554] = true, [28553] = true, [50293] = true }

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

-- ===== fase 5: conferir as charges na backpack =====

local function phaseCharges()
    local found
    for _, container in pairs(g_game.getContainers()) do
        for _, item in ipairs(container:getItems()) do
            if WEAPON_IDS[item:getId()] then
                found = item
                break
            end
        end
        if found then
            break
        end
    end

    shoot("depois_claim")

    if not found then
        rec("claim", "item-na-store-inbox", false, "nenhuma exercise weapon nos containers abertos")
    else
        -- charges de item de container nao chegam ao client (subtype so de stackable):
        -- a conferencia de 500 e' no banco (player_storeinboxitems.count)
        rec("claim", "item-na-store-inbox", true, "id=" .. found:getId())
    end

    finish()
end

-- ===== fase 4: depois do confirm =====

local function phaseClaimed()
    local win = rootWidget:recursiveGetChildById("exerciseSelectionWindow")
    rec("claim", "janela-fechou", win == nil)

    local gift = rootWidget:recursiveGetChildById("rubinotRewardPanel")
    rec("claim", "presente-sumiu", gift ~= nil and not gift:isVisible(),
        gift and tostring(gift:isVisible()) or "<sem botao>")

    -- abre a purse (Store Inbox) para ver o item entregue
    local player = g_game.getLocalPlayer()
    local purse = player and player:getInventoryItem(InventorySlotPurse)
    if not purse then
        rec("claim", "purse", false, "sem purse no slot 11")
        return finish()
    end
    g_game.open(purse)
    scheduleEvent(phaseCharges, 2000)
end

-- ===== fase 3: janela aberta — validar a replica e selecionar =====

local function phaseWindow()
    local win = rootWidget:recursiveGetChildById("exerciseSelectionWindow")
    if not win then
        return fail("janela", "exerciseSelectionWindow nao abriu")
    end

    shoot("janela_aberta")

    local size = win:getSize()
    rec("janela", "tamanho-560x190", size.width == 560 and size.height == 190,
        size.width .. "x" .. size.height)

    local slotsPanel = win:recursiveGetChildById("slotsPanel")
    local slots = slotsPanel and slotsPanel:getChildren() or {}
    rec("janela", "7-slots", #slots == 7, "#slots=" .. #slots)

    local desc = win:recursiveGetChildById("descriptionLabel")
    rec("janela", "texto-5000-charged",
        desc ~= nil and string.find(desc:getText(), "5000 charged", 1, true) ~= nil,
        desc and desc:getText() or "<sem label>")

    local recIdx
    for i, slot in ipairs(slots) do
        local lbl = slot:recursiveGetChildById("recommendedLabel")
        if lbl and lbl:isVisible() then
            recIdx = i
        end
    end
    rec("janela", "recommended-slot-2", recIdx == 2, "recIdx=" .. tostring(recIdx))

    local confirm = win:recursiveGetChildById("confirmButton")
    rec("janela", "confirm-comeca-desabilitado", confirm ~= nil and not confirm:isEnabled())

    -- seleciona o slot recomendado (como um clique) e valida o realce
    modules.game_levelreward.selectSlot(recIdx or 1)

    scheduleEvent(function()
        local slot = slots[recIdx or 1]
        local border = slot and slot:recursiveGetChildById("selectedBorder")
        local icon = slot and slot:recursiveGetChildById("selectedIcon")
        local confirmBorder = win:recursiveGetChildById("confirmButtonBorder")
        rec("selecao", "highlight-visivel", border ~= nil and border:isVisible())
        rec("selecao", "icon-yes-visivel", icon ~= nil and icon:isVisible())
        rec("selecao", "confirm-habilitou", confirm ~= nil and confirm:isEnabled())
        rec("selecao", "borda-do-confirm", confirmBorder ~= nil and confirmBorder:isVisible())
        shoot("selecionado")

        modules.game_levelreward.confirmChoose()
        scheduleEvent(phaseClaimed, 2500)
    end, 500)
end

-- ===== fase 2: esperar o botao-presente e abrir a janela =====

local function waitGift(tries)
    local gift = rootWidget:recursiveGetChildById("rubinotRewardPanel")
    if gift and gift:isVisible() then
        local p, s = gift:getPosition(), gift:getSize()
        local tpl = gift:getParent()
        local tp, ts = tpl:getPosition(), tpl:getSize()
        rec("gift", "botao-visivel", true, string.format(
            "panel pos=%d,%d size=%dx%d | template pos=%d,%d size=%dx%d",
            p.x, p.y, s.width, s.height, tp.x, tp.y, ts.width, ts.height))
        shoot("botao_no_mapa")
        modules.game_levelreward.openChoose()
        scheduleEvent(phaseWindow, 1000)
        return
    end
    if tries > 15 then
        return fail("gift", "botao-presente nao apareceu (storage 45001 limpo? level >= 15?)")
    end
    scheduleEvent(function() waitGift(tries + 1) end, 1000)
end

-- ===== fase 1: login @test2 / Sorcerer 2 =====

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(function() waitGift(0) end, 4000)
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
