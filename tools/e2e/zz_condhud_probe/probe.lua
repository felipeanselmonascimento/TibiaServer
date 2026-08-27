-- E2E da capsula de icones de condicao ao lado do arco de vida (2026-08-27).
-- Loga com @test2 e dispara o fluxo REAL: player:setStates(mascara) emite
-- onStatesChange -> ConditionsHUD.notifierStatesChange -> addHUDCondition
-- (compat) -> game_healthcircle desenha a capsula. Confere visibilidade,
-- contagem/arte dos icones, posicao relativa ao arco e os gates (condicao com
-- visibleHud=false nao entra; Show Arcs off esconde tudo).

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

local function HC()
    return modules.game_healthcircle
end

local function capsuleInfo()
    local hc = HC()
    local cap = hc.conditionsCapsule
    if not cap then
        return nil
    end
    local icons = {}
    for _, child in ipairs(cap:getChildren()) do
        icons[#icons + 1] = child:getImageSource()
    end
    return {
        vis = cap:isVisible(),
        x = cap:getX(), y = cap:getY(),
        w = cap:getWidth(), h = cap:getHeight(),
        icons = icons
    }
end

local function contem(list, frag)
    for _, s in ipairs(list) do
        if s:find(frag, 1, true) then
            return true
        end
    end
    return false
end

local function encerrar()
    flush(true)
    scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1000)
end

local function fase3()
    -- Show Arcs off esconde a capsula mesmo com condicao ativa; on volta
    local player = g_game.getLocalPlayer()
    HC().setShowArcs(false)
    local info = capsuleInfo()
    rec("gate", "showarcs-off-esconde", info and not info.vis, json.encode(info))
    HC().setShowArcs(true)
    info = capsuleInfo()
    rec("gate", "showarcs-on-volta", info and info.vis and #info.icons > 0, json.encode(info))
    shoot("showarcs_volta")

    -- limpa: capsula some
    player:setStates(0)
    scheduleEvent(function()
        local fim = capsuleInfo()
        rec("limpa", "estados-zerados-esconde", fim and not fim.vis and #fim.icons == 0,
            json.encode(fim))
        shoot("final_limpo")
        encerrar()
    end, 600)
end

local function fase2()
    -- Pz tem visibleHud=false por default: nao pode aparecer na capsula
    local player = g_game.getLocalPlayer()
    player:setStates(PlayerStates.Poison + PlayerStates.Burn + PlayerStates.Haste + PlayerStates.Pz)
    scheduleEvent(function()
        local info = capsuleInfo()
        rec("gate", "pz-fora-da-capsula", info and #info.icons == 3
            and not contem(info.icons, "flags-14"), json.encode(info))
        fase3()
    end, 600)
end

local function fase1()
    local hc = HC()
    local player = g_game.getLocalPlayer()

    rec("setup", "capsula-existe", hc.conditionsCapsule ~= nil)
    rec("setup", "compat-onchange-registrado",
        HudConditionsState ~= nil and HudConditionsState.onChange ~= nil)
    rec("setup", "conditionshud-acessivel",
        m_settings ~= nil and m_settings.ConditionsHUD ~= nil,
        "showInHud=" .. tostring(m_settings and m_settings.getOption
            and m_settings.getOption("showInHudCheckBox")))

    local antes = capsuleInfo()
    rec("setup", "comeca-escondida", antes and not antes.vis, json.encode(antes))

    -- fluxo real: mascara de estados via onStatesChange
    player:setStates(PlayerStates.Poison + PlayerStates.Burn + PlayerStates.Haste)
    scheduleEvent(function()
        local info = capsuleInfo()
        shoot("tres_condicoes")
        rec("render", "visivel-com-3-icones", info and info.vis and #info.icons == 3,
            json.encode(info))
        rec("render", "arte-poison", info and contem(info.icons, "player-state-flags-00"))
        rec("render", "arte-burn", info and contem(info.icons, "player-state-flags-01"))
        rec("render", "arte-haste", info and contem(info.icons, "player-state-flags-06"))

        -- posicao: a direita da capsula = X do arco de vida - CAPSULE_GAP,
        -- centro vertical ~= centro do arco
        local arc = hc.healthCircle
        if info and arc then
            local rightX = info.x + info.w
            local esperadoX = arc:getX() - hc.CAPSULE_GAP
            local arcCenter = arc:getY() + math.floor(hc.imageSizeBroad / 2)
            local capCenter = info.y + math.floor(info.h / 2)
            rec("pos", "encostada-no-arco", math.abs(rightX - esperadoX) <= 1,
                string.format("rightX=%d esperado=%d", rightX, esperadoX))
            rec("pos", "centro-vertical", math.abs(capCenter - arcCenter) <= 2,
                string.format("capCenter=%d arcCenter=%d", capCenter, arcCenter))
        else
            rec("pos", "widgets", false, "capsula ou arco ausente")
        end

        -- altura: 2*padV + n*icone + (n-1)*espaco
        local expH = hc.CAPSULE_PADDING_V * 2 + 3 * hc.CONDITION_ICON_SIZE + 2 * hc.CONDITION_ICON_SPACING
        rec("pos", "altura-3-icones", info and info.h == expH,
            string.format("h=%s exp=%d", info and info.h or "?", expH))

        flush()
        fase2()
    end, 600)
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
            rec("ready", "ready", true)
            flush()
            return scheduleEvent(fase1, 4000)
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
            L().EnterGame.doLogin("@test2", "test")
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
