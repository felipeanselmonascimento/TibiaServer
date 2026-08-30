-- E2E do mapa marcado como o do RubinOT. Loga com @test2 e confere:
--   - MAP VIEW: os ~5900 marcadores deles (RealMap.addWorldMarkers) entraram, um
--     deles responde no getWidgetInfoFromPoint com a descricao certa e type "poi"
--     (right-click nao pode oferecer "Delete mark"), e os nomes de area estao la
--   - o conjunto proprio que foi retirado (MapCities: nome de cidade ancorado no
--     templo + 90 marcas de guia) nao voltou
--   - HUNTFINDER: um label por area posicionavel, sem duplicar em re-attach; os
--     nomes do print deles (Carlin City, Ghostlands...) na posicao do map.dat;
--     camera em Carlin z7 visivel, z10 (andar de hunt) escondido
-- Screenshots em /shots para conferencia visual.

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

-- centro de Carlin no map.dat deles: e o enquadramento do print do RubinOT
local CARLIN = { x = 32340, y = 31789, z = 7 }

local function labelPorNome(state, nome)
    for _, e in ipairs(state.labels) do
        if e.widget:getText() == nome then
            return e
        end
    end
    return nil
end

-- marcador do acervo deles em Thais (markers.lua)
local THAIS_TEMPLO = { x = 32369, y = 32241, z = 7 }
local THAIS_DEPOT = { x = 32347, y = 32226, z = 7 }

local function infoNoTile(mw, pos)
    local tp = mw:getTilePoint(pos)
    if not tp or tp.x < 0 then
        return nil
    end
    return mw:getWidgetInfoFromPoint(tp)
end

