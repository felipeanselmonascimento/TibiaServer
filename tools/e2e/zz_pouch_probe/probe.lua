-- E2E da Loot Pouch (gold pouch 23721) da Game Store.
--
-- Prova que a mochila da loja funciona de ponta a ponta:
--   1. a oferta chega na categoria "Items" (Elysera Special) com preco 390
--   2. a compra debita 390 coins e entrega o item na Store Inbox
--   3. a oferta vira "ja tem" (OFFER_TYPE_ITEM_UNIQUE) e a 2a compra nao passa
--   4. a pouch abre como container (paginada)
--   5. a pouch guarda LOOT, nao so moeda (toggleGoldPouchAllowAnything)
--   6. da para marcar a pouch como container de loot da categoria Gold (30)
--   7. quick loot de um corpo manda o ouro para dentro dela
--   8. as rotas de UI do client (Item:isLootPouch, g_game.updateLootContainer)
--   9. o interruptor da auto loot: estado do servidor, o toggle do menu de
--      contexto e o !autoloot sendo o MESMO interruptor
--  10. auto loot de verdade: com ela ligada o loot do que voce mata vai para
--      dentro da pouch; desligada, fica no corpo
--
-- A Loot Pouch do RubinOT NAO e a "gold pouch" oficial. La ela e o interruptor
-- da auto loot (menu de contexto -> "Enable/Disable auto loot") e a bolsa onde
-- o loot cai, nao uma bolsa exclusiva de moedas -- por isso a fase 5 espera que
-- a rope ENTRE. Ver server/data/scripts/creaturescripts/others/loot_pouch.lua.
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
local STATES = {}          -- state por tag (ver onText)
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
        -- POR TAG: o `!pouchtest kill` manda um state proprio 700ms depois, e ele
        -- sobrescrevia o state que o queryState estava esperando -- a resposta
        -- chegava e o teste falhava por "servidor nao respondeu".
        if STATE.tag then
            STATES[STATE.tag] = STATE
        end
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
        STATES[tag] = nil
        say("state " .. tag)
    end

    if STATES[tag] then
        return callback(STATES[tag])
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
local phaseBotoesQuickLoot
local phaseAutoLoot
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

