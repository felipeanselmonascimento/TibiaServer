-- E2E probe da Exaltation Forge.
-- Valida a ponte do rubinot_compat (forgeData/onOpenForge/forgeResultData/
-- onBrowseForgeHistory -> onForgeInit/onForgeData/onForgeFusion/onForgeTransfer/
-- onForgeHistory) e o fluxo completo: conversoes, fusion ate' o tier maximo de
-- um sanguine blade (t9->t10, forgeBaseSuccessRate=100 no override) e transfer
-- do t10 para um sanguine cudgel.
--
-- Requer: server local com zz_forge_e2e.lua (talkaction !forgetest, conta
-- @test3) e forgeBaseSuccessRate = 100 no config-overrides.
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_forge_probe.ps1);
-- resultado em /probe_results.json no user-dir.

local RESULTS = {}

local RES_BANK, RES_INV, RES_DUST, RES_SLIVERS, RES_CORES = 0, 1, 70, 71, 72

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

local function F()
    return modules.game_forge
end

local function FS()
    return modules.game_forge.ForgeSystem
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

-- acha na lista de fusao o widget cujo itemPtr tem o tier pedido
local function findFusionWidget(tier)
    local panel = F().fusionMenu.itemFusionPanel.itemsPanel
    for _, child in ipairs(panel:getChildren()) do
        if child.itemPtr and child.itemPtr:getTier() == tier then
            return child
        end
    end
    return nil
end

