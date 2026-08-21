-- E2E da oferta "Exalted Dust" da Game Store.
--
-- Responde duas perguntas:
--   1) a compra credita o dust do forge? (resource 70, RESOURCE_FORGE_DUST)
--      -- o dust NAO e' item: nao vai para a purse/store inbox, vai para o
--      contador da forja
--   2) o preview da direita desenha o PNG no tamanho NATIVO (32x32 do Dust.png)
--      em vez de esticado em 126x126?
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_dust_probe.ps1).
-- Conta @test2 (Knight 2) para nao derrubar quem estiver na @test3. As duas
-- carteiras precisam de saldo NESTA proporcao, que e' o que da' liga aos
-- checks de carteira -- transferivel MENOR que o preco, total maior:
--
--   UPDATE accounts SET coins = 500, coins_transferable = 2 WHERE id = 102;
--
-- Com isso o probe cobre de uma vez: (a) o botao Buy nao pode sair cinza com
-- "You don't have money" (o servidor paga com as duas carteiras somadas,
-- canPayForOffer) e (b) o painel de saldo mostra o TOTAL e desconta exatamente
-- o preco -- o 1o campo do 0xDF ja' vem somado do servidor, entao somar de novo
-- com o transferivel descontava o dobro na tela.

local RESULTS = {}
local RES_DUST = 70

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

local dustBefore = -1
local coresBefore = -1
local saldoBefore = -1
local precoPago = 0

-- saldo que o painel da loja mostra (formatMoney poe virgula de milhar)
local function saldoPainel()
    local text = S().StoreWindow.coinsPanel.coinPanel.tibiacointransferable:getText() or ""
    return tonumber((text:gsub(",", ""))) or -1
end

-- ===== fase 4: conferencias finais =====

local function phaseCheckDust(tries, offerName)
    local now = res(RES_DUST)

    if now > dustBefore then
        rec("dust", "credito", now == dustBefore + 1,
            string.format("%s: dust %d -> %d", offerName, dustBefore, now))

        -- comprar DUST nao pode zerar o contador de CORE: cada recurso e' um
        -- pacote proprio e o sender mandava os que o chamador nao informou como
        -- 0, apagando sliver/core na tela (hoje sao opcionais no C++)
        local coresNow = res(72)
        rec("carteira", "core_nao_zera", coresNow == coresBefore,
            string.format("cores %d -> %d apos comprar dust", coresBefore, coresNow))

        -- o painel tem que cair EXATAMENTE o preco (o 1o campo do 0xDF ja' e' o
        -- total; somar com o transferivel descontava o dobro)
        local saldoNow = saldoPainel()
        rec("carteira", "saldo_desconta_preco", saldoBefore - saldoNow == precoPago,
            string.format("painel %d -> %d (preco %d), store visivel=%s (tem que atualizar SEM reabrir)",
                saldoBefore, saldoNow, precoPago, tostring(S().StoreWindow:isVisible())))

        shoot("dust_creditado")
        flush(true)
        return
    end

    if tries > 12 then
        rec("dust", "credito", false,
            string.format("dust nao mudou em 12s (antes %d, agora %d)", dustBefore, now))
        shoot("dust_nao_creditou")
        flush(true)
        return
    end

    scheduleEvent(function() phaseCheckDust(tries + 1, offerName) end, 1000)
end

-- ===== fase 3: seleciona a oferta, mede o preview e compra =====