-- Fecha a caixa "Purchase Error" da loja. Depois que o servidor passou a RECUSAR
-- a 2a compra de oferta unica, o onStoreError esconde a StoreWindow e abre um
-- displayGeneralBox modal (game_store/store.lua:352) -- sem clicar no Ok dele o
-- input fica travado e a fase seguinte nao consegue abrir a pouch.
local function dismissStoreError(callback)
    local store = modules.game_store

    -- NAO clicar no "Ok": o callback dele (store.lua:357) chama showStoreWindow()
    -- e setInputLockWidget(StoreWindow) -- ou seja, fecha o alerta e reabre a
    -- LOJA travando o input, e a fase seguinte nunca conseguia clicar na inbox.
    -- Destruir a caixa e soltar o lock e o que o teste precisa.
    pcall(function()
        if store and store.transferError then
            store.transferError:destroy()
            store.transferError = nil
        end
    end)

    pcall(function()
        if store and store.StoreWindow then
            store.StoreWindow:hide()
        end
        if g_client and g_client.setInputLockWidget then
            g_client.setInputLockWidget(nil)
        end
    end)

    scheduleEvent(callback, 800)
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
                    rec("unica", "cobranca_2a", tonumber(state.total) == tonumber(TOTAL_AFTER_BUY),
                        string.format("total de coins %s -> %s (a recusa nao pode cobrar)", tostring(TOTAL_AFTER_BUY), tostring(state.total)))
                    flush()
                    dismissStoreError(phaseOpen)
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

    -- FECHAR TUDO ANTES DE REABRIR.
    --
    -- Os ids de container do client e do servidor desencontram depois do vaivem
    -- da loja, e ai o `open` chega com pos=65535,0x40|id,slot apontando para o
    -- container errado -- o servidor nao acha nada e responde "Sorry, not
    -- possible." para sempre. Antes isso ficava MASCARADO: a 2a compra entregava
    -- um item e o refresh da Store Inbox realinhava os dois lados. Com a compra
    -- unica sendo recusada de verdade (o fix do parseBuyStoreOffer), o mascaramento
    -- sumiu e o desencontro apareceu. Fechar todos e reabrir zera a numeracao.
    pcall(function()
        for _, container in pairs(g_game.getContainers()) do
            g_game.close(container)
        end
    end)

    scheduleEvent(function()
        pcall(function()
            local player = g_game.getLocalPlayer()
            local purse = player and player:getInventoryItem(InventorySlotPurse)
            if purse then
                g_game.use(purse)
            end
        end)
    end, 1200)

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
        local openTries = 0

        waitFor("pouch_aberta", function()
            local opened = findOpenContainerById(GOLD_POUCH)
            if opened then
                return opened
            end

            openTries = openTries + 1

            -- RESSINCRONIZAR: "Sorry, not possible." aqui e' slot velho -- o
            -- indice que o client acha que a pouch ocupa na Store Inbox nao e' o
            -- que o servidor tem, e reenviar o mesmo open repete o erro para
            -- sempre. Fechar a inbox e reabrir pela bolsa refaz os indices.
            -- (Aparece quando a 2a compra e' RECUSADA: sem a entrega extra, a
            -- inbox nao recebe o refresh que mascarava a diferenca.)
            if openTries % 4 == 0 then
                pcall(function()
                    for _, container in pairs(g_game.getContainers()) do
                        g_game.close(container)
                    end
                end)
                return nil
            end

            local containerId, fresh = findOpenContainerWithItem(GOLD_POUCH)
            if fresh then
                POUCH_ITEM = fresh
                if openTries <= 2 then
                    pcall(function()
                        local pos = fresh:getPosition()
                        rec("diag", "open_pos_" .. openTries,
                            true, string.format("containerId=%s pos=%d,%d,%d id=%s count=%s",
                                tostring(containerId), pos.x, pos.y, pos.z,
                                tostring(fresh:getId()), tostring(fresh:getCount())))
                    end)
                end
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

-- ===== fase 6: a pouch guarda loot, nao so moeda =====
--
-- A pouch do Canary so aceita gold/platinum/crystal; a do RubinOT e o destino da
-- auto loot e precisa aceitar QUALQUER coisa, senao a auto loot nao teria onde
-- por o resto. Quem libera e `toggleGoldPouchAllowAnything` (config-overrides).
-- Este teste virou de sinal de proposito: antes provava a RECUSA.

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
                                rec("moedas", "loot_entra", amountInList(afterRope.pouchitems, ROPE) >= 1,
                                    "pouchitems=" .. tostring(afterRope.pouchitems))
                                rec("moedas", "sem_recusa", refusal == nil,
                                    tostring(refusal or "nenhuma recusa, como esperado"))
                                shoot("pouch_with_loot")
                                flush()

                                -- A pouch NAO e uma bag de 32. A janela mostra 32
                                -- por PAGINA ("Page 1 of 1" com pouca coisa
                                -- dentro), mas o container.cpp pula o teste de
                                -- lotado quando ha paginacao -- o teto real e o
                                -- lootPouchMaxLimit (2000 itens). Aqui isso e'
                                -- provado enchendo alem de 32.
                                say("fill 40")

                                scheduleEvent(function()
                                    -- o pico e' lido da RESPOSTA do comando: ele
                                    -- desfaz o enchimento em seguida (as ropes
                                    -- pesariam na cap e travariam o quick loot)
                                    local reply = messageMatching("fill added=")
                                    local peak = tonumber((reply or ""):match("size=(%d+)")) or 0
                                    local container = findOpenContainerById(GOLD_POUCH)

                                    rec("capacidade", "passa_de_32", peak > 32,
                                        string.format("%s -- capacity() e' slots por PAGINA, nao o teto",
                                            tostring(reply)))
                                    rec("capacidade", "pagina", container ~= nil and container:hasPages(),
                                        "a janela pagina em vez de recusar")
                                    shoot("pouch_paginada")
                                    flush()
                                    phaseQuickLoot()
                                end, 2500)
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

-- Manda o 0x90 acao 0 marcando a pouch como container da categoria Gold.
--
-- ARMADILHA: o servidor le o container do pacote como `pos.y & 0x0F` e resolve
-- contra a SUA tabela de containers abertos. Se o client numerou a Store Inbox
-- de um jeito e o servidor de outro (acontece depois de fechar tudo e reabrir --
-- o backpack e a inbox correm pelo id 0), o 0x90 marca o container errado e o
-- servidor NAO reclama: o unico sintoma e o ouro seguir caindo na mochila.
-- Por isso a fase reabre a inbox do zero a cada tentativa e o teste re-tenta.
local function reopenInbox(callback)
    pcall(function()
        for _, container in pairs(g_game.getContainers()) do
            g_game.close(container)
        end
    end)

    scheduleEvent(function()
        pcall(function()
            local player = g_game.getLocalPlayer()
            local purse = player and player:getInventoryItem(InventorySlotPurse)
            if purse then
                g_game.use(purse)
            end
        end)
        scheduleEvent(callback, 2000)
    end, 1500)
end

phaseLootContainer = function(retry)
    MESSAGES = {}
    LOOTCONTAINER_TRIES = (LOOTCONTAINER_TRIES or 0) + 1

    if retry then
        return reopenInbox(function()
            phaseLootContainer(false)
        end)
    end

    -- REACHAR a pouch: `POUCH_ITEM` foi lido antes do fecha-tudo/reabre da fase 5
    -- e aponta para um container que nao existe mais. Mandar o 0x90 com essa
    -- posicao velha nao da erro nenhum -- o servidor simplesmente nao acha o
    -- container e o quick loot segue caindo na mochila (falha silenciosa).
    local _, fresh = findOpenContainerWithItem(GOLD_POUCH)

    if fresh then
        POUCH_ITEM = fresh
    end

    local ok = pcall(function()
        g_game.openContainerQuickLoot(0, OBJECTCATEGORY_GOLD, POUCH_ITEM:getPosition(),
            GOLD_POUCH, POUCH_ITEM:getStackPos(), false)
    end)

    rec("lootcontainer", "envio", ok, string.format(
        "0x90 acao 0, categoria 30 (Gold), pos=%d,%d,%d",
        POUCH_ITEM:getPosition().x, POUCH_ITEM:getPosition().y, POUCH_ITEM:getPosition().z))

    scheduleEvent(function()
        local refusal = messageMatching("You must be holding") or messageMatching("only set the gold pouch")
        rec("lootcontainer", "sem_recusa", refusal == nil, tostring(refusal or "servidor nao reclamou"))
        flush()
        runQuickLoot("configurada", true, phaseUiGaps, LOOTCONTAINER_TRIES >= 2)
    end, 1500)
end

-- ===== fase 8: quick loot manda o ouro para a pouch =====
--
-- Roda DUAS vezes: antes de marcar a pouch como container da categoria Gold
-- (o esperado do Canary e o ouro cair na mochila comum -- getManagedContainer
-- cai no OBJECTCATEGORY_DEFAULT) e depois de marcar (ai sim vai para a pouch).

runQuickLoot = function(tag, expectInPouch, nextPhase, retry)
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

                        -- UMA re-tentativa quando esperavamos a pouch e o ouro
                        -- caiu na mochila. Nao e' mascarar bug do produto: o 0x90
                        -- viaja com o ID DE CONTAINER do client, e depois do
                        -- fecha-tudo/reabre a Store Inbox ora e 0 ora e 1 -- se o
                        -- servidor mapear diferente, a marcacao vai para o
                        -- container errado sem reclamar. Um humano so clicaria de
                        -- novo. Sem isto o teste ficava intermitente.
                        if expectInPouch and not wentToPouch and not retry and (LOOTCONTAINER_TRIES or 0) < 3 then
                            rec("quickloot", "remarcando_" .. tag, true,
                                "ouro caiu na mochila; refazendo a marcacao do container e tentando 1x")
                            flush()
                            return phaseLootContainer(true)
                        end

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
    rec("ui", "detector", isAutoStub("move") == false,
        "controle do detector: g_game.move e bind real (identidade estavel)")

    rec("ui", "updateLootContainer", not isAutoStub("updateLootContainer"),
        "quickloot.lua:249 e gameinterface.lua:1334 chamam g_game.updateLootContainer; shim no rubinot_compat roteia 0-5 para openContainerQuickLoot e a 6 para o extended opcode 116")

    local pouchFlag = nil
    pcall(function()
        pouchFlag = POUCH_ITEM and POUCH_ITEM:isLootPouch()
    end)
    -- O menu de contexto da pouch usa markup inline deles:
    --   [img src='/images/store/icon-yes.png' ...] Enable auto loot
    -- Sem tratar o [img], a marcacao aparecia CRUA na opcao (o Felipe mandou
    -- print). O shim do rubinot_compat tira a tag e vira icone do widget.
    local menuText, menuOffset = nil, nil
    pcall(function()
        local probeWidget = g_ui.createWidget("PopupMenuButton", rootWidget)
        probeWidget:setRichText("[img src='/images/store/icon-yes.png' offset='0 4' width='12' height='9'] Enable auto loot")
        menuText = probeWidget:getText()
        -- largura do icone: par coerente (setIconWidth/getIconWidth vivem os dois
        -- em m_iconRect). O offset tinha getter lendo o membro errado no engine,
        -- corrigido junto -- mas medir pela largura nao depende dessa correcao.
        menuOffset = probeWidget:getIconWidth()
        probeWidget:destroy()
    end)
    rec("ui", "menu_img_markup", menuText == "Enable auto loot" and menuOffset == 12,
        string.format("texto=%s iconWidth=%s (a tag [img] tem que virar icone, nao texto)",
            tostring(menuText), tostring(menuOffset)))

    rec("ui", "isLootPouch", pouchFlag == true,
        "Item:isLootPouch da pouch = " .. tostring(pouchFlag) .. " -- gate do 'Enable/Disable auto loot' no menu de contexto (gameinterface.lua:1328)")

    pcall(function()
        if modules.game_quickloot and modules.game_quickloot.showQuickLoot then
            modules.game_quickloot.showQuickLoot()
        end
    end)

    scheduleEvent(function()
        shoot("manage_loot_containers")
        flush()
        phaseBotoesQuickLoot()
    end, 1500)
end

-- ===== fase 9c: os 4 botoes da janela Manage Loot Containers =====
--
-- Sao dois pares (coluna Loot e coluna Obtain), cada um com "selecionar" e
-- "limpar". Dirigidos aqui de verdade: clica no botao e depois entrega ao
-- handler a posicao do widget da pouch, que e o que o mouse faria.

local function acharWidgetDaPouch()
    local achado = nil

    local function varrer(widget)
        if achado or not widget then
            return
        end

        pcall(function()
            if widget:getClassName() == "UIItem" and not widget:isVirtual()
                and widget:getItemId() == GOLD_POUCH then
                achado = widget
            end
        end)

        for _, filho in ipairs(widget:getChildren() or {}) do
            varrer(filho)
        end
    end

    pcall(function() varrer(modules.game_interface.getRootPanel()) end)

    return achado
end

local function linhaDaCategoria(categoria)
    local painel = nil
    pcall(function()
        painel = modules.game_quickloot.quickLootContainersPanel
    end)

    return painel and painel:getChildById(tostring(categoria)) or nil
end

local function containerDaCategoria(categoria)
    local lista = nil
    pcall(function() lista = modules.game_quickloot.allContainers end)

    return lista and lista[categoria] or 0
end

phaseBotoesQuickLoot = function()
    pcall(function() modules.game_quickloot.showQuickLoot() end)

    scheduleEvent(function()
        local linha = linhaDaCategoria(OBJECTCATEGORY_GOLD)

        if not linha then
            rec("botoes", "linha_gold", false, "nao achei a linha da categoria Gold na janela")
            return phaseAutoLoot()
        end

        -- 1) LIMPAR (coluna Loot): a pouch ja esta marcada nesta categoria pela
        --    fase 7, entao o botao tem trabalho de verdade a fazer
        pcall(function() linha:getChildById("buttonClear"):onClick() end)

        scheduleEvent(function()
            rec("botoes", "limpar_loot", containerDaCategoria(OBJECTCATEGORY_GOLD) == 0,
                "container da categoria Gold depois do X: " .. tostring(containerDaCategoria(OBJECTCATEGORY_GOLD)))
            flush()

            -- 2) SELECIONAR (coluna Loot): clica no botao e entrega a posicao do
            --    widget da pouch ao handler, que e' o que o mouse faria
            -- clica no BOTAO de verdade (nao no startChooseItem direto)
            pcall(function() linha:getChildById("buttonSelect"):onClick() end)

            -- o `startChooseItem` pega o mouse; se o grab nao pegou, o clique
            -- seguinte nunca chega ao modulo (foi o bug do setInputLockWidget)
            rec("botoes", "selecionar_arma_o_grab", g_ui.isMouseGrabbed(),
                "isMouseGrabbed depois de clicar em selecionar")

            scheduleEvent(function()
                local alvo = acharWidgetDaPouch()

                if not alvo then
                    rec("botoes", "selecionar_loot", false, "nao achei o widget da pouch na tela")
                    return phaseAutoLoot()
                end

                local centro = alvo:getRect()
                local pos = { x = centro.x + math.floor(centro.width / 2),
                              y = centro.y + math.floor(centro.height / 2) }
                -- entrega ao handler a posicao do widget da pouch, que e' o
                -- que o mouse faria ao soltar o botao em cima dela
                pcall(function()
                    modules.game_quickloot.onChooseItemMouseRelease(nil, pos, MouseLeftButton)
                end)

                -- o que o handler enxergou na posicao entregue: se nao for o
                -- UIItem da pouch, a falha e do teste, nao do botao
                local viu = nil
                pcall(function()
                    local w = modules.game_interface.getRootPanel():recursiveGetChildByPos(pos, false)
                    viu = w and (tostring(w:getClassName()) .. "/" .. tostring(w:getId())) or "nada"
                end)

                rec("diag", "simulacao_release", true, string.format(
                    "handler=%s ok=%s err=%s | pos=%d,%d | recursiveGetChildByPos viu: %s",
                    tostring(handler ~= nil), tostring(okSim), tostring(errSim),
                    pos.x, pos.y, tostring(viu)))

                scheduleEvent(function()
                    rec("botoes", "selecionar_loot", containerDaCategoria(OBJECTCATEGORY_GOLD) ~= 0,
                        "container da categoria Gold depois de selecionar: "
                            .. tostring(containerDaCategoria(OBJECTCATEGORY_GOLD)))

                    -- 3) o par da coluna Obtain
                    rec("botoes", "limpar_obtain", not isAutoStub("removeObtainContainer"),
                        "g_game.removeObtainContainer -- o X da coluna Obtain (quickloot.lua:140)")
                    shoot("botoes_quickloot")
                    flush()
                    phaseAutoLoot()
                end, 1500)
            end, 800)
        end, 1500)
    end, 1200)