local function fusionListSummary()
    local out = {}
    for _, entry in ipairs(FS().fusionData or {}) do
        out[#out + 1] = string.format("%d(t%d)x%d", entry[1], entry[2], entry[3])
    end
    return table.concat(out, " ")
end

local function transferListSummary()
    local out = {}
    for _, entry in ipairs(FS().transferData or {}) do
        local recv = {}
        for id, count in pairs(entry[4] or {}) do
            recv[#recv + 1] = string.format("%d x%d", id, count)
        end
        out[#out + 1] = string.format("%d(t%d)x%d -> [%s]", entry[1], entry[2], entry[3], table.concat(recv, ", "))
    end
    return table.concat(out, " | ")
end

-- ===== fase 8: history =====

local function checkHistory(tries)
    local list = F().historyMenu.historyList
    local rows = list and list:getChildren() or {}
    if #rows > 0 then
        local lines = {}
        for i, row in ipairs(rows) do
            if i <= 8 then
                local action = row:getChildById("action")
                local details = row:getChildById("details")
                lines[#lines + 1] = (action and action:getText() or "?") .. ": " .. (details and details:getText() or "?")
            end
        end
        rec("history", "linhas", true, string.format("%d registros | %s", #rows, table.concat(lines, " || ")))
        shoot("history")
        flush(true)
        scheduleEvent(function()
            g_game.safeLogout()
        end, 1000)
        return
    end
    if tries > 10 then
        return fail("history", "nenhuma linha de historia chegou")
    end
    scheduleEvent(function() checkHistory(tries + 1) end, 1000)
end

local function phaseHistory()
    local ok, err = pcall(function()
        F().loadMenu("historyMenu")
    end)
    if not ok then
        return fail("history-open", err)
    end
    scheduleEvent(function() checkHistory(0) end, 2000)
end

-- ===== fase 7: transfer t10 -> cudgel =====

local function checkTransferResult(tries)
    local rw = F().resultWindow
    if rw and rw:isVisible() then
        local label = rw.contentPanel.resultWindow.resultLabel
        local txt = label and label:getText() or ""
        if txt ~= "" then
            rec("transfer", "resultado", txt:find("successful") ~= nil, txt)
            shoot("transfer_result")
            pcall(function()
                FS().closeFinish()
            end)
            -- reabrir para conferir o estado final das listas
            say("!forgetest open")
            scheduleEvent(function()
                pcall(function()
                    F().loadMenu("transferMenu")
                end)
                scheduleEvent(function()
                    rec("transfer", "estado-final", true,
                        string.format("transferData: %s | fusionData: %s", transferListSummary(), fusionListSummary()))
                    shoot("after_transfer")
                    phaseHistory()
                end, 2000)
            end, 3000)
            return
        end
    end
    if tries > 15 then
        return fail("transfer-resultado", "janela de resultado nao apareceu/sem texto")
    end
    scheduleEvent(function() checkTransferResult(tries + 1) end, 1000)
end

local function phaseTransfer()
    say("!forgetest dust")
    scheduleEvent(function()
        say("!forgetest open")
    end, 800)
    scheduleEvent(function()
        local ok, err = pcall(function()
            F().loadMenu("transferMenu")
        end)
        if not ok then
            return fail("transfer-menu", err)
        end
        scheduleEvent(function()
            -- selecionar o doador t10 na lista
            local panel = F().transferMenu.itemTransferPanel.itemsPanel
            local donor = nil
            for _, child in ipairs(panel:getChildren()) do
                if child.itemPtr and child.itemPtr:getTier() == 10 then
                    donor = child
                end
            end
            if not donor then
                return fail("transfer-doador", "t10 nao apareceu na lista de transfer: " .. transferListSummary())
            end
            local ok2, err2 = pcall(function()
                modules.game_forge.selectedItemFusionRadio:selectWidget(donor)
            end)
            if not ok2 then
                return fail("transfer-selecao", err2)
            end
            scheduleEvent(function()
                -- selecionar o receptor (primeiro da lista de receptores)
                local recvPanel = F().transferMenu.itemTransferPanel.itemsTransferPanel
                local recv = recvPanel:getChildren()[1]
                if not recv then
                    return fail("transfer-receptor", "nenhum receptor na lista")
                end
                local ok3, err3 = pcall(function()
                    modules.game_forge.selectedItemFusionConvectionRadio:selectWidget(recv)
                end)
                if not ok3 then
                    return fail("transfer-selecao-receptor", err3)
                end
                scheduleEvent(function()
                    local btn = F().transferMenu.itemsFusion.transferButton
                    rec("transfer", "botao-habilitado", btn:isEnabled(),
                        string.format("dust=%d cores=%d money=%d cores_precisa=%s", res(RES_DUST), res(RES_CORES), money(), tostring(FS().exaltedCoreCount)))
                    shoot("transfer_ready")
                    if not btn:isEnabled() then
                        return fail("transfer-botao", "botao de transfer nao habilitou")
                    end
                    local ok4, err4 = pcall(function()
                        FS().sendForgeTransfer(false)
                    end)
                    if not ok4 then
                        return fail("transfer-send", err4)
                    end
                    checkTransferResult(0)
                end, 1500)
            end, 1500)
        end, 2000)
    end, 2500)
end

-- ===== fase 5: fusion t9 -> t10 (tier maximo, com improve + tierLoss) =====

local function checkMaxFusionResult(tries)
    local rw = F().resultWindow
    if rw and rw:isVisible() then
        local label = rw.contentPanel.resultWindow.resultLabel
        local txt = label and label:getText() or ""
        if txt ~= "" then
            rec("fusion-max", "resultado", txt:find("successful") ~= nil, txt)
            shoot("fusion_t10_result")
            pcall(function()
                FS().closeFinish()
            end)
            say("!forgetest open")
            scheduleEvent(function()
                pcall(function()
                    F().loadMenu("fusionMenu")
                end)
                scheduleEvent(function()
                    -- t10 e' o tier maximo: NAO pode mais aparecer para fusao
                    local w10 = findFusionWidget(10)
                    rec("fusion-max", "t10-fora-da-lista", w10 == nil,
                        string.format("fusionData: %s", fusionListSummary()))
                    phaseTransfer()
                end, 2000)
            end, 3000)
            return
        end
    end
    if tries > 15 then
        return fail("fusion-max-resultado", "janela de resultado nao apareceu/sem texto")
    end
    scheduleEvent(function() checkMaxFusionResult(tries + 1) end, 1000)
end

local function phaseFusionMax()
    say("!forgetest dust")
    scheduleEvent(function()
        say("!forgetest open")
    end, 800)
    scheduleEvent(function()
        pcall(function()
            F().loadMenu("fusionMenu")
        end)
        scheduleEvent(function()
            local w = findFusionWidget(9)
            if not w then
                return fail("fusion-max-item", "par t9 nao esta' na lista: " .. fusionListSummary())
            end
            local ok, err = pcall(function()
                modules.game_forge.selectedItemFusionRadio:selectWidget(w)
            end)
            if not ok then
                return fail("fusion-max-selecao", err)
            end
            scheduleEvent(function()
                -- ligar os dois melhoradores (consomem exalted core no server)
                pcall(function()
                    FS().rateSuccessActive = true
                    FS().tierLossActive = true
                    FS().checkFusionLabels()
                    FS().checkFusionButtons()
                end)
                local btn = F().fusionMenu.itemsFusion.fusionButton
                rec("fusion-max", "botao-habilitado", btn:isEnabled(),
                    string.format("dust=%d money=%d preco=%s cores=%d", res(RES_DUST), money(), tostring(FS().fusionPrice), res(RES_CORES)))
                shoot("fusion_t9_ready")
                if not btn:isEnabled() then
                    return fail("fusion-max-botao", "botao nao habilitou para o par t9")
                end
                local ok2, err2 = pcall(function()
                    FS().sendForgeFusion(false)
                end)
                if not ok2 then
                    return fail("fusion-max-send", err2)
                end
                checkMaxFusionResult(0)
            end, 1500)
        end, 2000)
    end, 2500)
end

-- ===== fase 4: conversoes =====

local function phaseConversions()
    pcall(function()
        F().loadMenu("conversionMenu")
    end)
    scheduleEvent(function()
        local dust0, slivers0, cores0 = res(RES_DUST), res(RES_SLIVERS), res(RES_CORES)
        local cm = F().conversionMenu

        shoot("conversion_before")

        -- 1) dust -> slivers (60 dust -> 3 slivers)
        local btn = cm.windowConvertDust.dustButton
        if not btn:isEnabled() then
            return fail("conv-dust-botao", string.format("dust=%d, botao desabilitado", dust0))
        end
        btn.onClick()

        scheduleEvent(function()
            local dust1, slivers1 = res(RES_DUST), res(RES_SLIVERS)
            rec("conversao", "dust->slivers", dust1 == dust0 - 60 and slivers1 == slivers0 + 3,
                string.format("dust %d->%d, slivers %d->%d", dust0, dust1, slivers0, slivers1))

            -- 2) slivers -> core (50 slivers -> 1 core)
            local btn2 = cm.windowConvertSlivers.sliverButton
            if not btn2:isEnabled() then
                return fail("conv-sliver-botao", string.format("slivers=%d, botao desabilitado", slivers1))
            end
            btn2.onClick()

            scheduleEvent(function()
                local slivers2, cores2 = res(RES_SLIVERS), res(RES_CORES)
                rec("conversao", "slivers->core", slivers2 == slivers1 - 50 and cores2 == cores0 + 1,
                    string.format("slivers %d->%d, cores %d->%d", slivers1, slivers2, cores0, cores2))

                -- 3) aumentar o limite de dust (custa maxPlayerDust-75, limite 100 -> 101)
                local limit0 = FS().maxPlayerDust
                local dust2 = res(RES_DUST)
                local btn3 = cm.windowIncreaseDustLimit.increaseButton
                if not btn3:isEnabled() then
                    return fail("conv-limite-botao", string.format("dust=%d limite=%d, botao desabilitado", dust2, limit0))
                end
                btn3.onClick()

                scheduleEvent(function()
                    local dust3, limit1 = res(RES_DUST), FS().maxPlayerDust
                    rec("conversao", "aumentar-limite", limit1 == limit0 + 1 and dust3 == dust2 - (limit0 - 75),
                        string.format("limite %d->%d, dust %d->%d", limit0, limit1, dust2, dust3))
                    shoot("conversion_after")
                    phaseFusionMax()
                end, 2500)
            end, 2500)
        end, 2500)
    end, 2000)
end

-- ===== fase 3: seed + abrir a forja =====

local function waitForgeData(tries)
    local visible = F().forgeWindow and F().forgeWindow:isVisible()
    local fusionCount = #(FS().fusionData or {})
    if visible and fusionCount > 0 then
        rec("forja", "abriu-com-dados", true,
            string.format("fusion: %s | transfer: %s | config: success=%d%% dustFusion=%d maxDust=%d sliver=%dx%d core=%d",
                fusionListSummary(), transferListSummary(), FS().success, FS().dustFusion,
                FS().maxDust, FS().slivers, FS().baseMultipier, FS().totalSlivers))
        shoot("forge_open")
        phaseConversions()
        return
    end
    if tries > 15 then
        return fail("forja-sem-dados",
            string.format("visivel=%s fusionData=%d (ponte quebrada?)", tostring(visible), fusionCount))
    end
    scheduleEvent(function() waitForgeData(tries + 1) end, 1000)
end

local function phaseSeed()
    if not F() then
        return fail("modulo", "game_forge nao carregado")
    end
    say("!forgetest seed")
    waitForgeData(0)
end

-- ===== fases 1-2: login @test3 / Knight 3 =====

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
            if entry.name == "Paladin 3" then
                c = entry
            end
        end
        if not c then
            return fail("characters", "Paladin 3 nao esta' na charlist")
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
