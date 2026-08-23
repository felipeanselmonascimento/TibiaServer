-- E2E do Quick Sell ("Sell All") do game_npctrade.
--
-- Prova o ciclo inteiro da janela nova (doOpenSellAll em Lua, ex-bind C++ do
-- RubinOT):
--   1. o !qstest setup semeia 5 axe + 2 brass shield + 1 club + 1 plate armor
--      e spawna o NPC "E2E Trader" colado no jogador
--   2. hi/trade abre a loja e o SELL list chega com os 4 itens
--   3. blacklist: club entra via g_game.addToBlacklist e SOME da lista
--   4. a janela Quick Sell Items List abre com 3 linhas e Total correto
--   5. excluir uma linha (toggleSellAllItem, overlay cinza) atualiza o valor
--   6. a janela da Black List mostra o club e persiste em
--      /characterdata/<id>/quickSellBlacklist.json
--   7. Sell dispara o AVISO de "abaixo da media" por causa do plate armor
--      (o Trader paga 10; o npcData do appearances da bem mais)
--   8. o Ok do aviso vende TUDO em lotes de 400 ms (exhaust de UI do servidor
--      e 250 ms) -- o servidor confirma: itens zerados, dinheiro certo
--   9. tirar o club da blacklist poe ele de volta; a 2a venda nao tem aviso
--      (club paga 1 = media 1) e fecha o saldo
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (ver run_quicksell_probe.ps1);
-- depende do !qstest (zz_quicksell_e2e.lua) e do NPC zz_e2e_trader.lua no
-- datapack. Resultado em /probe_results.json no user-dir.

local ACCOUNT = "@test4"
local PASSWORD = "test"

local AXE = 3274
local BRASS_SHIELD = 3411
local CLUB = 3270
local PLATE_ARMOR = 3357

local TRADER_PAYS = { [AXE] = 7, [BRASS_SHIELD] = 25, [CLUB] = 1, [PLATE_ARMOR] = 10 }
local EXPECTED_TOTAL = 5 * 7 + 2 * 25 + 1 * 10 -- 95 (sem o club, blacklistado)

local RESULTS = {}
local STATES = {}
local MESSAGES = {}
local NPC_SAYS = {}
TRADE_OPENED = false
GOODS_SEEN = false

-- ===== resultado =====

