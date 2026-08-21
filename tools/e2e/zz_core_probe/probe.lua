-- E2E da oferta "Exalted Core" da Game Store.
--
-- Pergunta que ele responde: o core da loja e' ITEM (vai para a purse / store
-- inbox, slot 11) e nao recurso como o dust -- ele conta na forja mesmo parado
-- la' dentro? O contador de cores da forja e' DERIVADO dos itens
-- (Player::getForgeSliversAndCores varre CONST_SLOT_FIRST..CONST_SLOT_LAST, e
-- CONST_SLOT_LAST E' o CONST_SLOT_STORE_INBOX), entao a resposta esperada e'
-- sim, sem precisar arrastar nada para a mochila.
--
-- Duas conferencias, nesta ordem:
--   1) o contador sobe NA HORA da compra. O servidor so' recalculava sliver/core
--      em dois pacotes (abrir a forja e o do bosstiary) e o client nunca pede
--      esse saldo sozinho, entao a entrega do item nao mexia em nada -- o
--      numero so' aparecia reabrindo a forja ou relogando. A loja agora chama
--      player:updateForgeResources() (bind novo; EXIGE imagem de servidor
--      recompilada -- com a antiga o passo 1 falha e o 2 passa).
--   2) depois de RELOGAR o numero continua de pe' -- o core esta' parado na
--      purse e mesmo assim conta.
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_core_probe.ps1).
-- Conta @test2 (Knight 2), precisa de 100+ coins.

local RESULTS = {}
local RES_CORES = 72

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

local function res(t)
    local p = g_game.getLocalPlayer()
    return p and p:getResourceValue(t) or -1
end

local coresAntes = -1

-- ===== login (usado duas vezes: antes da compra e depois do relog) =====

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
            return fail("characters", "Knight 2 nao esta' na charlist")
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

-- ===== fase 3: relogar e conferir o contador =====

local function phaseRelog()
    rec("relog", "safeLogout", true)
    pcall(function() g_game.safeLogout() end)

    local function esperarOffline(tries)
        if not g_game.isOnline() then
            return entrar(function()
                local coresDepois = res(RES_CORES)
                rec("core", "conta_na_purse", coresDepois == coresAntes + 1,
                    string.format("cores na forja %d -> %d (o core comprado ficou parado na purse)",
                        coresAntes, coresDepois))
                shoot("cores_apos_relog")
                flush(true)
            end)
        end
        if tries > 30 then
            return fail("relog", "timeout esperando o logout")
        end
        scheduleEvent(function() esperarOffline(tries + 1) end, 1000)
    end

    esperarOffline(0)
end

-- ===== fase 2: comprar o core pelo botao =====

local function phaseSelectAndBuy(tries)
    local offersPanel = S().Offers.displayPanel
        and S().Offers.displayPanel:recursiveGetChildById("offers")

    local target
    if offersPanel then
        for _, child in ipairs(offersPanel:getChildren()) do
            if child.offer and child.offer.name == "Exalted Core" then
                target = child
                break
            end
        end
    end

    if not target then
        if tries > 15 then
            return fail("busca", "oferta Exalted Core nao apareceu na busca")
        end
        return scheduleEvent(function() phaseSelectAndBuy(tries + 1) end, 1000)
    end

    rec("busca", "oferta", true, "id " .. tostring(target.offer.id))
    S().offerCheckBox:selectWidget(target)

    scheduleEvent(function()
        -- oferta de ITEM: o preview e' UIItem em escala nativa (fitItemNative),
        -- nao um PNG como o do dust
        local item = S().Offers.displayPanel.infopanel.item
        rec("escala", "preview_item", item:getItemId() > 0, string.format(
            "UIItem id=%d, padding %d (nativo = (128-32)/2 = 48)",
            item:getItemId(), item:getPaddingTop()))
        shoot("preview_core")

        coresAntes = res(RES_CORES)
        rec("compra", "cores_antes", true, tostring(coresAntes))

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
            rec("compra", "comprado", true, "Exalted Core x1")

            -- o contador tem que subir NA HORA: a compra chama
            -- player:updateForgeResources() (bind novo) e o servidor reconta
            -- sliver/core. Antes disso nada recalculava na entrega do item e o
            -- numero so' aparecia reabrindo a forja ou relogando.
            scheduleEvent(function()
                local agora = res(RES_CORES)
                rec("core", "refresh_na_hora", agora == coresAntes + 1,
                    string.format("cores %d -> %d sem reabrir nada", coresAntes, agora))
                flush()
                phaseRelog()
            end, 4000)
        end, 800)
    end, 2500)
end

-- ===== fase 1: abrir a loja e buscar =====

local function phaseStore()
    if not S() then
        return fail("modulo", "game_store nao carregado")
    end

    local ok, err = pcall(function() g_game.openStore(0, "") end)
    if not ok then
        return fail("openStore", err)
    end

    scheduleEvent(function()
        local ok2, err2 = pcall(function()
            g_game.requestStoreOffers(5, "Exalted Core", 0) -- OPEN_SEARCH
        end)
        if not ok2 then
            return fail("busca", err2)
        end
        scheduleEvent(function() phaseSelectAndBuy(0) end, 2000)
    end, 3000)
end

function init()
    scheduleEvent(function()
        if not L() then
            return fail("client_login", "modulo ausente")
        end
        entrar(function()
            rec("login", "online", true, "cores no login = " .. tostring(res(RES_CORES)))
            flush()
            phaseStore()
        end)
    end, 8000)
end

function terminate()
end