end

-- ===== fase 9b: o interruptor da auto loot (o que a Loot Pouch E' no RubinOT) =====
--
-- La a pouch nao e uma bolsa de moedas: e o interruptor. Clique direito nela e o
-- menu oferece "Enable/Disable auto loot" (gameinterface.lua ~1328), que manda
-- `updateLootContainer(6, 0|1, pos)`. O gate do menu e
-- `isLootPouch() and getLootPouchState() ~= 255`.
--
-- Aqui se prova o circuito inteiro: estado chega do servidor -> o toggle da UI
-- muda o KV -> o !autoloot mexe no MESMO KV -> sem pouch o estado vira 255 (e a
-- opcao some do menu) -> e, no fim, matar um bicho com ela ligada poe o loot
-- dentro da pouch em vez de deixar no corpo.

-- Abre o menu de contexto DA POUCH, le a opcao e fotografa. A checagem de markup
-- (ui/menu_img_markup) prova o parse; esta aqui prova a TELA.
-- ASSINATURA (conferida no fonte, nao chutada):
--   createThingMenu(tile, posicaoDoMenu, lookThing, useThing, localPlayer)
-- O 1o e' um TILE (gameinterface.lua:1215 chama tile:getTopWrapableThing()) e
-- aceita nil; o 2o vai para o :display() (linha 1436); o 5o e' o jogador
-- (linha 1221 usa :getPosition() dele). Passar widget no lugar do tile estourava
-- a funcao inteira e o menu nunca nascia.
local function abrirMenuDaPouch(callback)
    -- O `UIPopupMenu:display` DESISTE em silencio (destroi o menu) quando o mouse
    -- esta grabbed ou o menu ficou sem opcao -- e a fase anterior deixa a janela
    -- de Quick Loot aberta, que segura o mouse. Sem fechar antes, o teste via
    -- opcao=nil e parecia que a opcao nao existia.
    pcall(function()
        if modules.game_quickloot and modules.game_quickloot.hideQuickLoot then
            modules.game_quickloot.hideQuickLoot()
        end
        -- quem solta o mouse e o WIDGET que o pegou (g_mouse nao tem ungrab)
        local grabber = g_ui.getMouseGrabberWidget and g_ui.getMouseGrabberWidget()
        if grabber then
            grabber:ungrabMouse()
        end
    end)

    local okMenu, errMenu = pcall(function()
        modules.game_interface.createThingMenu(nil,
            topoint("500 300"), POUCH_ITEM, POUCH_ITEM, g_game.getLocalPlayer())
    end)

    if not okMenu then
        rec("diag", "menu_erro", false, tostring(errMenu))
    end

    scheduleEvent(function()
        local opcao = nil
        pcall(function()
            for _, filho in ipairs(rootWidget:getChildren()) do
                if filho:getClassName() == "UIPopupMenu" then
                    for _, botao in ipairs(filho:getChildren()) do
                        if (botao:getText() or ""):find("auto loot") then
                            opcao = botao:getText()
                        end
                    end
                end
            end
        end)

        shoot("menu_contexto")

        pcall(function()
            for _, filho in ipairs(rootWidget:getChildren()) do
                if filho:getClassName() == "UIPopupMenu" then
                    filho:destroy()
                end
            end
        end)

        callback(opcao)
    end, 1200)
end

local function pouchState()
    local state = nil
    pcall(function()
        state = POUCH_ITEM and POUCH_ITEM:getLootPouchState()
    end)
    return state
end

-- o estado vem por extended opcode 116 (assincrono): esperar em vez de ler seco
local function waitState(wanted, callback, tries)
    tries = tries or 0

    if pouchState() == wanted or tries > 16 then -- 8s
        return callback(pouchState())
    end

    scheduleEvent(function() waitState(wanted, callback, tries + 1) end, 500)
end

local function toggleFromMenu(on)
    pcall(function()
        g_game.updateLootContainer(6, on and 1 or 0, POUCH_ITEM:getPosition())
    end)
end

phaseAutoLoot = function()
    -- 1) com a pouch na mao o servidor manda 0 ou 1, nunca 255
    waitState(0, function(initial)
        rec("autoloot", "estado_chega", initial == 0 or initial == 1,
            "getLootPouchState()=" .. tostring(initial) .. " (255 = servidor nao respondeu o opcode 116)")

        -- 2) ligar pelo menu de contexto
        toggleFromMenu(true)
        waitState(1, function(afterOn)
            rec("autoloot", "menu_liga", afterOn == 1,
                "estado depois do toggle=" .. tostring(afterOn))

            queryState("ligada", function(server)
                rec("autoloot", "kv_gravado", tonumber(server.autoloot) == 1,
                    "features/autoloot no servidor=" .. tostring(server.autoloot))

                -- a moldura verde/vermelha e' desenhada pelo C++ (uiitem.cpp), que
                -- le o estado do g_game -- se o mod parar de alimentar, o desenho
                -- congela no valor velho sem erro nenhum
                local frameId, frameState = 0, 255
                pcall(function()
                    frameId = g_game.getLootPouchId()
                    frameState = g_game.getLootPouchState()
                end)
                rec("autoloot", "moldura", frameId == GOLD_POUCH and frameState == 1,
                    string.format("g_game: pouchId=%s state=%s (verde quando 1, vermelha quando 0)",
                        tostring(frameId), tostring(frameState)))
                flush()

                abrirMenuDaPouch(function(opcao)
                    rec("autoloot", "opcao_no_menu",
                        opcao ~= nil and not opcao:find("[img", 1, true),
                        "opcao do menu de contexto: " .. tostring(opcao))
                    flush()

                -- 3) o !autoloot e o MESMO interruptor: desligar por ele tem que
                --    voltar no estado que a UI enxerga
                say("autoloot 0")
                waitState(0, function(afterCommand)
                    rec("autoloot", "mesmo_interruptor", afterCommand == 0,
                        "estado depois de !pouchtest autoloot 0 = " .. tostring(afterCommand))
                    flush()

                    -- 4) auto loot DESLIGADA: o loot fica no corpo
                    --
                    -- O sinal e o OURO DENTRO DA POUCH antes vs depois. Conferir
                    -- "tem uma rope" nao serve: a fase 6 ja pos uma la dentro, e o
                    -- teste passava sozinho (falso positivo que esta versao corrige).
                    queryState("antes_off", function(before)
                        local goldBefore = amountInList(before.pouchitems, GOLD_COIN)

                        say("kill")
                        queryState("desligada", function(off)
                            local goldAfter = amountInList(off.pouchitems, GOLD_COIN)
                            rec("autoloot", "desligada_nao_recolhe",
                                goldAfter == goldBefore and tonumber(off.corpses) >= 1,
                                string.format("ouro na pouch %d -> %d (nao pode mudar), corpos=%s",
                                    goldBefore, goldAfter, tostring(off.corpses)))
                            shoot("autoloot_off")
                            flush()

                        -- 5) LIGADA: o loot vai para dentro da pouch
                        toggleFromMenu(true)
                        waitState(1, function()
                            local goldBase = goldAfter
                            say("kill")
                            queryState("ligada2", function(on)
                                local goldNow = amountInList(on.pouchitems, GOLD_COIN)
                                rec("autoloot", "ligada_recolhe", goldNow > goldBase,
                                    string.format("ouro na pouch %d -> %d (tem que subir: o rat solta gold), corpos=%s",
                                        goldBase, goldNow, tostring(on.corpses)))

                                -- FLAGS DE CORPO, num corpo DE VERDADE (o rat que
                                -- acabou de morrer). Enquanto `isCorpse` era stub
                                -- false, a logica de "clicar no corpo faz quick loot
                                -- em vez de abrir" (game_interface ~1446, opcao
                                -- lootControl) ficava morta. Agora sao bind, das
                                -- flags corpse/player_corpse do appearances.
                                local corpoOk, corpoDetalhe = false, "nenhum corpo no tile"
                                pcall(function()
                                    local jogador = g_game.getLocalPlayer()
                                    local tile = jogador and g_map.getTile(jogador:getPosition())

                                    for _, item in ipairs((tile and tile:getItems()) or {}) do
                                        if item:isContainer() and item:isCorpse() then
                                            corpoOk = not item:isPlayerCorpse()
                                            corpoDetalhe = string.format("id=%s isCorpse=%s isPlayerCorpse=%s",
                                                tostring(item:getId()), tostring(item:isCorpse()),
                                                tostring(item:isPlayerCorpse()))
                                        end
                                    end
                                end)
                                rec("ui", "flag_corpse", corpoOk, corpoDetalhe)

                                -- o gatilho do clique depende da opcao lootControl
                                -- (1 = direito, 2 = shift+direito, 3 = esquerdo).
                                -- Se ela vier nil, nenhum dos tres handlers de
                                -- clique entra no ramo de corpo e o clique nao faz
                                -- nada -- sem erro nenhum.
                                local opcao, viaSettings = nil, nil
                                pcall(function()
                                    opcao = m_settings.getOption("lootControl")
                                    viaSettings = modules.client_settings
                                        and modules.client_settings.getOption
                                        and modules.client_settings.getOption("lootControl")
                                end)
                                rec("ui", "opcao_lootControl", tonumber(opcao) ~= nil,
                                    string.format("m_settings.getOption('lootControl')=%s | modules.client_settings=%s",
                                        tostring(opcao), tostring(viaSettings)))

                                -- CLIQUE DIREITO NO CORPO, pelo caminho real:
                                -- processClassicControl(_, pos, botao, _, look,
                                -- use, creature, ...) -- a mesma chamada que o
                                -- uigamemap faz (uigamemap.lua:316).
                                local corpo = nil
                                pcall(function()
                                    local jogador = g_game.getLocalPlayer()
                                    local tile = jogador and g_map.getTile(jogador:getPosition())
                                    for _, item in ipairs((tile and tile:getItems()) or {}) do
                                        if item:isContainer() and item:isCorpse() then
                                            corpo = item
                                        end
                                    end
                                end)

                                -- CAMINHO REAL: o widget do mapa. Chamar o
                                -- processClassicControl na mao pula o
                                -- `getTopUseThing()` e tudo que o UIGameMap faz
                                -- antes -- e era ali que podia estar a diferenca
                                -- entre "passa no teste" e "nao funciona em jogo".
                                MESSAGES = {}
                                local viaMapa, okClique, errClique = false, nil, nil

                                pcall(function()
                                    local mapa = modules.game_interface.getMapPanel()
                                    local r = mapa:getRect()
                                    local centro = topoint(string.format("%d %d",
                                        r.x + math.floor(r.width / 2),
                                        r.y + math.floor(r.height / 2)))

                                    -- o que o mapa enxerga nessa posicao
                                    local tile = mapa:getTile(centro)
                                    local topUse = tile and tile:getTopUseThing()
                                    rec("diag", "clique_alvo", true, string.format(
                                        "tile=%s topUseThing=%s isCorpse=%s",
                                        tostring(tile ~= nil),
                                        tostring(topUse and topUse:getId()),
                                        tostring(topUse and topUse.isCorpse and topUse:isCorpse())))

                                    okClique, errClique = pcall(function()
                                        mapa:onMouseRelease(centro, MouseRightButton)
                                    end)
                                    viaMapa = true
                                end)

                                if not viaMapa then
                                    okClique, errClique = pcall(function()
                                        modules.game_interface.processClassicControl(nil,
                                            topoint("400 300"), MouseRightButton, nil,
                                            corpo, corpo, nil, nil, nil)
                                    end)
                                end

                                scheduleEvent(function()
                                    local msgLoot = messageMatching("looted") or messageMatching("No loot")
                                    rec("ui", "clique_direito_loota", msgLoot ~= nil,
                                        string.format("mensagem apos o clique: %s | ok=%s err=%s",
                                            tostring(msgLoot), tostring(okClique), tostring(errClique)))
                                    flush()
                                end, 1200)
                                shoot("autoloot_on")
                                flush()

                                -- 5b) SO A LOOT POUCH COLHE DE LONGE.
                                --
                                -- Longe do corpo entra so o que e roteado para a
                                -- pouch; bag comum exige estar do lado, a mesma
                                -- regra do quick loot manual (areInRange<1,1,0>).
                                --
                                -- O `!pouchtest killfar` encena isso: mata o rat,
                                -- leva o corpo para 5 SQMs, MURA os 8 vizinhos com
                                -- item bloqueante e zera as ropes do jogador antes
                                -- de medir (o loot do kill anterior chega por
                                -- addEvent e pousava no meio da janela).
                                queryState("antes_longe", function(antesLonge)
                                    local ouroAntes = amountInList(antesLonge.pouchitems, GOLD_COIN)

                                    say("killfar")
                                    scheduleEvent(function()
                                    queryState("longe", function(longe)
                                        rec("autoloot", "pouch_colhe_longe",
                                            amountInList(longe.pouchitems, GOLD_COIN) > ouroAntes,
                                            string.format("corpo MURADO a 5 SQMs: ouro na pouch %d -> %d (%s)",
                                                ouroAntes, amountInList(longe.pouchitems, GOLD_COIN),
                                                tostring(longe.killfar)))

                                        -- a rope do rat vai para container comum:
                                        -- de longe NAO pode entrar (o killfar zerou
                                        -- as ropes, entao qualquer uma e do corpo)
                                        rec("autoloot", "bag_comum_exige_perto",
                                            tonumber(longe.ropes) == 0,
                                            string.format("ropes com o jogador depois do kill murado: %s (tem que ser 0)",
                                                tostring(longe.ropes)))
                                        shoot("autoloot_longe")
                                        flush()

                                -- 6) sem pouch, o estado vira 255 e a opcao some.
                                -- DENTRO do callback: o `reset 0` tira a pouch, e
                                -- solto aqui fora ele disparava ANTES da leitura do
                                -- passo 5b -- o estado chegava com pouch=0 e o ouro
                                -- lido dava 0 sem a pouch ter feito nada de errado.
                                -- Repede como um relog faria: perder a bolsa nao
                                -- gera push (ver o comentario no loot_pouch.lua).
                                say("reset 0")
                                scheduleEvent(function()
                                    pcall(function()
                                        -- LootPouch e a TABELA dentro do env do
                                        -- modulo sandboxed; modules.game_lootpouch
                                        -- .request seria nil e o pcall engoliria
                                        modules.game_lootpouch.LootPouch.request()
                                    end)
                                end, 1200)
                                waitState(255, function(gone)
                                    rec("autoloot", "sem_pouch_255", gone == 255,
                                        "sem a pouch getLootPouchState()=" .. tostring(gone)
                                        .. " (o menu de contexto so mostra a opcao quando ~= 255)")
                                    flush()
                                    phaseCleanup()
                                end)
                                    end)
                                    end, 2500)
                                end)
                            end)
                        end)
                        end)
                    end)
                end)
                end)
            end)
        end)
    end)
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
