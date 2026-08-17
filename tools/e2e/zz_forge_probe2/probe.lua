-- E2E probe da Exaltation Forge — RODADA 2: caminho de FALHA da fusao
-- (forgeBaseSuccessRate = 0 no override), convergence fusion, convergence
-- transfer e screenshot do badge de tier no container.
--
-- Requer: server local com zz_forge_e2e.lua (!forgetest seed2, conta @test3)
-- e forgeBaseSuccessRate = 0 no config-overrides. Char: Druid 3 (backpack 20
-- slots limpa). Ver run_forge_probe2.ps1; resultado em /probe_results.json.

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

-- acha na lista principal de fusao o widget por (id, tier)
local function findMainWidget(id, tier)
    local panel = F().fusionMenu.itemFusionPanel.itemsPanel
    for _, child in ipairs(panel:getChildren()) do
        if child.itemPtr and child.itemPtr:getTier() == tier and child.itemPtr:getId() == id then
            return child
        end
    end
    return nil
end

local function convFusionSummary()
    local out = {}
    for _, entry in ipairs(FS().fusionConvergenceData or {}) do
        out[#out + 1] = string.format("%d(t%d)x%d", entry[1], entry[2], entry[3])
    end
    return table.concat(out, " ")
end

local function convTransferSummary()
    local out = {}
    for _, entry in ipairs(FS().transferConvergenceData or {}) do
        local recv = {}
        for id, count in pairs(entry[4] or {}) do
            recv[#recv + 1] = string.format("%d x%d", id, count)
        end
        out[#out + 1] = string.format("%d(t%d)x%d -> [%s]", entry[1], entry[2], entry[3], table.concat(recv, ", "))
    end
    return table.concat(out, " | ")
end

local function resultText()
    local rw = F().resultWindow
    if not (rw and rw:isVisible()) then
        return nil
    end
    local label = rw.contentPanel.resultWindow.resultLabel
    local txt = label and label:getText() or ""
    if txt == "" then
        return nil
    end
    return txt
end

-- ===== fase 7: badge de tier no container =====

local function phaseBadge()
    local lp = g_game.getLocalPlayer()
    local back = lp and lp:getInventoryItem(3) -- InventorySlotBack
    if back then
        pcall(function()
            g_game.open(back)
        end)
        scheduleEvent(function()
            shoot("container_tier_badges")
            rec("badge", "container-aberto", true, "screenshot container_tier_badges")
            flush(true)
            scheduleEvent(function()
                g_game.safeLogout()
            end, 1000)
        end, 2500)
    else
        rec("badge", "container-aberto", false, "sem backpack no slot")
        flush(true)
    end
end

-- ===== fase 6: history =====

local function checkHistory(tries)
    local list = F().historyMenu.historyList
    local rows = list and list:getChildren() or {}
    if #rows > 0 then
        local lines = {}
        for i, row in ipairs(rows) do
            if i <= 4 then
                local action = row:getChildById("action")
                local details = row:getChildById("details")
                lines[#lines + 1] = (action and action:getText() or "?") .. ": " .. (details and details:getText() or "?"):sub(1, 60)
            end
        end
        rec("history", "linhas", true, string.format("%d registros | %s", #rows, table.concat(lines, " || ")))
        shoot("history2")
        phaseBadge()
        return
    end
    if tries > 10 then
        return fail("history", "nenhuma linha de historia chegou")
    end
    scheduleEvent(function() checkHistory(tries + 1) end, 1000)
end

local function phaseHistory()
    pcall(function()
        F().loadMenu("historyMenu")
    end)
    scheduleEvent(function() checkHistory(0) end, 2000)
end

-- ===== fase 5: convergence transfer (blade t2 -> cudgel t0 vira t2) =====

local function checkConvTransferResult(tries)
    local txt = resultText()
    if txt then
        rec("conv-transfer", "resultado", txt:find("successful") ~= nil, txt)
        shoot("conv_transfer_result")
        pcall(function()
            FS().closeFinish()
        end)
        say("!forgetest open")
        scheduleEvent(function()
            pcall(function()
                F().loadMenu("transferMenu")
            end)
            scheduleEvent(function()
                rec("conv-transfer", "estado-final", true,
                    string.format("convTransfer: %s", convTransferSummary()))
                phaseHistory()
            end, 2000)
        end, 3000)
        return
    end
    if tries > 15 then
        return fail("conv-transfer-resultado", "janela de resultado nao apareceu")
    end
    scheduleEvent(function() checkConvTransferResult(tries + 1) end, 1000)
end

local function phaseConvTransfer()
    say("!forgetest dust")
    scheduleEvent(function()
        say("!forgetest open")
    end, 800)
    scheduleEvent(function()
        local ok, err = pcall(function()
            F().loadMenu("transferMenu")
            F().transferMenu.itemTransferPanel.mindPanel.convergenceCheckBox:setChecked(true)
        end)
        if not ok then
            return fail("conv-transfer-menu", err)
        end
        scheduleEvent(function()
            -- doador: o blade t2 que saiu da convergence fusion
            local panel = F().transferMenu.itemTransferPanel.itemsPanel
            local donor = nil
            for _, child in ipairs(panel:getChildren()) do
                if child.itemPtr and child.itemPtr:getTier() == 2 and child.itemPtr:getId() == 43864 then
                    donor = child
                end
            end
            if not donor then
                return fail("conv-transfer-doador", "blade t2 nao esta' na lista: " .. convTransferSummary())
            end
            local ok2, err2 = pcall(function()
                modules.game_forge.selectedItemFusionRadio:selectWidget(donor)
            end)
            if not ok2 then
                return fail("conv-transfer-selecao", err2)
            end
            scheduleEvent(function()
                local recvPanel = F().transferMenu.itemTransferPanel.itemsTransferPanel
                local recv = recvPanel:getChildren()[1]
                if not recv then
                    return fail("conv-transfer-receptor", "nenhum receptor na lista")
                end
                local ok3, err3 = pcall(function()
                    modules.game_forge.selectedItemFusionConvectionRadio:selectWidget(recv)
                end)
                if not ok3 then
                    return fail("conv-transfer-selecao-receptor", err3)
                end
                scheduleEvent(function()
                    local moneyBefore, dustBefore, coresBefore = money(), res(RES_DUST), res(RES_CORES)
                    local btn = F().transferMenu.converFusion.transferButton
                    rec("conv-transfer", "botao-habilitado", btn:isEnabled(),
                        string.format("dust=%d cores=%d money=%d preco=%s cores_precisa=%s",
                            dustBefore, coresBefore, moneyBefore, tostring(FS().fusionPrice), tostring(FS().exaltedCoreCount)))
                    shoot("conv_transfer_ready")
                    if not btn:isEnabled() then
                        return fail("conv-transfer-botao", "botao nao habilitou")
                    end
                    local ok4, err4 = pcall(function()
                        FS().sendForgeTransfer(true)
                    end)
                    if not ok4 then
                        return fail("conv-transfer-send", err4)
                    end
                    checkConvTransferResult(0)
                end, 1500)
            end, 1500)
        end, 2000)
    end, 2500)
end

-- ===== fase 4: convergence fusion (blade t1 + cudgel t1 -> blade t2) =====

local function checkConvFusionResult(tries)
    local txt = resultText()
    if txt then
        local moneyAfter, dustAfter = money(), res(RES_DUST)
        rec("conv-fusion", "resultado", txt:find("successful") ~= nil,
            string.format("%s | money=%d dust=%d", txt, moneyAfter, dustAfter))
        shoot("conv_fusion_result")
        pcall(function()
            FS().closeFinish()
        end)
        phaseConvTransfer()
        return
    end
    if tries > 15 then
        return fail("conv-fusion-resultado", "janela de resultado nao apareceu")
    end
    scheduleEvent(function() checkConvFusionResult(tries + 1) end, 1000)
end

local function phaseConvFusion()
    say("!forgetest dust")
    scheduleEvent(function()
        say("!forgetest open")
    end, 800)
    scheduleEvent(function()
        local ok, err = pcall(function()
            F().loadMenu("fusionMenu")
            F().fusionMenu.itemFusionPanel.mindPanel.convergenceCheckBox:setChecked(true)
        end)
        if not ok then
            return fail("conv-fusion-menu", err)
        end
        scheduleEvent(function()
            local w = findMainWidget(43864, 1)
            if not w then
                return fail("conv-fusion-item", "blade t1 nao esta' na lista: " .. convFusionSummary())
            end
            local ok2, err2 = pcall(function()
                modules.game_forge.selectedItemFusionRadio:selectWidget(w)
            end)
            if not ok2 then
                return fail("conv-fusion-selecao", err2)
            end
            scheduleEvent(function()
                -- parceiro: cudgel t1 (mesmo slot, mesmo tier)
                local partnerPanel = F().fusionMenu.converFusion.convergencePanel.itemsConvergencePanel
                local partner = partnerPanel:getChildren()[1]
                if not partner then
                    return fail("conv-fusion-parceiro", "nenhum parceiro de mesmo tier/slot na lista")
                end
                local ok3, err3 = pcall(function()
                    modules.game_forge.selectedItemFusionConvectionRadio:selectWidget(partner)
                end)
                if not ok3 then
                    return fail("conv-fusion-selecao-parceiro", err3)
                end
                scheduleEvent(function()
                    local btn = F().fusionMenu.converFusion.convergencePanel.fusionButton
                    rec("conv-fusion", "botao-habilitado", btn:isEnabled(),
                        string.format("dust=%d money=%d preco=%s parceiro=%d", res(RES_DUST), money(),
                            tostring(FS().fusionPrice), FS().fusionSelectedItem))
                    shoot("conv_fusion_ready")
                    if not btn:isEnabled() then
                        return fail("conv-fusion-botao", "botao nao habilitou")
                    end
                    local ok4, err4 = pcall(function()
                        FS().sendForgeFusion(true)
                    end)
                    if not ok4 then
                        return fail("conv-fusion-send", err4)
                    end
                    checkConvFusionResult(0)
                end, 1500)
            end, 1500)
        end, 2500)
    end, 2500)
end

-- ===== fase 3: fusao normal que FALHA (success rate 0) =====

local function checkFailResult(tries)
    local txt = resultText()
    if txt then
        local moneyAfter, dustAfter = money(), res(RES_DUST)
        -- na falha: primeiro item sobrevive, segundo consumido; dust e gold gastos
        rec("fusion-falha", "resultado", txt:find("failed") ~= nil,
            string.format("%s | money=%d dust=%d", txt, moneyAfter, dustAfter))
        shoot("fusion_fail_result")
        pcall(function()
            FS().closeFinish()
        end)
        phaseConvFusion()
        return
    end
    if tries > 15 then
        return fail("fusion-falha-resultado", "janela de resultado nao apareceu")
    end
    scheduleEvent(function() checkFailResult(tries + 1) end, 1000)
end

local function phaseFailFusion()
    pcall(function()
        F().loadMenu("fusionMenu")
    end)
    scheduleEvent(function()
        local w = findMainWidget(43864, 0)
        if not w then
            return fail("fusion-falha-item", "par t0 nao esta' na lista")
        end
        local ok, err = pcall(function()
            modules.game_forge.selectedItemFusionRadio:selectWidget(w)
        end)
        if not ok then
            return fail("fusion-falha-selecao", err)
        end
        scheduleEvent(function()
            local btn = F().fusionMenu.itemsFusion.fusionButton
            rec("fusion-falha", "botao-habilitado", btn:isEnabled(),
                string.format("dust=%d money=%d preco=%s", res(RES_DUST), money(), tostring(FS().fusionPrice)))
            if not btn:isEnabled() then
                return fail("fusion-falha-botao", "botao nao habilitou")
            end
            -- SEM improve/tierLoss: com success 0, o 2o item (t0) e' consumido
            local ok2, err2 = pcall(function()
                FS().sendForgeFusion(false)
            end)
            if not ok2 then
                return fail("fusion-falha-send", err2)
            end
            checkFailResult(0)
        end, 1500)
    end, 2000)
end

-- ===== fase 2: seed2 + abrir a forja =====

local function waitForgeData(tries)
    local visible = F().forgeWindow and F().forgeWindow:isVisible()
    local fusionCount = #(FS().fusionData or {})
    if visible and fusionCount > 0 then
        rec("forja", "abriu-com-dados", true,
            string.format("convFusion: %s | convTransfer: %s | dustLimite=%d",
                convFusionSummary(), convTransferSummary(), FS().maxPlayerDust))
        shoot("forge_open2")
        phaseFailFusion()
        return
    end
    if tries > 15 then
        return fail("forja-sem-dados",
            string.format("visivel=%s fusionData=%d", tostring(visible), fusionCount))
    end
    scheduleEvent(function() waitForgeData(tries + 1) end, 1000)
end

local function phaseSeed()
    if not F() then
        return fail("modulo", "game_forge nao carregado")
    end
    say("!forgetest seed2")
    waitForgeData(0)
end

-- ===== fases 0-1: login @test3 / Druid 3 =====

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
            if entry.name == "Druid 3" then
                c = entry
            end
        end
        if not c then
            return fail("characters", "Druid 3 nao esta' na charlist")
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