local function phaseSelectAndBuy(tries)
    local offersPanel = S().Offers.displayPanel
        and S().Offers.displayPanel:recursiveGetChildById("offers")

    local target
    if offersPanel then
        for _, child in ipairs(offersPanel:getChildren()) do
            if child.offer and child.offer.name == "Exalted Dust" then
                target = child
                break
            end
        end
    end

    if not target then
        if tries > 15 then
            return fail("busca", "oferta Exalted Dust nao apareceu na busca")
        end
        return scheduleEvent(function() phaseSelectAndBuy(tries + 1) end, 1000)
    end

    rec("busca", "oferta", true, "id " .. tostring(target.offer.id))

    S().offerCheckBox:selectWidget(target)

    scheduleEvent(function()
        local image = S().Offers.displayPanel.infopanel.image
        local rect = image:getImageRect()
        local texW, texH = image:getImageTextureWidth(), image:getImageTextureHeight()

        shoot("preview_dust")

        if texW <= 0 then
            rec("escala", "preview", false, "preview sem textura (download falhou?)")
        else
            local nativo = rect.width == texW and rect.height == texH
            rec("escala", "preview", nativo,
                string.format("textura %dx%d desenhada em %dx%d (moldura %dx%d, offset %d,%d)",
                    texW, texH, rect.width, rect.height,
                    image:getWidth(), image:getHeight(), rect.x, rect.y))
        end

        flush()

        local sub = target.offer.offers and target.offer.offers[1]
        if not sub then
            return fail("compra", "oferta sem subOffer")
        end

        -- Regressao do banner vermelho "not available for this character":
        -- a @test2 tem coin SO' na carteira normal (transferable = 0) e a oferta
        -- e' coinType=1; o servidor soma as duas carteiras, entao o botao tem
        -- que ficar ATIVO e a oferta sem disabledReason.
        local saldoLabel = S().StoreWindow.coinsPanel.coinPanel.tibiacointransferable:getText()

        rec("carteira", "sem_disable", (sub.disabledReason or "") == "", string.format(
            "coins=%s transf=%s coinType=%s disabledReason=%q",
            tostring(S().Store.coins), tostring(S().Store.transferableCoins),
            tostring(sub.coinType), tostring(sub.disabledReason)))

        -- o painel tem que mostrar o TOTAL gastavel (1o campo do 0xDF), nao o
        -- subconjunto transferivel
        rec("carteira", "saldo_no_painel", saldoPainel() == (S().Store.coins or -1),
            string.format("painel %s, Store.coins %s, transferable %s",
                tostring(saldoLabel), tostring(S().Store.coins),
                tostring(S().Store.transferableCoins)))

        dustBefore = res(RES_DUST)
        coresBefore = res(72) -- RESOURCE_FORGE_CORES
        saldoBefore = saldoPainel()
        precoPago = sub.price or 0
        rec("compra", "dust_antes", true, string.format(
            "dust %d, painel %d, Store.coins %s, transferable %s, preco %d",
            dustBefore, saldoBefore, tostring(S().Store.coins),
            tostring(S().Store.transferableCoins), precoPago))

        -- Compra pelo BOTAO, com o dialogo de confirmacao -- e' o caminho que
        -- esconde o StoreWindow (buyStoreOffer -> StoreWindow:hide()) e deixa a
        -- tela sem nenhuma das duas janelas no instante em que o saldo novo
        -- chega. Comprar direto pelo g_game escondia esse bug.
        local ok, err = pcall(function()
            S().Offers.displayPanel.buy1.onClick()
        end)
        rec("compra", "clique_buy", ok, err or ("count " .. tostring(sub.count)))

        if not ok then
            return fail("compra", err)
        end

        scheduleEvent(function()
            local dialogo = S().buyOfferWindow:isVisible()
            rec("compra", "dialogo_confirmacao", true, tostring(dialogo))

            if dialogo then
                local ok2, err2 = pcall(function()
                    S().buyOfferWindow.okBuyButton.onClick()
                end)
                if not ok2 then
                    return fail("compra", err2)
                end
            end

            flush()
            phaseCheckDust(0, target.offer.name .. " x" .. tostring(sub.count))
        end, 800)
    end, 2500)
end

-- ===== fase 2: abre a loja e busca a oferta =====

local function phaseStore()
    if not S() then
        return fail("modulo", "game_store nao carregado")
    end

    local ok, err = pcall(function() g_game.openStore(0, "") end)
    if not ok then
        return fail("openStore", err)
    end

    scheduleEvent(function()
        shoot("loja_aberta")
        local ok2, err2 = pcall(function()
            g_game.requestStoreOffers(5, "Exalted Dust", 0) -- OPEN_SEARCH
        end)
        if not ok2 then
            return fail("busca", err2)
        end
        scheduleEvent(function() phaseSelectAndBuy(0) end, 2000)
    end, 3000)
end

-- ===== fase 1: login @test2 / Knight 2 =====

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(phaseStore, 4000)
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
        for _, entry in ipairs(chars) do
            if entry.name == "Knight 2" then
                c = entry
            end
        end
        if not c then
            return fail("characters", "Knight 2 nao esta' na charlist")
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

function terminate()
end
