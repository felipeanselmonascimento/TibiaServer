-- E2E da aba "Sparks" da Game Store (rubinot_special_sparks.lua).
--
-- Pergunta que ele responde: o sparkle comprado cai na purse (Store Inbox) e
-- SAI de la para a mochila como qualquer item?
--
-- Ate 2026-08-21 nao saia: o offer nao trazia `movable = true`, entao o
-- Player:addItemStoreInbox carimbava ITEM_ATTRIBUTE_STORE + dono e o
-- Game::checkMoveItemToCylinder so liberava depot ou chao de casa PROPRIA --
-- arrastar para a mochila devolvia "This item cannot be moved there".
--
-- A purse e ESVAZIADA de sparkles antes da compra: sem isso o teste move um
-- sparkle de rodada anterior (ja destravado) e passa por engano.
--
-- SPARKLE_PROBE_NOBUY=1 pula a compra e move o sparkle que JA esta na purse --
-- e assim que se testa o creaturescript SparklesUnlock, que destrava no login
-- o que foi comprado antes do fix.
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_sparkle_probe.ps1).
-- Conta @test2 (Knight 2), precisa de 160+ coins.

local RESULTS = {}
local SPARKLE_ID = 55005 -- Special Sparkles (green)
local OFFER_NAME = "Special Sparkles (green)"

local cancels = {}
local purseContainer, backpack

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

local function S()
    return modules.game_store
end

-- ===== login =====

local entrar

local function waitOnline(tries, cb)
    if g_game.isOnline() then
        return scheduleEvent(cb, 4000)
    end
    if tries > 60 then
        return fail("online", "timeout esperando entrar em jogo")
    end
    scheduleEvent(function() waitOnline(tries + 1, cb) end, 1000)
end

local function waitCharacters(tries, cb)
    local chars = L().G.characters
    if chars and #chars > 0 then
        local c
        for _, entry in ipairs(chars) do
            if entry.name == "Knight 2" then
                c = entry
            end
        end
        if not c then
            return fail("characters", "Knight 2 nao esta na charlist")
        end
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
        return waitOnline(0, cb)
    end
    if tries > 30 then
        return fail("characters", "timeout esperando charlist")
    end
    scheduleEvent(function() waitCharacters(tries + 1, cb) end, 1000)
end

entrar = function(cb)
    L().CharacterList.exitLagLoaded = true
    local ok, err = pcall(function()
        L().EnterGame.doLogin("@test2", "test")
    end)
    if not ok then
        return fail("doLogin", err)
    end
    waitCharacters(0, cb)
end

-- ===== containers =====

local function findStoreInbox()
    for _, c in pairs(g_game.getContainers()) do
        if c:getName():lower():find("store inbox") then
            return c
        end
    end
end

local function findBackpack()
    for _, c in pairs(g_game.getContainers()) do
        if not c:getName():lower():find("store inbox") then
            return c
        end
    end
end

