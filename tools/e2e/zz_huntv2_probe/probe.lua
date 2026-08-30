-- E2E das features portadas do huntfinder v2 do RubinOT:
--   - imbuements paginados (o painel tem 3 slots e 394 das 653 combinacoes
--     hunt/vocacao do json pedem 4 a 6 -- antes os extras sumiam)
--   - "2x" no slot quando a hunt pede o mesmo imbuement duas vezes
--   - Team Size "All" (nao filtra por tamanho de time)
--   - ordenar por XP/Loot, que estava morto (gsub("k") minusculo num json com K)
-- Screenshots em /shots.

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

local function huntPorNome(hf, nome)
    for _, h in ipairs(hf.HuntConfig.data) do
        if h:getName() == nome then
            return h
        end
    end
end

local function checar()
    local hf = modules.game_huntfinder

    if not hf or not hf.HuntConfig or not hf.HuntConfig.data then
        return fail("huntfinder", "modulo nao carregou")
    end

    -- 1) parseRate: era isto que matava o sort (K maiusculo virava nil)
    local casos = {
        { "80K", 80000 }, { "5.2KK", 5200000 }, { "9.5kk", 9500000 },
        { "1,5KK", 1500000 }, { "N/A", 0 }, { "+900K", 900000 }, { "1200", 1200 },
    }
    for _, c in ipairs(casos) do
        local v = hf.HuntConfig.parseRate(c[1])
        rec("parseRate", c[1], v == c[2], string.format("%s (esperado %s)", tostring(v), tostring(c[2])))
    end

    -- 2) contagem: Abandoned Sewers pede Dragon Hide duas vezes no json
    local sewers = huntPorNome(hf, "Abandoned Sewers")
    rec("count", "hunt-existe", sewers ~= nil)
    if sewers then
        local lista = sewers:getRecommendedImbuesByVocation("Knight")
        local dragon
        for _, e in ipairs(lista) do
            if e.name:lower() == "dragon hide" then dragon = e end
        end
        -- 6 nomes no json, 5 entradas depois de juntar o repetido
        rec("count", "colapsou", #lista == 5, string.format("entradas=%d", #lista))
        rec("count", "dragon-hide-2x", dragon and dragon.count == 2,
            dragon and tostring(dragon.count) or "nao achou")
    end

    -- 3) o painel: abrir a hunt e conferir paginador + badge. A janela TEM de estar
    -- visivel: isVisible() sobe a cadeia de pais, e o init() do modulo deixa o
    -- widget escondido -- sem o show() os checks dariam falso negativo
    pcall(function() hf.show() end)
    hf.HuntFinder:setVocation("Knight")
    hf.HuntFinder:showHuntInfo(sewers)

    scheduleEvent(function()
        local w = hf.HuntFinder.widget
        local pager = w:recursiveGetChildById("imbuesPager")
        local painel = w:recursiveGetChildById("imbuiContentPanel")

        rec("painel", "pager-visivel", pager and pager:isVisible(),
            pager and pager:getText() or "nil")
        rec("painel", "pager-texto", pager and pager:getText() == "1 - 2",
            pager and pager:getText() or "nil")

        local slot0 = painel:getChildById("slot0")
        rec("painel", "badge-2x", slot0.countLabel:isVisible() and slot0.countLabel:getText() == "2x",
            slot0.countLabel:getText())
        local tooltipPagina1 = slot0:getTooltip()
        shoot("imbues_pagina1")

        -- clicar no paginador troca de pagina
        pager:onClick()
        scheduleEvent(function()
            rec("painel", "pagina2-texto", pager:getText() == "2 - 2", pager:getText())
            rec("painel", "pagina2-mudou", slot0:getTooltip() ~= tooltipPagina1,
                string.format("%s -> %s", tostring(tooltipPagina1), tostring(slot0:getTooltip())))
            shoot("imbues_pagina2")

            -- volta ciclando
            pager:onClick()
            rec("painel", "cicla", pager:getText() == "1 - 2", pager:getText())

            -- 4) Team Size "All"
            hf.HuntFinder:setTeamSize("Solo")
            local nSolo = #hf.HuntConfig:getHuntByVocation("Knight", hf.ListPanel)
            hf.HuntFinder:setTeamSize("All")
            local nAll = #hf.HuntConfig:getHuntByVocation("Knight", hf.ListPanel)
            rec("teamsize", "All-aceito", hf.HuntFinder.teamSize == "All", hf.HuntFinder.teamSize)
            rec("teamsize", "All-mostra-mais", nAll > nSolo,
                string.format("solo=%d all=%d", nSolo, nAll))

            -- 5) sort por XP realmente ordena
            hf.HuntFinder.sortType = 3
            local lista = hf.HuntConfig:getHuntByVocation("Knight", hf.ListPanel)
            local ordenado, primeiro, ultimo = true, nil, nil
            for i = 1, #lista - 1 do
                local a = hf.HuntConfig.parseRate(lista[i]:getXPHour())
                local b = hf.HuntConfig.parseRate(lista[i + 1]:getXPHour())
                if i == 1 then primeiro = a end
                ultimo = b
                if a < b then ordenado = false end
            end
            rec("sort", "xp-decrescente", ordenado and (primeiro or 0) > 0,
                string.format("%s ... %s (%d hunts)", tostring(primeiro), tostring(ultimo), #lista))

            hf.HuntFinder.sortType = 1
            shoot("lista_all")
            flush(true)
            scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1500)
        end, 600)
    end, 1200)
end

local function entrar()
    local chars = L().G.characters
    if not chars or #chars == 0 then
        return fail("charlist", "sem personagens")
    end
    local c = chars[1]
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
            return scheduleEvent(checar, 5000)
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
        L().CharacterList.exitLagLoaded = true
        local ok, err = pcall(function() L().EnterGame.doLogin("@test2", "test") end)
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
