-- E2E do overlay "Weekly Progress" do Task Board (2026-08-27): primeira
-- abertura tem que abrir a escolha de dificuldade SEM as linhas de resultado
-- (showResults=false), com o fundo pre-renderizado (weekly-choice-bg) +
-- dither, janela 320x345 com banda de titulo e tooltips do RubinOT.
-- O runner limpa o kv do taskboard da conta antes (primeira abertura real).

local RESULTS = {}

local function rec(kind, name, ok, detail)
    RESULTS[#RESULTS + 1] = { kind = kind, name = name, ok = ok and true or false,
        detail = detail and tostring(detail) or nil }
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

local TOOLTIPS = {
    choiceBeginner = "Beginner tasks include easy creatures.",
    choiceAdept = "Adept tasks include easy and medium creatures. (Requires level 30)",
    choiceExpert = "Expert tasks include medium and hard creatures. (Requires level 150)",
    choiceMaster = "Master tasks include hard and challenging creatures. (Requires level 400)",
}

local function conferirOverlay()
    local win = g_ui.getRootWidget():recursiveGetChildById("taskBoardWindow")
    if not win then
        return fail("janela", "taskBoardWindow ausente")
    end
    -- com escolha pendente o board tem que abrir SOZINHO na aba Weekly
    -- (comportamento do onShowTaskBoard("weeklyMenu") do RubinOT)
    rec("abertura", "pula-para-weekly", win.contentPanel.weeklyPanel:isVisible(),
        "weeklyVisible=" .. tostring(win.contentPanel.weeklyPanel:isVisible()))

    local overlay = win.contentPanel.weeklyPanel.weeklyOverlay
    rec("overlay", "visivel-primeira-abertura", overlay:isVisible(),
        "visible=" .. tostring(overlay:isVisible()))
    if not overlay:isVisible() then
        shoot("overlay_ausente")
        flush(true)
        return scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1000)
    end

    -- fundo pre-renderizado + dither
    local bg = overlay.choiceBg
    rec("fundo", "weekly-choice-bg", bg ~= nil and bg:getWidth() == 948 and bg:getHeight() == 484,
        bg and (bg:getWidth() .. "x" .. bg:getHeight()) or "ausente")
    rec("fundo", "dither", overlay.choiceDither ~= nil, tostring(overlay.choiceDither ~= nil))

    -- janela 320x345 com caption na banda
    local rw = overlay.resultsWindow
    rec("janela", "320x345", rw:getWidth() == 320 and rw:getHeight() == 345,
        rw:getWidth() .. "x" .. rw:getHeight())
    rec("janela", "caption", rw.headerBar.caption:getText() == "Weekly Progress",
        rw.headerBar.caption:getText())

    -- primeira abertura: linhas de resultado OCULTAS, banner em margin-top 81
    rec("showResults", "kills-oculto", not rw.resultsKills:isVisible(), nil)
    rec("showResults", "deliveries-oculto", not rw.resultsDeliveries:isVisible(), nil)
    rec("showResults", "reward-oculto", not rw.resultsReward:isVisible(), nil)
    -- valores do builder deles (0x140e22030): primeira abertura = bg
    -- pre-renderizado visivel, dither oculto, banner top 59
    rec("banner", "margin-top-59", rw.resultsBackdrop:getMarginTop() == 59,
        "marginTop=" .. rw.resultsBackdrop:getMarginTop())
    rec("modo", "bg-visivel-dither-oculto",
        overlay.choiceBg:isVisible() and not overlay.choiceDither:isVisible(),
        "bg=" .. tostring(overlay.choiceBg:isVisible()) .. " dither=" .. tostring(overlay.choiceDither:isVisible()))

    -- tooltips exatos do rubinot_dx.exe
    for id, esperado in pairs(TOOLTIPS) do
        local b = rw[id]
        rec("tooltip", id, b and b:getTooltip() == esperado, b and b:getTooltip() or "ausente")
    end
    -- estados de habilitado (registro; depende do level do char)
    local estados = {}
    for _, id in ipairs({ "choiceBeginner", "choiceAdept", "choiceExpert", "choiceMaster" }) do
        estados[#estados + 1] = id .. "=" .. tostring(rw[id]:isEnabled())
    end
    rec("botoes", "enabled", true, table.concat(estados, " "))

    scheduleEvent(function()
        shoot("primeira_abertura")

        -- estado com resultados (so layout, client-side): dither sobre o
        -- conteudo real, banner top 41, linhas visiveis nos formatos deles
        overlay.choiceBg:setVisible(false)
        overlay.choiceDither:setVisible(true)
        rw.resultsBackdrop:setMarginTop(41)
        rw.resultsKills:setText("You have completed 3 / 6 kill tasks.")
        rw.resultsDeliveries:setText("You have completed 2 / 6 delivery tasks.")
        rw.resultsReward:setText("Total earned: 1,250 and 5")
        rw.resultsKills:setVisible(true)
        rw.resultsDeliveries:setVisible(true)
        rw.resultsReward:setVisible(true)
        scheduleEvent(function()
            shoot("com_resultados")

            -- escolhe Beginner e confere que o overlay fecha
            modules.game_taskboard.TaskBoard.weeklyChoice("beginner")
            scheduleEvent(function()
                rec("escolha", "overlay-fecha", not overlay:isVisible(),
                    "visible=" .. tostring(overlay:isVisible()))
                -- aba renderizada: barra/labels/rewards nas medidas do binario
                local wp = win.contentPanel.weeklyPanel
                local la = wp.progressPanel.labelsArt
                rec("barra", "labels-art-737x63", la:getWidth() == 737 and la:getHeight() == 63,
                    la:getWidth() .. "x" .. la:getHeight())
                rec("barra", "painel-781x109",
                    wp.progressPanel:getWidth() == 781 and wp.progressPanel:getHeight() == 109,
                    wp.progressPanel:getWidth() .. "x" .. wp.progressPanel:getHeight())
                rec("rewards", "painel-152x109",
                    wp.rewardsPanel:getWidth() == 152 and wp.rewardsPanel:getHeight() == 109,
                    wp.rewardsPanel:getWidth() .. "x" .. wp.rewardsPanel:getHeight())
                local cell = wp.deliveryPanel.grid:getChildByIndex(1)
                local nome = cell and cell.headerBar.caption:getText() or "?"
                rec("celula", "nome-capitalizado", nome:sub(1, 1):match("%u") ~= nil, nome)
                shoot("apos_escolha")

                -- aba do shop: catalogo do RubinOT (24 ofertas, card 296x146)
                modules.game_taskboard.TaskBoard.showTab("shop")
                scheduleEvent(function()
                    local lista = win.contentPanel.shopPanel.shopInset.shopList
                    rec("shop", "24-ofertas", lista:getChildCount() == 24,
                        "ofertas=" .. lista:getChildCount())
                    local c1 = lista:getChildByIndex(1)
                    if c1 then
                        rec("shop", "card-296x146", c1:getWidth() == 296 and c1:getHeight() == 146,
                            c1:getWidth() .. "x" .. c1:getHeight())
                        rec("shop", "primeiro-nome", c1.headerBar.caption:getText() == "Feral Trapper (Base Outfit)",
                            c1.headerBar.caption:getText())
                        rec("shop", "preco-100k", c1.priceView.value:getText() == "100,000",
                            c1.priceView.value:getText())
                        rec("shop", "sem-htp-buy-off", not c1.buyButton:isEnabled(),
                            tostring(c1.buyButton:getTooltip()))
                    end
                    local ultimo = lista:getChildByIndex(24)
                    if ultimo then
                        rec("shop", "promo-card", ultimo.wheelLabel:isVisible()
                            and ultimo.wheelLabel:getText():find("/ 50") ~= nil,
                            ultimo.headerBar.caption:getText() .. " | " .. ultimo.wheelLabel:getText())
                    end
                    local cama = lista:getChildByIndex(23)
                    if cama then
                        rec("shop", "bone-bed-2-pecas", cama.bed0:isVisible() and cama.bed1:isVisible(),
                            cama.headerBar.caption:getText())
                    end
                    shoot("shop")
                    flush(true)
                    scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1000)
                end, 800)
            end, 2500)
        end, 800)
    end, 800)
