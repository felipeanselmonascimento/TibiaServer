-- E2E dos nomes de cidade + marcadores estilo Global no Map View (cities.lua).
-- Loga com @test2, abre o Map View e confere:
--   - dados carregados, labels e marcadores construidos (30 cidades, ~2100 pontos)
--   - zoom longe: label visivel, marcadores cortados (ignoreWidget)
--   - zoom perto: label some e o marcador do templo de Thais responde no
--     getWidgetInfoFromPoint com o tooltip certo (e o hover do gamelib usa isso)
--   - andar diferente: marcador de z7 nao responde com a camera em z8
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

local function MM()
    return modules.game_minimap
end

local function stateOf(widget)
    -- o estado mora no field do widget (userdata nao serve de chave de tabela:
    -- cada push do C++ cria um userdata novo)
    return widget.mapCitiesState
end

local function acharLabel(cityName)
    local state = stateOf(MM().minimapWidget)
    if not state then
        return nil
    end
    for _, e in ipairs(state.labels) do
        if e.name == cityName then
            return e
        end
    end
    return nil
end

local THAIS = { x = 32369, y = 32241, z = 7 }

local function infoNoTile(mw, pos)
    local tp = mw:getTilePoint(pos)
    if not tp or tp.x < 0 then
        return nil
    end
    return mw:getWidgetInfoFromPoint(tp)
end

local function checar()
    local mm = MM()
    local mw = mm.minimapWidget

    -- 0) dados e construcao
    local d = mm.MapCitiesData
    local nCidades = d and d.cities and #d.cities or 0
    rec("build", "dados", nCidades >= 25, string.format("cidades=%d marcas=%d",
        nCidades, d and d.marks and #d.marks or 0))
    local state = stateOf(mw)
    rec("build", "attached", state ~= nil)
    rec("build", "widgets", state and #state.labels == nCidades and state.markerCount > 50
        and state.markerCount < 300,
        state and string.format("labels=%d markers=%d", #state.labels, state.markerCount) or "nil")

    if not mm.minimapWindow:isVisible() then
        pcall(function() mm.toggle() end)
    end
    pcall(function() mm.minimapWindow:setHeight(300) end)

    -- 1) zoom longe sobre Thais: label visivel, marcador cortado pelo zoom
    mw:setCameraPosition(THAIS)
    mw:setZoom(1)
    scheduleEvent(function()
        local label = acharLabel("Thais")
        rec("far", "label-existe", label ~= nil)
        rec("far", "label-visivel", label and label.widget:isVisible(),
            label and tostring(label.widget:isVisible()))
        -- marca de guia e como marca pessoal: visivel em QUALQUER zoom
        local info = infoNoTile(mw, THAIS)
        rec("far", "marca-sempre-visivel", info and info.tooltip == "Temple",
            info and info.tooltip or "nil")
        shoot("far_thais")

        -- 2) zoom perto no templo de Thais: marcador responde com tooltip certo
        mw:setZoom(4)
        scheduleEvent(function()
            rec("near", "label-escondido", label and not label.widget:isVisible(),
                label and tostring(label.widget:isVisible()))
            local info2 = infoNoTile(mw, THAIS)
            rec("near", "marker-templo", info2 and info2.tooltip == "Temple",
                info2 and info2.tooltip or "nil")
            -- POI tem type proprio: o right-click NAO pode oferecer "Delete mark"
            rec("near", "marker-type-poi", info2 and info2.type == "poi",
                info2 and tostring(info2.type) or "nil")
            -- a marca de Depot da guia de Thais (32321,32212)
            local infoDepot = infoNoTile(mw, { x = 32321, y = 32212, z = 7 })
            rec("near", "marca-depot", infoDepot and infoDepot.tooltip == "Depot",
                infoDepot and infoDepot.tooltip or "nil")
            shoot("near_thais_temple")

            -- 3) andar diferente: marcador de z7 nao responde em z8
            mw:setCameraPosition({ x = THAIS.x, y = THAIS.y, z = 8 })
            scheduleEvent(function()
                local info3 = infoNoTile(mw, THAIS)
                rec("floor", "marker-z7-some", not (info3 and info3.tooltip == "Temple"),
                    info3 and info3.tooltip or "nil")
                shoot("floor8_thais")

                -- 4) Targuna no zoom 3 (label + marcadores juntos)
                mw:setCameraPosition({ x = 31935, y = 31926, z = 7 })
                mw:setZoom(3)
                scheduleEvent(function()
                    local tLabel = acharLabel("Targuna")
                    rec("targuna", "label-visivel", tLabel and tLabel.widget:isVisible())
                    local infoT = infoNoTile(mw, { x = 31935, y = 31926, z = 7 })
                    rec("targuna", "marker-templo", infoT and infoT.tooltip == "Temple",
                        infoT and infoT.tooltip or "nil")
                    shoot("targuna_mid")

                    -- 5) mapa da Cyclopedia: attach + marcadores + shot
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
                            rec("cyclo", "attached", cw.mapCitiesState ~= nil)
                            cw:setCameraPosition(THAIS)
                            pcall(function() cw:setZoom(3) end)
                            scheduleEvent(function()
                                local infoC = nil
                                local tp = cw:getTilePoint(THAIS)
                                if tp and tp.x >= 0 then
                                    infoC = cw:getWidgetInfoFromPoint(tp)
                                end
                                -- o RealMap poe um marcador "Temple" proprio no mesmo
                                -- tile; qualquer um dos dois respondendo vale
                                rec("cyclo", "marker-templo", infoC and infoC.tooltip
                                    and infoC.tooltip:find("Temple") ~= nil,
                                    infoC and infoC.tooltip or "nil")
                                shoot("cyclo_thais")
                                flush(true)
                                scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1500)
                            end, 1500)
                        else
                            flush(true)
                        end
                    end, 2000)
                end, 1200)
            end, 1200)
        end, 1200)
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
