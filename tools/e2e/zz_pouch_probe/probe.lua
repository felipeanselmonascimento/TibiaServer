-- E2E da Loot Pouch (gold pouch 23721) da Game Store.
--
-- Prova que a mochila da loja funciona de ponta a ponta:
--   1. a oferta chega na categoria "Items" (Elysera Special) com preco 390
--   2. a compra debita 390 coins e entrega o item na Store Inbox
--   3. a oferta vira "ja tem" (OFFER_TYPE_ITEM_UNIQUE) e a 2a compra nao passa
--   4. a pouch abre como container (paginada)
--   5. moeda entra na pouch; item que nao e moeda e recusado com mensagem
--   6. da para marcar a pouch como container de loot da categoria Gold (30)
--   7. quick loot de um corpo manda o ouro para dentro dela
--   8. as rotas de UI do client (Item:isLootPouch, g_game.updateLootContainer)
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (ver run_pouch_probe.ps1);
-- depende do talkaction !pouchtest (tools/e2e/zz_pouch_e2e.lua) no datapack.
-- Resultado em /probe_results.json no user-dir.

local ACCOUNT = "@test2"
local PASSWORD = "test"

local GOLD_POUCH = 23721
local GOLD_COIN = 3031
local ROPE = 3003
local POUCH_PRICE = 390
local START_COINS = 1000
local CORPSE_GOLD = 77
local OBJECTCATEGORY_GOLD = 30
local OPEN_CATEGORY = 2 -- Store.lua do mod game_store
local STORE_CATEGORY = "Items"

local RESULTS = {}
local STATE = nil          -- ultimo state do servidor
local MESSAGES = {}        -- mensagens de texto recebidas (para achar recusa)
local STORE_DATA = nil     -- ultimo pacote de ofertas da loja
local OFFER = nil          -- oferta "Loot Pouch"
local TOTAL_BEFORE_BUY = nil
local TOTAL_AFTER_BUY = nil
local POUCH_CONTAINER = nil
local POUCH_ITEM = nil
local GOLD_BEFORE_LOOT = 0
local OPEN_ERROR = nil

-- ===== resultado =====

local function rec(kind, name, ok, detail)
    RESULTS[#RESULTS + 1] = {
        kind = kind,
        name = name,
        ok = ok and true or false,
        detail = detail and tostring(detail) or nil
    }
    print(string.format("[pouch-probe] %s/%s ok=%s %s", kind, name,
        tostring(ok and true or false), tostring(detail or "")))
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

local function finish()
    flush(true)
    scheduleEvent(function()
        pcall(function() g_game.safeLogout() end)
    end, 1200)
end

local function fail(name, detail)
    rec("fail", name, false, detail)
    shoot("fail_" .. name)
    finish()
end

-- ===== canal com o talkaction !pouchtest =====

local function parseState(text)
    local state = { raw = text }
    for key, value in text:gmatch("(%w+)=([^%s]+)") do
        state[key] = tonumber(value) or value
    end
    return state
end