end

local function abrirBoard()
    local ok, err = pcall(function()
        modules.game_taskboard.TaskBoard.toggle()
    end)
    if not ok then
        return fail("toggle", err)
    end
    -- espera o snapshot chegar e renderizar
    scheduleEvent(conferirOverlay, 4000)
end

local function entrar()
    local chars = L().G.characters
    if not chars or #chars == 0 then
        return fail("charlist", "sem personagens")
    end
    local c = chars[1]
    for _, ch in ipairs(chars) do
        if not tostring(ch.name):find("Noob") then
            c = ch
            break
        end
    end
    rec("login", "personagem", true, tostring(c.name))
    local ok, err = pcall(function()
        L().CharacterList.doLoginNeutral(c.vocation or 0, {
            worldIp = c.worldIp, worldPort = c.worldPort,
            worldName = c.worldName, worldId = c.worldId,
            characterName = c.name
        })
    end)
    if not ok then
        return fail("doLoginNeutral", err)
    end
    local function esperar(t)
        if g_game.isOnline() then
            return scheduleEvent(abrirBoard, 4000)
        end
        if t > 60 then
            return fail("online", "timeout")
        end
        scheduleEvent(function() esperar(t + 1) end, 1000)
    end
    esperar(0)
end

function init()
    scheduleEvent(function()
        if not L() then
            return fail("client_login", "modulo ausente")
        end
        L().CharacterList.exitLagLoaded = true
        local ok, err = pcall(function()
            L().EnterGame.doLogin("@test4", "test")
        end)
        if not ok then
            return fail("doLogin", err)
        end
        local function esperarLista(t)
            local chars = L().G.characters
            if chars and #chars > 0 then
                return entrar()
            end
            if t > 30 then
                return fail("charlist", "timeout")
            end
            scheduleEvent(function() esperarLista(t + 1) end, 1000)
        end
        esperarLista(0)
    end, 8000)
end