local function sparklesIn(container)
    local list = {}
    local slot = 0
    for _, item in ipairs(container:getItems()) do
        if item:getId() == SPARKLE_ID then
            list[#list + 1] = { item = item, slot = slot }
        end
        slot = slot + 1
    end
    return list
end

local function abrirContainers(n, cb)
    purseContainer = findStoreInbox()
    backpack = findBackpack()
    if purseContainer and backpack then
        return cb()
    end
    if n > 8 then
        return fail("containers", string.format("purse=%s mochila=%s",
            tostring(purseContainer ~= nil), tostring(backpack ~= nil)))
    end
    local player = g_game.getLocalPlayer()
    if not purseContainer then
        local purse = player:getInventoryItem(InventorySlotPurse)
        if purse then
            pcall(function() g_game.use(purse) end)
        end
    end
    if not backpack then
        local back = player:getInventoryItem(InventorySlotBack)
        if back then
            pcall(function() g_game.use(back) end)
        end
    end
    scheduleEvent(function() abrirContainers(n + 1, cb) end, 1500)
end

-- ===== fase 4: conferir o move =====

local antesBag, antesPurse

local function phaseCheckMoved()
    local naMochila = #sparklesIn(backpack)
    local naPurse = #sparklesIn(purseContainer)

    shoot("apos_move")
    rec("move", "saiu_da_purse",
        naMochila == antesBag + 1 and naPurse == antesPurse - 1,
        string.format("mochila %d -> %d, purse %d -> %d%s",
            antesBag, naMochila, antesPurse, naPurse,
            #cancels > 0 and (" | cancel: " .. table.concat(cancels, " / ")) or ""))
    flush(true)
end

-- ===== fase 3: mover o sparkle da purse para a mochila =====

local function phaseMove(tries)
    tries = tries or 0
    -- reabre/reobtem: a loja fecha o container da purse ao abrir, e a referencia
    -- velha nunca mais recebe update -- o sparkle recem comprado "sumia"
    local atual = findStoreInbox()
    if atual then
        purseContainer = atual
    else
        local purse = g_game.getLocalPlayer():getInventoryItem(InventorySlotPurse)
        if purse then
            pcall(function() g_game.use(purse) end)
        end
    end
    local naPurse = purseContainer and sparklesIn(purseContainer) or {}
    if #naPurse == 0 then
        if tries < 8 then
            return scheduleEvent(function() phaseMove(tries + 1) end, 1500)
        end
        local abertos = {}
        for _, c in pairs(g_game.getContainers()) do
            abertos[#abertos + 1] = c:getName() .. "(" .. c:getItemsCount() .. ")"
        end
        return fail("purse", "nenhum sparkle na store inbox para mover; abertos: "
            .. table.concat(abertos, ", "))
    end
    backpack = findBackpack() or backpack

    antesBag = #sparklesIn(backpack)
    antesPurse = #naPurse
    rec("purse", "alvo", true, string.format("slot %d (mochila=%d, purse=%d)",
        naPurse[1].slot, antesBag, antesPurse))
    shoot("antes_do_move")

    local ok, err = pcall(function()
        g_game.move(naPurse[1].item, backpack:getSlotPosition(0), 1)
    end)
    if not ok then
        return fail("move", err)
    end
    scheduleEvent(phaseCheckMoved, 2500)
end

-- ===== fase 2: esvaziar a purse e comprar =====

local function phaseBuy()
    if not S() then
        return fail("modulo", "game_store nao carregado")
    end

    local function selecionarEComprar(tries)
        local offersPanel = S().Offers.displayPanel
            and S().Offers.displayPanel:recursiveGetChildById("offers")

        local target
        if offersPanel then
            for _, child in ipairs(offersPanel:getChildren()) do
                if child.offer and child.offer.name == OFFER_NAME then
                    target = child
                    break
                end
            end
        end

        if not target then
            if tries > 15 then
                return fail("busca", "oferta nao apareceu na busca")
            end
            return scheduleEvent(function() selecionarEComprar(tries + 1) end, 1000)
        end

        rec("busca", "oferta", true, "id " .. tostring(target.offer.id))
        S().offerCheckBox:selectWidget(target)

        scheduleEvent(function()
            local ok, err = pcall(function()
                S().Offers.displayPanel.buy1.onClick()
            end)
            if not ok then
                return fail("compra", err)
            end

            scheduleEvent(function()
                if S().buyOfferWindow:isVisible() then
                    local ok2, err2 = pcall(function()
                        S().buyOfferWindow.okBuyButton.onClick()
                    end)
                    if not ok2 then
                        return fail("compra", err2)
                    end
                end
                rec("compra", "comprado", true, OFFER_NAME)
                flush()
                scheduleEvent(function()
                    pcall(function() S().storeWindow:hide() end)
                    phaseMove()
                end, 3000)
            end, 800)
        end, 2500)
    end

    local ok, err = pcall(function() g_game.openStore(0, "") end)
    if not ok then
        return fail("openStore", err)
    end

    scheduleEvent(function()
        local ok2, err2 = pcall(function()
            g_game.requestStoreOffers(5, "Special Sparkles", 0) -- OPEN_SEARCH
        end)
        if not ok2 then
            return fail("busca", err2)
        end
        scheduleEvent(function() selecionarEComprar(0) end, 2000)
    end, 3000)
end

-- tira da purse tudo que sobrou de rodada anterior, senao o move do teste
-- acerta um sparkle ja destravado e o resultado nao vale nada
local function phaseDrain(round)
    round = round or 0
    local naPurse = sparklesIn(purseContainer)
    if #naPurse == 0 or round > 6 then
        rec("limpeza", "purse_vazia", #naPurse == 0,
            string.format("sobraram %d sparkle(s) na purse apos %d rodadas", #naPurse, round))
        return phaseBuy()
    end
    pcall(function()
        g_game.move(naPurse[1].item, backpack:getSlotPosition(0), 1)
    end)
    scheduleEvent(function() phaseDrain(round + 1) end, 1500)
end

function init()
    connect(g_game, {
        onTextMessage = function(mode, text)
            if text and (text:find("cannot be moved") or text:find("not possible")
                or text:find("Sorry")) then
                cancels[#cancels + 1] = text
            end
        end
    })

    scheduleEvent(function()
        if not L() then
            return fail("client_login", "modulo ausente")
        end
        entrar(function()
            local semCompra = os.getenv("SPARKLE_PROBE_NOBUY") == "1"
            rec("login", "online", true, "Knight 2 online"
                .. (semCompra and " (modo NOBUY: move o sparkle que ja esta na purse)" or ""))
            flush()
            abrirContainers(0, function()
                rec("containers", "abertos", true, string.format("%s + %s",
                    purseContainer:getName(), backpack:getName()))
                if semCompra then
                    phaseMove()
                else
                    phaseDrain()
                end
            end)
        end)
    end, 8000)
end

function terminate()
end
