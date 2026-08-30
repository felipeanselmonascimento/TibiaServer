-- Auditoria do hunting_places.json: quais nomes o client NAO resolve.
-- Equipamento, supplies e valuable drops passam por g_things.getItemByName
-- (indice montado do appearances: marketData.name, com o name do dat de reserva);
-- imbuement passa pela tabela de icones do proprio huntfinder.
-- Escreve /probe_results.json com a lista de faltantes.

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

local function L()
    return modules.client_login
end

local function checar()
    local dados = json.decode(g_resources.readFileContents("/json/hunting_places.json"))

    local eq, sup, loot, imb = {}, {}, {}, {}
    local nHunts = 0

    for _, h in pairs(dados) do
        nHunts = nHunts + 1
        for _, slots in pairs(h.Equipments or {}) do
            for _, nome in pairs(slots) do
                if nome ~= "" then eq[nome] = (eq[nome] or 0) + 1 end
            end
        end
        for _, lst in pairs(h.RecommendedSupplies or {}) do
            for _, nome in ipairs(lst) do sup[nome] = (sup[nome] or 0) + 1 end
        end
        for _, nome in ipairs(h.ValuableDrops or {}) do
            loot[nome] = (loot[nome] or 0) + 1
        end
        for _, lst in pairs(h.RecommendedImbues or {}) do
            for _, nome in ipairs(lst) do imb[nome] = (imb[nome] or 0) + 1 end
        end
    end

    rec("dados", "hunts", nHunts == 131, string.format("hunts=%d", nHunts))

    local function auditar(kind, tabela)
        local total, faltando = 0, 0
        for nome, usos in pairs(tabela) do
            total = total + 1
            if g_things.getItemByName(nome) == 0 then
                faltando = faltando + 1
                rec(kind .. "-falta", nome, false, string.format("%d usos", usos))
            end
        end
        rec(kind, "resumo", faltando == 0,
            string.format("%d nomes, %d sem item", total, faltando))
    end

    auditar("equip", eq)
    auditar("supply", sup)
    auditar("loot", loot)

    -- imbuement: a tabela de icones e do huntfinder (nome -> frame do sheet)
    local hf = modules.game_huntfinder
    local total, semIcone = 0, 0
    for nome, usos in pairs(imb) do
        total = total + 1
        local w = hf and hf.HuntInfo
        -- a tabela e local ao arquivo; testa pelo efeito: o slot fica com o frame
        -- default quando o nome nao esta la. Aqui so lista para conferencia manual
        rec("imbue", nome, true, string.format("%d usos", usos))
    end
    rec("imbue", "resumo", true, string.format("%d nomes distintos", total))

    flush(true)
    scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1500)
end

local function entrar()
    local chars = L().G.characters
    if not chars or #chars == 0 then
        rec("fail", "charlist", false, "sem personagens")
        return flush(true)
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
        rec("fail", "doLoginNeutral", false, err)
        return flush(true)
    end
    local function esperar(t)
        if g_game.isOnline() then
            return scheduleEvent(checar, 5000)
        end
        if t > 60 then
            rec("fail", "online", false, "timeout")
            return flush(true)
        end
        scheduleEvent(function() esperar(t + 1) end, 1000)
    end
    esperar(0)
end

function init()
    scheduleEvent(function()
        L().CharacterList.exitLagLoaded = true
        pcall(function() L().EnterGame.doLogin("@test2", "test") end)
        local function esperarLista(t)
            local chars = L().G.characters
            if chars and #chars > 0 then
                return entrar()
            end
            if t > 30 then
                rec("fail", "charlist", false, "timeout")
                return flush(true)
            end
            scheduleEvent(function() esperarLista(t + 1) end, 1000)
        end
        esperarLista(0)
    end, 8000)
end