local function onText(mode, text)
    if not text then
        return
    end

    MESSAGES[#MESSAGES + 1] = text
    if #MESSAGES > 60 then
        table.remove(MESSAGES, 1)
    end

    local payload = text:match("^E2EPOUCH%s+(.*)$")
    if payload and payload:match("^state ") then
        STATE = parseState(payload)
    end
end

local function say(command)
    MESSAGES = {}
    local ok, err = pcall(function() g_game.talk("!pouchtest " .. command) end)
    if not ok then
        rec("talk", command, false, err)
    end
end

-- pede o estado e espera a resposta com a tag pedida
local function queryState(tag, callback, tries)
    tries = tries or 0
    if tries == 0 then
        STATE = nil
        say("state " .. tag)
    end

    if STATE and STATE.tag == tag then
        return callback(STATE)
    end

    if tries > 24 then -- 12s
        return fail("state_" .. tag, "servidor nao respondeu !pouchtest state | mensagens recebidas: "
            .. (#MESSAGES > 0 and table.concat(MESSAGES, " // ") or "NENHUMA"))
    end

    scheduleEvent(function() queryState(tag, callback, tries + 1) end, 500)
end

local function messageMatching(pattern)
    for _, text in ipairs(MESSAGES) do
        if text:lower():find(pattern:lower(), 1, true) then
            return text
        end
    end
    return nil
end

local function countInList(list, id)
    local total = 0
    for entryId in tostring(list or ""):gmatch("(%d+):%d+") do
        if tonumber(entryId) == id then
            total = total + 1
        end
    end
    return total
end

local function amountInList(list, id)
    local total = 0
    for entryId, count in tostring(list or ""):gmatch("(%d+):(%d+)") do
        if tonumber(entryId) == id then
            total = total + tonumber(count)
        end
    end
    return total
end

-- ===== containers do client =====

local function findOpenContainerWithItem(itemId)
    for _, container in pairs(g_game.getContainers()) do
        for _, item in ipairs(container:getItems() or {}) do
            if item:getId() == itemId then
                return container, item
            end
        end
    end
    return nil, nil
end

local function findOpenContainerById(containerItemId)
    for _, container in pairs(g_game.getContainers()) do
        local containerItem = container:getContainerItem()
        if containerItem and containerItem:getId() == containerItemId then
            return container
        end
    end
    return nil
end

local function openContainersDump()
    local parts = {}
    for id, container in pairs(g_game.getContainers()) do
        local containerItem = container:getContainerItem()
        parts[#parts + 1] = string.format("%s=%s(item %s, %d itens)", tostring(id),
            tostring(container:getName()), tostring(containerItem and containerItem:getId()),
            #(container:getItems() or {}))
    end
    return #parts > 0 and table.concat(parts, ", ") or "nenhum"
end

local function waitFor(name, condition, onOk, timeoutMs, tries)
    tries = tries or 0
    local value = condition()
    if value then
        return onOk(value)
    end
    if tries * 500 > (timeoutMs or 10000) then
        return fail(name, string.format("timeout esperando %s | containers abertos: %s | erro de open: %s | msgs: %s",
            name, openContainersDump(), tostring(OPEN_ERROR),
            #MESSAGES > 0 and table.concat(MESSAGES, " // ") or "nenhuma"))
    end
    scheduleEvent(function() waitFor(name, condition, onOk, timeoutMs, tries + 1) end, 500)
end

-- ===== declaracao antecipada das fases =====

local phaseReset
local phaseStoreOffer
local phaseBuy
local phaseUnique
local phaseOpen
local phaseCoins
local phaseLootContainer
local phaseQuickLoot
local runQuickLoot
local phaseUiGaps
local phaseCleanup

-- ===== fase 1: reset =====

phaseReset = function()
    say("reset " .. START_COINS)

    scheduleEvent(function()
        queryState("boot", function(state)
            TOTAL_BEFORE_BUY = tonumber(state.total)
            rec("setup", "reset", state.pouch == 0 and state.coins == START_COINS,
                string.format("pouch=%s coins=%s tcoins=%s total=%s premium=%s", tostring(state.pouch),
                    tostring(state.coins), tostring(state.tcoins), tostring(state.total), tostring(state.premium)))
            rec("setup", "premium", (tonumber(state.premium) or 0) > 0,
                "getManagedContainer so aceita categoria != Default com premium (player.cpp:1610) -- premiumDays=" .. tostring(state.premium))
            flush()
            phaseStoreOffer()
        end)
    end, 1500)
end

-- ===== fase 2: a oferta na loja =====

local function findOffer(storeData, name)
    for _, offer in ipairs((storeData or {}).offers or {}) do
        if offer.name == name then
            return offer
        end
    end
    return nil
end

local function disabledReasonOf(storeData, offer)
    local sub = (offer.subOffers or {})[1]
    if not sub or not sub.disabled then
        return nil
    end
    local reasons = (storeData or {}).disableReasons or {}
    return reasons[(sub.reasonIdDisable or 0) + 1] or ("reasonId " .. tostring(sub.reasonIdDisable))
end

local function requestCategory(callback)
    STORE_DATA = nil
    pcall(function()
        if modules.game_store and modules.game_store.showStoreWindow then
            modules.game_store.showStoreWindow()
        end
    end)
    pcall(function() g_game.requestStoreOffers(OPEN_CATEGORY, STORE_CATEGORY, 0) end)

    waitFor("categoria_" .. STORE_CATEGORY, function()
        if STORE_DATA and findOffer(STORE_DATA, "Loot Pouch") then
            return STORE_DATA
        end
        return nil
    end, function(storeData)
        callback(storeData, findOffer(storeData, "Loot Pouch"))
    end, 15000)
end

phaseStoreOffer = function()
    requestCategory(function(storeData, offer)
        OFFER = offer
        local sub = (offer.subOffers or {})[1] or {}

        rec("store", "oferta", true, string.format("categoria=%s offerId=%s tipo=%s",
            tostring(storeData.categoryName), tostring(sub.id), tostring(offer.type)))
        rec("store", "item", offer.itemId == GOLD_POUCH,
            string.format("itemId=%s (esperado %d)", tostring(offer.itemId), GOLD_POUCH))
        rec("store", "preco", sub.price == POUCH_PRICE,
            string.format("price=%s (esperado %d)", tostring(sub.price), POUCH_PRICE))
        rec("store", "habilitada", not sub.disabled,
            string.format("disabled=%s reason=%s", tostring(sub.disabled), tostring(disabledReasonOf(storeData, offer))))
        shoot("store_offer")
        flush()

        if offer.itemId ~= GOLD_POUCH or not sub.id then
            return fail("oferta", "oferta da Loot Pouch nao veio utilizavel")
        end

        phaseBuy()
    end)
end

-- ===== fase 3: a compra =====

local function buyOffer(label)
    local sub = (OFFER.subOffers or {})[1]
    local viaModule = false

    pcall(function()
        local button = g_ui.createWidget("UIWidget", g_ui.getRootWidget())
        button:setId("okBuyButton")
        button:hide()
        if modules.game_store and modules.game_store.onBuyOffer then
            modules.game_store.onBuyOffer(button, sub.id, OFFER.type)
            viaModule = true
        end
        button:destroy()
    end)

    if not viaModule then
        pcall(function() g_game.buyStoreOffer(sub.id, OFFER.type, "", 0) end)
    end

    rec("compra", label .. "_envio", true,
        viaModule and "pela rota do modulo (game_store.onBuyOffer)" or "pelo bind g_game.buyStoreOffer")
end

phaseBuy = function()
    buyOffer("1a")

    scheduleEvent(function()
        queryState("buy", function(state)
            local hasPouch = state.pouch == 1
            local inInbox = countInList(state.inbox, GOLD_POUCH) == 1
            TOTAL_AFTER_BUY = tonumber(state.total)

            rec("compra", "entrega", hasPouch,
                string.format("pouch=%s pouchcap=%s", tostring(state.pouch), tostring(state.pouchcap)))
            rec("compra", "store_inbox", inInbox, "inbox=" .. tostring(state.inbox))
            rec("compra", "debito", TOTAL_AFTER_BUY == TOTAL_BEFORE_BUY - POUCH_PRICE,
                string.format("total de coins %s -> %s (esperado -%d) | coins=%s tcoins=%s",
                    tostring(TOTAL_BEFORE_BUY), tostring(TOTAL_AFTER_BUY), POUCH_PRICE,
                    tostring(state.coins), tostring(state.tcoins)))
            rec("compra", "getLootPouch", state.lootpouch == 1,
                "Player::getLootPouch -- fonte do auto loot de ouro e do sell-all-loot do NPC")
            shoot("after_buy")
            flush()

            if not hasPouch then
                return fail("entrega", "a compra nao entregou a pouch")
            end

            phaseUnique()
        end)
    end, 4000)
end

-- ===== fase 4: OFFER_TYPE_ITEM_UNIQUE =====

phaseUnique = function()
    requestCategory(function(storeData, offer)
        local sub = (offer.subOffers or {})[1] or {}
        local reason = disabledReasonOf(storeData, offer)

        rec("unica", "desabilitada", sub.disabled == true, "disabled=" .. tostring(sub.disabled))
        rec("unica", "motivo", reason ~= nil and tostring(reason):lower():find("already have") ~= nil,
            "reason=" .. tostring(reason))
        shoot("store_offer_disabled")
        flush()

        -- 2a compra: o store tem cooldown de 5s por compra, entao espera antes
        scheduleEvent(function()
            OFFER = offer
            buyOffer("2a")

            scheduleEvent(function()
                queryState("dup", function(state)
                    local pouches = countInList(state.inbox, GOLD_POUCH)
                    rec("unica", "sem_2a_pouch", pouches == 1,
                        string.format("pouches na store inbox=%d -- parseBuyStoreOffer nao recheca OFFER_TYPE_ITEM_UNIQUE, so a UI desabilita", pouches))
                    rec("unica", "cobranca_2a", true,
                        string.format("total de coins %s -> %s (informativo)", tostring(TOTAL_AFTER_BUY), tostring(state.total)))
                    flush()
                    phaseOpen()
                end)
            end, 4000)
        end, 6000)
    end)
end

-- ===== fase 5: abrir a store inbox e a pouch =====

phaseOpen = function()
    -- a janela "Purchase completed successfully" fica por cima com input lock
    pcall(function()
        if modules.game_store and modules.game_store.SucessOfferWindow then
            modules.game_store.SucessOfferWindow:hide()
        end
        if g_client and g_client.setInputLockWidget then
            g_client.setInputLockWidget(nil)
        end
    end)

    pcall(function()
        local player = g_game.getLocalPlayer()
        local purse = player and player:getInventoryItem(InventorySlotPurse)
        if purse then
            g_game.use(purse)
        end
    end)

    waitFor("store_inbox_aberta", function()
        local _, item = findOpenContainerWithItem(GOLD_POUCH)
        return item
    end, function(item)
        rec("ui", "pouch_na_inbox", true, "item 23721 visivel na Store Inbox aberta")
        POUCH_ITEM = item
        shoot("store_inbox")

        -- maquina de estados: a Store Inbox as vezes FECHA no meio (a entrega da
        -- 2a compra reordena os slots e o open com stackpos velho volta "Sorry,
        -- not possible"). Cada tentativa reavalia: sem inbox aberta, reabre pela
        -- bolsa; com a inbox aberta, manda open no item recem-lido dela.
        waitFor("pouch_aberta", function()
            local opened = findOpenContainerById(GOLD_POUCH)
            if opened then
                return opened
            end

            local _, fresh = findOpenContainerWithItem(GOLD_POUCH)
            if fresh then
                POUCH_ITEM = fresh
                local ok, err = pcall(function() g_game.open(fresh) end)
                if not ok then
                    OPEN_ERROR = tostring(err)
                end
            else
                local player = g_game.getLocalPlayer()
                local purse = player and player:getInventoryItem(InventorySlotPurse)
                if purse then
                    pcall(function() g_game.use(purse) end)
                end
            end
            return nil
        end, function(container)
            POUCH_CONTAINER = container
            rec("ui", "pouch_abre", true, string.format("nome=%s capacidade=%s paginada=%s",
                tostring(container:getName()), tostring(container:getCapacity()), tostring(container:hasPages())))
            shoot("pouch_open")
            flush()
            phaseCoins()
        end, 15000)
    end, 12000)
end

-- ===== fase 6: moeda entra, tranqueira nao =====

local function moveIntoPouch(itemId, count, callback)
    local item = nil
    for _, openContainer in pairs(g_game.getContainers()) do
        if openContainer:getId() ~= POUCH_CONTAINER:getId() then
            for _, candidate in ipairs(openContainer:getItems() or {}) do
                if candidate:getId() == itemId then
                    item = candidate
                    break
                end
            end
        end
        if item then
            break
        end
    end

    if not item then
        return callback(false, "item " .. itemId .. " nao esta em nenhum container aberto")
    end

    MESSAGES = {}
    local slot = #(POUCH_CONTAINER:getItems() or {})
    pcall(function()
        g_game.move(item, POUCH_CONTAINER:getSlotPosition(slot), count or item:getCount())
    end)

    scheduleEvent(function() callback(true) end, 1500)
end

local function openBackpack(callback, tries)
    tries = tries or 0
    local player = g_game.getLocalPlayer()
    local backpack = player and player:getInventoryItem(InventorySlotBack)

    for _, container in pairs(g_game.getContainers()) do
        local containerItem = container:getContainerItem()
        if backpack and containerItem and containerItem:getId() == backpack:getId() then
            return callback(container)
        end
    end

    if tries == 0 and backpack then
        pcall(function() g_game.open(backpack) end)
    end
    if tries > 12 then
        return callback(nil)
    end
    scheduleEvent(function() openBackpack(callback, tries + 1) end, 700)
end

phaseCoins = function()
    say("seed")

    scheduleEvent(function()
        queryState("seed", function(state)
            rec("moedas", "seed", amountInList(state.bp, GOLD_COIN) >= 100, "bp=" .. tostring(state.bp))

            openBackpack(function(backpackContainer)
                if not backpackContainer then
                    rec("moedas", "mochila", false, "mochila do personagem nao abriu")
                    return phaseQuickLoot()
                end

                moveIntoPouch(GOLD_COIN, 100, function(sent, err)
                    if not sent then
                        rec("moedas", "mover_ouro", false, err)
                        return phaseQuickLoot()
                    end

                    queryState("gold", function(afterGold)
                        rec("moedas", "ouro_entra", amountInList(afterGold.pouchitems, GOLD_COIN) >= 100,
                            "pouchitems=" .. tostring(afterGold.pouchitems))
                        shoot("pouch_with_gold")
                        flush()

                        moveIntoPouch(ROPE, 1, function(sentRope, ropeErr)
                            if not sentRope then
                                rec("moedas", "mover_rope", false, ropeErr)
                                return phaseQuickLoot()
                            end

                            local refusal = messageMatching("only place gold")
                            queryState("rope", function(afterRope)
                                rec("moedas", "rope_recusada", amountInList(afterRope.pouchitems, ROPE) == 0,
                                    "pouchitems=" .. tostring(afterRope.pouchitems))
                                rec("moedas", "mensagem_recusa", refusal ~= nil,
                                    tostring(refusal or "nenhuma mensagem citando 'only place gold'"))
                                shoot("pouch_rope_refused")
                                flush()
                                phaseQuickLoot()
                            end)
                        end)
                    end)
                end)
            end)
        end)
    end, 1500)
end

-- ===== fase 7: pouch como container de loot da categoria Gold =====

phaseQuickLoot = function()
    -- "de fabrica": a pouch acabou de ser comprada e nao e container de nada.
    -- getManagedContainer(GOLD) cai no DEFAULT (mochila) -- o ouro NAO entra
    -- na pouch sozinho, e e' por isso que marcar o container importa.
    runQuickLoot("sem_configurar", false, function()
        phaseLootContainer()
    end)
end

phaseLootContainer = function()
    MESSAGES = {}

    local ok = pcall(function()
        g_game.openContainerQuickLoot(0, OBJECTCATEGORY_GOLD, POUCH_ITEM:getPosition(),
            GOLD_POUCH, POUCH_ITEM:getStackPos(), false)
    end)

    rec("lootcontainer", "envio", ok, "0x90 acao 0, categoria 30 (Gold), na posicao da pouch")

    scheduleEvent(function()
        local refusal = messageMatching("You must be holding") or messageMatching("only set the gold pouch")
        rec("lootcontainer", "sem_recusa", refusal == nil, tostring(refusal or "servidor nao reclamou"))
        flush()
        runQuickLoot("configurada", true, phaseUiGaps)
    end, 1500)
end

-- ===== fase 8: quick loot manda o ouro para a pouch =====
--
-- Roda DUAS vezes: antes de marcar a pouch como container da categoria Gold
-- (o esperado do Canary e o ouro cair na mochila comum -- getManagedContainer
-- cai no OBJECTCATEGORY_DEFAULT) e depois de marcar (ai sim vai para a pouch).

runQuickLoot = function(tag, expectInPouch, nextPhase)
    queryState("pre" .. tag, function(before)
        GOLD_BEFORE_LOOT = amountInList(before.pouchitems, GOLD_COIN)
        say("corpse")

        scheduleEvent(function()
            queryState("corpse" .. tag, function(state)
                rec("quickloot", "corpo_" .. tag, tostring(state.bag or "-") ~= "-", "bag no chao=" .. tostring(state.bag))

                local player = g_game.getLocalPlayer()
                local tile = player and g_map.getTile(player:getPosition())
                local corpse = nil
                for _, item in ipairs((tile and tile:getItems()) or {}) do
                    if item:isContainer() then
                        corpse = item
                    end
                end

                if not corpse then
                    rec("quickloot", "corpo_no_client_" .. tag, false, "nenhum container no tile do personagem")
                    return nextPhase()
                end

                MESSAGES = {}
                pcall(function() g_game.sendQuickLoot(0, corpse) end)

                scheduleEvent(function()
                    -- o say() do queryState zera MESSAGES: ler a mensagem ANTES
                    local lootMessage = messageMatching("looted")
                    queryState("loot" .. tag, function(after)
                        local gold = amountInList(after.pouchitems, GOLD_COIN)
                        local wentToPouch = gold >= GOLD_BEFORE_LOOT + CORPSE_GOLD
                        rec("quickloot", "ouro_na_pouch_" .. tag, wentToPouch == expectInPouch,
                            string.format("ouro na pouch %d -> %d (corpo tinha %d, esperado na pouch: %s) | pouchitems=%s bp=%s",
                                GOLD_BEFORE_LOOT, gold, CORPSE_GOLD, tostring(expectInPouch),
                                tostring(after.pouchitems), tostring(after.bp)))
                        rec("quickloot", "mensagem_" .. tag, lootMessage ~= nil,
                            tostring(lootMessage or "sem mensagem de loot"))
                        shoot("after_quickloot_" .. tag)
                        flush()
                        nextPhase()
                    end)
                end, 2500)
            end)
        end, 1500)
    end)
end

-- ===== fase 9: as rotas de UI do client =====

-- o auto-stub do rubinot_compat devolve uma CLOSURE NOVA a cada acesso; bind de
-- verdade devolve sempre o mesmo valor
local function isAutoStub(name)
    local a, b = g_game[name], g_game[name]
    return type(a) == "function" and a ~= b
end

phaseUiGaps = function()
    rec("ui-gap", "detector", isAutoStub("move") == false,
        "controle do detector: g_game.move e bind real (identidade estavel)")

    rec("ui-gap", "updateLootContainer", not isAutoStub("updateLootContainer"),
        "quickloot.lua:249 e gameinterface.lua:1334 chamam g_game.updateLootContainer -- caindo no auto-stub, marcar container de loot pela UI nao envia nada ao servidor")

    local pouchFlag = nil
    pcall(function()
        pouchFlag = POUCH_ITEM and POUCH_ITEM:isLootPouch()
    end)
    rec("ui-gap", "isLootPouch", pouchFlag == true,
        "Item:isLootPouch da pouch = " .. tostring(pouchFlag) .. " -- gate do 'Enable/Disable auto loot' no menu de contexto (gameinterface.lua:1328)")

    pcall(function()
        if modules.game_quickloot and modules.game_quickloot.showQuickLoot then
            modules.game_quickloot.showQuickLoot()
        end
    end)

    scheduleEvent(function()
        shoot("manage_loot_containers")
        flush()
        phaseCleanup()
    end, 1500)
end

-- ===== fase 10: limpeza =====

phaseCleanup = function()
    say("clean")

    scheduleEvent(function()
        queryState("clean", function(state)
            rec("limpeza", "estado_final", state.pouch == 0 and state.coins == 0,
                string.format("pouch=%s coins=%s tcoins=%s bp=%s", tostring(state.pouch),
                    tostring(state.coins), tostring(state.tcoins), tostring(state.bp)))
            rec("limpeza", "coins_devolvidos", tonumber(state.tcoins) == (TOTAL_BEFORE_BUY or 0) - START_COINS,
                string.format("transferable %s (no reset era %s)", tostring(state.tcoins),
                    tostring((TOTAL_BEFORE_BUY or 0) - START_COINS)))
            flush()
            finish()
        end)
    end, 1500)
end

-- ===== login =====

local function L()
    return modules.client_login
end

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        flush()
        scheduleEvent(phaseReset, 4000)
        return
    end
    if tries > 60 then
        return fail("online", "timeout esperando entrar em jogo")
    end
    scheduleEvent(function() waitOnline(tries + 1) end, 1000)
end

-- prefere um char fora de Rookgaard: vocacao 0 depende de `rookgaard = true`
-- na categoria da loja e nao e o caso normal do jogador
local function pickCharacter(chars)
    for _, c in ipairs(chars) do
        if not tostring(c.name):lower():find("rook") then
            return c
        end
    end
    return chars[1]
end

local function waitCharacters(tries)
    local chars = L().G.characters
    if chars and #chars > 0 then
        local names = {}
        for _, c in ipairs(chars) do
            names[#names + 1] = c.name
        end
        local c = pickCharacter(chars)
        rec("login", "characters", true, string.format("%s (de %s)", c.name, table.concat(names, ", ")))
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
    rec("boot", "init", true, "modulo carregado")
    flush()

    connect(g_game, {
        onTextMessage = onText,
        onParseStoreCreateProducts = function(storeData)
            STORE_DATA = storeData
        end
    })

    scheduleEvent(function()
        if not L() then
            return fail("client_login", "modulo ausente")
        end
        L().CharacterList.exitLagLoaded = true
        local ok, err = pcall(function()
            L().EnterGame.doLogin(ACCOUNT, PASSWORD)
        end)
        rec("login", "doLogin", ok, err)
        flush()
        if not ok then
            return fail("doLogin", err)
        end
        waitCharacters(0)
    end, 8000)
end