local function checarMapView(seguir)
    local mm = modules.game_minimap
    local mw = mm and mm.minimapWidget

    if not mw then
        rec("mapview", "widget", false, "minimapWidget nil")
        return seguir()
    end

    rec("mapview", "marcadores-entraram", mw.worldMarkersDone == true)

    local n = 0
    for _ in pairs(mw:getMinimapWidgets()) do n = n + 1 end
    rec("mapview", "quantidade", n >= 5000 and n <= 6500, string.format("widgets=%d", n))

    rec("mapview", "labels-de-area", mw.mapAreaLabelsState ~= nil,
        mw.mapAreaLabelsState and string.format("labels=%d", #mw.mapAreaLabelsState.labels))

    -- o conjunto proprio saiu de cena
    rec("mapview", "mapcities-retirado", mm.MapCities == nil and mm.MapCitiesData == nil
        and mw.mapCitiesState == nil)

    if not mm.minimapWindow:isVisible() then
        pcall(function() mm.toggle() end)
    end
    pcall(function() mm.minimapWindow:setHeight(300) end)
    mw:setCameraPosition(THAIS_TEMPLO)
    pcall(function() mw:setZoom(3) end)

    scheduleEvent(function()
        local info = infoNoTile(mw, THAIS_TEMPLO)
        rec("mapview", "marcador-templo", info and info.tooltip == "Temple",
            info and info.tooltip or "nil")
        -- nao e marca do jogador: o right-click nao pode oferecer "Delete mark"
        rec("mapview", "marcador-type-poi", info and info.type == "poi",
            info and tostring(info.type) or "nil")

        local infoDepot = infoNoTile(mw, THAIS_DEPOT)
        rec("mapview", "marcador-depot", infoDepot and infoDepot.tooltip == "Depot & bank",
            infoDepot and infoDepot.tooltip or "nil")

        shoot("mapview_thais")
        seguir()
    end, 1200)
end

-- o mapa da Cyclopedia: mesmo acervo (setUIMarkers ja chamava addWorldMarkers)
-- mais os nomes de area; o painel e recriado a cada aberta
local function checarCyclopedia()
    local ok, err = pcall(function()
        local cy = modules.game_cyclopedia

        cy.Cyclopedia:open()

        for _, child in pairs(cy.cyclopediaOptionsPanel:getChildren()) do
            if child.category:getText() == "Map" then
                cy.onOptionChange(child)
                break
            end
        end
    end)

    if not ok then
        rec("cyclo", "abrir", false, err)
        flush(true)
        return
    end

    scheduleEvent(function()
        local cy = modules.game_cyclopedia
        local cw = cy.VisibleCyclopediaPanel
            and cy.VisibleCyclopediaPanel:recursiveGetChildById("minimap")

        rec("cyclo", "widget", cw ~= nil)

        if cw then
            local n = 0
            for _ in pairs(cw:getMinimapWidgets()) do n = n + 1 end
            -- 5918 e nao 11836: o guard worldMarkersDone impede a segunda leva
            rec("cyclo", "marcadores-sem-dobrar", n >= 5000 and n <= 6500,
                string.format("widgets=%d", n))
            rec("cyclo", "labels-de-area", cw.mapAreaLabelsState ~= nil,
                cw.mapAreaLabelsState and string.format("labels=%d", #cw.mapAreaLabelsState.labels))

            cw:setCameraPosition(THAIS_TEMPLO)
            pcall(function() cw:setZoom(2) end)
            scheduleEvent(function()
                shoot("cyclo_thais")
                flush(true)
                scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1500)
            end, 1500)
        else
            flush(true)
        end
    end, 2000)
end

local function checar()
    -- o huntfinder e sandboxed: os globais dele saem por modules.game_huntfinder
    local hf = modules.game_huntfinder
    local mf = hf and hf.MapFinder

    if not mf or not mf.widget then
        return fail("huntfinder", "MapFinder nao inicializou no onGameStart")
    end

    local mw = mf.widget

    -- 0) dados brutos
    local comCentro = 0
    for _, a in pairs(RubinotMapAreas or {}) do
        if a.center then comCentro = comCentro + 1 end
    end
    rec("dados", "areas-com-centro", comCentro >= 150,
        string.format("centros=%d regioes=%d", comCentro, #(RubinotMapRegions or {})))

    -- 1) attach
    local state = mw.mapAreaLabelsState
    rec("build", "attached", state ~= nil)
    if not state then
        return fail("attach", "mapAreaLabelsState nil")
    end
    rec("build", "labels", #state.labels >= 150 and #state.labels <= 240,
        string.format("labels=%d", #state.labels))

    -- re-attach nao pode duplicar (MapFinder.init roda a cada onGameStart)
    local antes = #state.labels
    RealMap.setAreaLabels(mw)
    rec("build", "sem-duplicar", #mw.mapAreaLabelsState.labels == antes,
        string.format("%d -> %d", antes, #mw.mapAreaLabelsState.labels))

    -- 2) os nomes do print deles -- so as SUBAREAS
    for _, nome in ipairs({ "Carlin City", "Ghostlands", "Fields of Glory",
                            "Ice Islands", "Carlin Surroundings", "Thais City" }) do
        rec("nomes", nome, labelPorNome(state, nome) ~= nil)
    end

    -- nome de CIDADE (area type 1) nao entra: o centro deles no map.dat cai em
    -- cima do marcador do templo (em Thais, logo abaixo do "Thais City").
    -- Cuidado: existe TAMBEM uma subarea chamada "Thais" (id 454), noutro ponto
    -- -- essa fica. O teste e por POSICAO, nao por nome
    local naCidade = {
        { nome = "Thais", x = 32369, y = 32241, z = 7 },
        { nome = "Carlin", x = 32364, y = 31706, z = 7 },
        { nome = "Ab'Dendriel", x = 32623, y = 31712, z = 7 },
    }

    for _, c in ipairs(naCidade) do
        local achou = false

        for _, e in ipairs(state.labels) do
            if e.pos.x == c.x and e.pos.y == c.y and e.pos.z == c.z then
                achou = true
            end
        end

        rec("cidade-fora", c.nome, not achou)
    end

    -- a subarea homonima continua (noutro tile)
    rec("cidade-fora", "subarea-Thais-fica", labelPorNome(state, "Thais") ~= nil)

    -- 3) enquadrar Carlin e conferir posicao/visibilidade
    if not hf.HuntFinder.widget:isVisible() then
        pcall(function() hf.HuntFinder.widget:show() end)
    end
    mw:setCameraPosition(CARLIN)

    scheduleEvent(function()
        local carlinCity = labelPorNome(state, "Carlin City")
        rec("z7", "visivel", carlinCity and carlinCity.widget:isVisible(),
            carlinCity and tostring(carlinCity.widget:isVisible()))

        -- o label tem que cair no centro do tile que o map.dat aponta
        local tp = mw:getTilePoint(CARLIN)
        if carlinCity and tp and tp.x >= 0 then
            local r = carlinCity.widget:getRect()
            local cx, cy = r.x + r.width / 2, r.y + r.height / 2
            local dist = math.max(math.abs(cx - tp.x), math.abs(cy - tp.y))
            rec("z7", "ancorado-no-centro", dist <= 4,
                string.format("label=(%d,%d) tile=(%d,%d)", cx, cy, tp.x, tp.y))
        else
            rec("z7", "ancorado-no-centro", false, "tile fora da vista")
        end
        shoot("carlin_z7")

        -- 4) andar de hunt: os nomes sao todos de superficie, tem que sumir
        mw:setCameraPosition({ x = CARLIN.x, y = CARLIN.y, z = 10 })
        scheduleEvent(function()
            rec("z10", "escondido", carlinCity and not carlinCity.widget:isVisible(),
                carlinCity and tostring(carlinCity.widget:isVisible()))
            shoot("carlin_z10")

            -- 5) volta para z7 e reaparece
            mw:setCameraPosition(CARLIN)
            scheduleEvent(function()
                rec("volta", "reaparece", carlinCity and carlinCity.widget:isVisible(),
                    carlinCity and tostring(carlinCity.widget:isVisible()))
                shoot("carlin_volta")
                checarCyclopedia()
            end, 1200)
        end, 1200)
    end, 1500)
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
            return scheduleEvent(function()
                checarMapView(checar)
            end, 5000)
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