local function rec(kind, name, ok, detail)
    RESULTS[#RESULTS + 1] = {
        kind = kind,
        name = name,
        ok = ok and true or false,
        detail = detail and tostring(detail) or nil
    }
    print(string.format("[quicksell-probe] %s/%s ok=%s %s", kind, name,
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

-- ===== canal com o !qstest =====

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

    local payload = text:match("^E2EQS%s+(.*)$")
    if payload and payload:match("^state ") then
        local state = parseState(payload)
        if state.tag then
            STATES[state.tag] = state
        end
    end
end

local function say(command)
    local ok, err = pcall(function() g_game.talk("!qstest " .. command) end)
    if not ok then
        rec("talk", command, false, err)
    end
end

local function queryState(tag, callback, tries)
    tries = tries or 0
    if tries == 0 then
        STATES[tag] = nil
        say("state " .. tag)
    end

    if STATES[tag] then
        return callback(STATES[tag])
    end

    if tries > 24 then -- 12s
        return fail("state_" .. tag, "servidor nao respondeu !qstest state | msgs: "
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

local function waitFor(name, condition, onOk, timeoutMs, tries)
    tries = tries or 0
    local value = condition()
    if value then
        return onOk(value)
    end
    if tries * 500 > (timeoutMs or 10000) then
        return fail(name, "timeout esperando " .. name)
    end
    scheduleEvent(function() waitFor(name, condition, onOk, timeoutMs, tries + 1) end, 500)
end

-- ===== acesso a janela =====

local function NT()
    return modules.game_npctrade
end

-- a janela da UI nova tem id sellAllWindow; o sellAllMenu (tab) so existe nela
local function findQuickSellWindow()
    for _, child in ipairs(g_ui.getRootWidget():getChildren()) do
        local probe = nil
        pcall(function() probe = child:recursiveGetChildById("sellAllMenu") end)
        if probe then
            return child
        end
    end
    return nil
end

local function findWarningWindow()
    for _, child in ipairs(g_ui.getRootWidget():getChildren()) do
        local probe = nil
        pcall(function() probe = child:recursiveGetChildById("itemTextWarning") end)
        if probe then
            return child
        end
    end
    return nil
end

local function quickSellRows(window)
    local rows = {}
    for _, row in ipairs(window:recursiveGetChildById("itensList"):getChildren()) do
        if row.entry then
            rows[#rows + 1] = row
        end
    end
    return rows
end

local function rowById(window, itemId)
    for _, row in ipairs(quickSellRows(window)) do
        if row.entry.data.ptr:getId() == itemId then
            return row
        end
    end
    return nil
end

local function totalText(window)
    return window:recursiveGetChildById("saleValue"):getText()
end

-- a mesma regra do modulo: media do buyPrice > 0 do npcData do appearances
local function meanNpcBuyPrice(ptr)
    local total, count = 0, 0
    for _, npc in ipairs(ptr:getNpcSaleData() or {}) do
        if (npc.buyPrice or 0) > 0 then
            total = total + npc.buyPrice
            count = count + 1
        end
    end
    if count > 0 then
        return math.floor(total / count)
    end
    return ptr:getMeanPrice()
end

-- ===== fases =====

local phaseSetup, phaseOpenTrade, phaseBlacklist, phaseWindow, phaseToggle
local phaseBlacklistWindow, phaseSell, phaseAfterSell, phaseSecondRound, phaseCleanup

phaseSetup = function()
    say("setup")

    scheduleEvent(function()
        queryState("setup", function(state)
            rec("setup", "seed",
                state.axes == 5 and state.shields == 2 and state.clubs == 1 and state.plates == 1,
                state.raw)
            rec("setup", "npc", state.npc == 1, "npc=" .. tostring(state.npc))
            rec("setup", "dinheiro_zerado", state.money == 0 and state.bank == 0,
                string.format("money=%s bank=%s", tostring(state.money), tostring(state.bank)))
            flush()

            if state.npc ~= 1 then
                return fail("npc", "E2E Trader nao spawnou (zz_e2e_trader.lua carregou?)")
            end

            phaseOpenTrade()
        end)
    end, 1500)
end

phaseOpenTrade = function()
    pcall(function() g_game.talk("hi") end)

    scheduleEvent(function()
        pcall(function() g_game.talk("trade") end)

        -- re-tenta o "trade" e, na ultima cartada, o fallback !qstest trade
        -- (npc:openShopWindow direto no servidor) -- os registros dizem qual
        -- rota abriu
        local attempts = 0
        scheduleEvent(function()
            local function retry()
                if TRADE_OPENED then
                    return
                end
                attempts = attempts + 1
                if attempts <= 2 then
                    pcall(function() g_game.talk("trade") end)
                    scheduleEvent(retry, 3000)
                elseif attempts == 3 then
                    say("trade")
                    rec("trade", "fallback", true,
                        "hi/trade nao abriu em 9s; usando npc:openShopWindow via !qstest | npc disse: "
                        .. (#NPC_SAYS > 0 and table.concat(NPC_SAYS, " // ") or "NADA"))
                    flush()
                end
            end
            retry()
        end, 3000)

        waitFor("sell_list", function()
            local items = NT() and NT().tradeItems and NT().tradeItems[2] -- SELL = 2
            if items and #items >= 4 and not table.empty(NT().playerItems or {}) then
                return items
            end
            return nil
        end, function(items)
            rec("trade", "abriu", true, "onOpenNpcTrade=" .. tostring(TRADE_OPENED)
                .. " goods=" .. tostring(GOODS_SEEN))
            local names = {}
            for _, entry in ipairs(items) do
                names[#names + 1] = string.format("%s(%d por %d)", entry.name, entry.ptr:getId(), entry.price)
            end
            rec("trade", "sell_list", true, table.concat(names, ", "))

            local prices = true
            for _, entry in ipairs(items) do
                if TRADER_PAYS[entry.ptr:getId()] and entry.price ~= TRADER_PAYS[entry.ptr:getId()] then
                    prices = false
                end
            end
            rec("trade", "precos", prices, "precos do shop batem com o zz_e2e_trader")
            flush()
            phaseBlacklist()
        end, 25000)
    end, 1500)
end

phaseBlacklist = function()
    pcall(function() g_game.addToBlacklist(CLUB) end)

    rec("blacklist", "add", g_game.isInBlacklist(CLUB) == true,
        "isInBlacklist(club)=" .. tostring(g_game.isInBlacklist(CLUB)))

    local player = g_game.getLocalPlayer()
    local path = "/characterdata/" .. (LoadedPlayer and LoadedPlayer:getId() or "?") .. "/quickSellBlacklist.json"
    local persisted = false
    pcall(function() persisted = g_resources.fileExists(path) end)
    rec("blacklist", "persistida", persisted, path)
    flush()
    phaseWindow()
end

phaseWindow = function()
    rec("wiring", "onTradeAllClick", type(NT().onTradeAllClick) == "function",
        "handler do botao Sell All da lateral")
    rec("wiring", "quickSell_alias", type(NT().quickSell) == "function",
        "alias que o game_npcdialog procura (T.quickSell)")

    -- clamp do Amount na coluna de trade do npcdialog (o bug das "100 cordas
    -- tendo 2"): na aba Sell, selecionar o axe (temos 5) tem que por o scroll
    -- e o campo em 5, nao no 100 do estilo
    pcall(function()
        -- escopo pelo tradeHost: a lateral do npctrade tambem tem sellTab/
        -- quantityScroll/amountText e o recursiveGetChildById do root pegaria
        -- o primeiro que aparecesse
        local host = g_ui.getRootWidget():recursiveGetChildById("tradeHost")
        local clampOk, clampDetail = false, "tradeHost do npcdialog nao encontrado"

        if host then
            local sellTab = host:recursiveGetChildById("sellTab")
            if sellTab and sellTab.onClick then
                sellTab:onClick()
            end

            local list = host:recursiveGetChildById("tradeList")
            for _, row in ipairs(list:getChildren()) do
                if row.tradeEntry and row.tradeEntry.ptr:getId() == AXE and row.onClick then
                    row:onClick()
                end
            end

            local scroll = host:recursiveGetChildById("quantityScroll")
            local amountText = host:recursiveGetChildById("amountText")

            clampDetail = string.format("scroll max=%s value=%s amountText=%s",
                tostring(scroll:getMaximum()), tostring(scroll:getValue()),
                tostring(amountText:getText()))
            clampOk = scroll:getMaximum() == 5 and tonumber(amountText:getText()) == 5
        end

        rec("clamp", "amount_npcdialog", clampOk, clampDetail)
    end)
    flush()

    local ok, err = pcall(function() NT().doOpenSellAll() end)
    if not ok then
        return fail("doOpenSellAll", err)
    end

    scheduleEvent(function()
        local window = findQuickSellWindow()
        if not window or not window:isVisible() then
            return fail("janela", "Quick Sell Items List nao abriu")
        end

        local rows = quickSellRows(window)
        rec("janela", "abre", true, "visivel com " .. #rows .. " linhas")
        rec("janela", "linhas", #rows == 3,
            "3 esperadas (axe, brass shield, plate armor; club blacklistado), veio " .. #rows)
        rec("janela", "club_fora", rowById(window, CLUB) == nil, "club nao pode aparecer")
        rec("janela", "total", totalText(window):find(tostring(EXPECTED_TOTAL), 1, true) ~= nil,
            string.format("saleValue=%s (esperado %d)", totalText(window), EXPECTED_TOTAL))
        rec("janela", "sell_habilitado", window:recursiveGetChildById("sellAllButton"):isEnabled(),
            "sellAllButton enabled com itens marcados")
        shoot("quicksell_window")
        flush()
        phaseToggle(window)
    end, 1000)
end

phaseToggle = function(window)
    local row = rowById(window, BRASS_SHIELD)
    if not row then
        return fail("toggle", "linha do brass shield nao achada")
    end

    -- o mesmo caminho do clique: o @onClick da linha chama toggleSellAllItem(botao)
    pcall(function() NT().toggleSellAllItem(row:recursiveGetChildById("itemButton")) end)

    scheduleEvent(function()
        local semShield = EXPECTED_TOTAL - 2 * 25
        rec("toggle", "exclui", totalText(window):find(tostring(semShield), 1, true) ~= nil
            and row.excluded == true
            and row:recursiveGetChildById("grayOverlay"):isVisible(),
            string.format("saleValue=%s (esperado %d) overlay=%s", totalText(window), semShield,
                tostring(row:recursiveGetChildById("grayOverlay"):isVisible())))
        shoot("quicksell_excluded")

        pcall(function() NT().toggleSellAllItem(row:recursiveGetChildById("itemButton")) end)

        scheduleEvent(function()
            rec("toggle", "reinclui", totalText(window):find(tostring(EXPECTED_TOTAL), 1, true) ~= nil,
                "saleValue=" .. totalText(window))
            flush()
            phaseBlacklistWindow(window)
        end, 400)
    end, 400)
end

phaseBlacklistWindow = function(window)
    -- tab BlackList da propria janela (nao ha mais janela separada)
    pcall(function() window:recursiveGetChildById("blackListMenu"):onClick() end)

    scheduleEvent(function()
        local panel = window:recursiveGetChildById("blacklistPanel")
        if not panel or not panel:isVisible() then
            rec("blacklist", "tab", false, "painel da Black List nao apareceu")
            flush()
            return phaseSell(window)
        end

        local itensVisivel = window:recursiveGetChildById("itensList"):isVisible()
        local rows = panel:getChildren()
        rec("blacklist", "tab", #rows == 1 and not itensVisivel,
            #rows .. " linha(s), esperada 1 (club); itensList visivel=" .. tostring(itensVisivel))

        local nameLabel = #rows > 0 and rows[1]:recursiveGetChildById("nameLabel")
        rec("blacklist", "nome", nameLabel and tostring(nameLabel:getText()):lower():find("club") ~= nil,
            "nameLabel=" .. tostring(nameLabel and nameLabel:getText()))
        shoot("blacklist_tab")

        -- volta para a tab de venda
        pcall(function() window:recursiveGetChildById("sellAllMenu"):onClick() end)
        flush()
        phaseSell(window)
    end, 1000)
end

phaseSell = function(window)
    -- o aviso e deterministico: o Trader paga 10 no plate armor e o npcData
    -- oficial da mais -- confere aqui com a mesma regra do modulo
    local plateRow = rowById(window, PLATE_ARMOR)
    local mean = plateRow and meanNpcBuyPrice(plateRow.entry.data.ptr) or -1
    rec("aviso", "media_plate", mean > 10,
        string.format("media do npcData=%s (Trader paga 10; precisa ser maior para o aviso)", tostring(mean)))

    MESSAGES = {}
    pcall(function() window:recursiveGetChildById("sellAllButton"):onClick() end)

    scheduleEvent(function()
        local warning = findWarningWindow()

        if mean > 10 then
            if not warning or not warning:isVisible() then
                return fail("aviso", "janela de aviso nao abriu (esperada por causa do plate armor)")
            end

            local text = ""
            pcall(function() text = warning:recursiveGetChildById("itemTextWarning"):getText() end)
            rec("aviso", "abre", true, "visivel")
            rec("aviso", "cita_plate", tostring(text):lower():find("plate armor") ~= nil, "texto=" .. tostring(text))
            rec("aviso", "so_plate", tostring(text):lower():find("axe") == nil,
                "axe paga preco de tabela, nao entra no aviso")
            shoot("warning_window")
            flush()

            pcall(function() warning:recursiveGetChildById("okButton"):onClick() end)
        else
            rec("aviso", "abre", warning == nil or not warning:isVisible(),
                "sem media maior o aviso nao deve abrir -- venda direta")
            flush()
        end

        phaseAfterSell(window)
    end, 1200)
end

phaseAfterSell = function(window)
    -- a janela FICA aberta acompanhando a Sale Progress (comportamento deles);
    -- 3 lotes de 400 ms + folga para o servidor processar
    scheduleEvent(function()
        local bar = window:recursiveGetChildById("sellProgressBar")
        rec("venda", "janela_aberta", window:isVisible(),
            "a janela fica aberta mostrando o progresso")
        rec("venda", "progresso_cheio", bar and bar:getPercent() == 100,
            "sellProgressBar=" .. tostring(bar and bar:getPercent()))
        rec("venda", "lista_esvazia", #quickSellRows(window) == 0,
            #quickSellRows(window) .. " linha(s) depois da venda (playerGoods repopula)")
        shoot("sale_progress")

        local soldMsg = messageMatching("Sold ")
        rec("venda", "mensagens", soldMsg ~= nil, tostring(soldMsg or "nenhuma mensagem 'Sold ...'"))

        queryState("after", function(state)
            rec("venda", "itens_vendidos",
                state.axes == 0 and state.shields == 0 and state.plates == 0, state.raw)
            rec("venda", "club_ficou", state.clubs == 1, "clubs=" .. tostring(state.clubs))
            rec("venda", "dinheiro", (state.money + state.bank) == EXPECTED_TOTAL,
                string.format("money=%s bank=%s (esperado %d)", tostring(state.money),
                    tostring(state.bank), EXPECTED_TOTAL))
            shoot("after_sell")
            flush()
            phaseSecondRound()
        end)
    end, 4000)
end

phaseSecondRound = function()
    pcall(function() g_game.removeFromBlacklist(CLUB) end)
    rec("blacklist", "remove", g_game.isInBlacklist(CLUB) == false,
        "isInBlacklist(club)=" .. tostring(g_game.isInBlacklist(CLUB)))

    local ok, err = pcall(function() NT().doOpenSellAll() end)
    if not ok then
        return fail("reabrir", err)
    end

    scheduleEvent(function()
        local window = findQuickSellWindow()
        if not window or not window:isVisible() then
            return fail("reabrir", "janela nao reabriu para a 2a rodada")
        end

        local rows = quickSellRows(window)
        rec("rodada2", "so_club", #rows == 1 and rowById(window, CLUB) ~= nil,
            #rows .. " linha(s); o club voltou ao sair da blacklist")

        MESSAGES = {}
        pcall(function() window:recursiveGetChildById("sellAllButton"):onClick() end)

        scheduleEvent(function()
            local warning = findWarningWindow()
            rec("rodada2", "sem_aviso", warning == nil or not warning:isVisible(),
                "club paga 1 = media 1, nao e abaixo da media")

            queryState("final", function(state)
                rec("rodada2", "club_vendido", state.clubs == 0, "clubs=" .. tostring(state.clubs))
                rec("rodada2", "saldo_final", (state.money + state.bank) == EXPECTED_TOTAL + 1,
                    string.format("money=%s bank=%s (esperado %d)", tostring(state.money),
                        tostring(state.bank), EXPECTED_TOTAL + 1))
                shoot("final")
                flush()
                phaseCleanup()
            end)
        end, 2500)
    end, 1000)
end

phaseCleanup = function()
    -- devolve a blacklist ao estado de fabrica para a proxima rodada do probe
    pcall(function() g_game.removeFromBlacklist(CLUB) end)
    say("clean")

    scheduleEvent(function()
        queryState("clean", function(state)
            rec("limpeza", "estado_final",
                state.axes == 0 and state.shields == 0 and state.clubs == 0
                and state.plates == 0 and state.money == 0 and state.npc == 0, state.raw)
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
        scheduleEvent(phaseSetup, 4000)
        return
    end
    if tries > 60 then
        return fail("online", "timeout esperando entrar em jogo")
    end
    scheduleEvent(function() waitOnline(tries + 1) end, 1000)
end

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
        local c = pickCharacter(chars)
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
    rec("boot", "init", true, "modulo carregado")
    flush()

    connect(g_game, {
        onTextMessage = onText,
        onOpenNpcTrade = function()
            TRADE_OPENED = true
        end,
        onPlayerGoods = function()
            GOODS_SEEN = true
        end,
        onTalk = function(name, level, mode, text)
            if name == "E2E Trader" and text then
                NPC_SAYS[#NPC_SAYS + 1] = text
            end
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
