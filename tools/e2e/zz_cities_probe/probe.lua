-- E2E dos nomes de cidade + icones de servico no Map View (cities.lua).
-- Loga com @test2, abre o Map View e confere:
--   - dados carregados e widgets construidos (30 cidades, ~190 POIs)
--   - zoom longe: label visivel, icone escondido
--   - zoom perto: icone visivel (e ancorado no tile certo), label escondido
--   - andar diferente: POI de z7 some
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

local function acharEntry(kind, cityName, poiType)
    for _, e in ipairs(MM().MapCities.widgets) do
        if e.kind == kind and e.name == cityName and (kind == "label" or e.t == poiType) then
            return e
        end
    end
    return nil
end

local function contar(pred)
    local n = 0
    for _, e in ipairs(MM().MapCities.widgets) do
        if pred(e) then n = n + 1 end
    end
    return n
end

local THAIS = { x = 32369, y = 32241, z = 7 }

local function checar()
    local mm = MM()
    local mw = mm.minimapWidget

    -- 0) dados e construcao
    local nCidades = mm.MapCitiesData and #mm.MapCitiesData or 0
    rec("build", "dados", nCidades >= 25, "cidades no data: " .. nCidades)
    rec("build", "built", mm.MapCities.built == true, tostring(mm.MapCities.built))
    local nLabels = contar(function(e) return e.kind == "label" end)
    local nPois = contar(function(e) return e.kind == "poi" end)
    rec("build", "widgets", nLabels == nCidades and nPois > 100,
        string.format("labels=%d pois=%d", nLabels, nPois))

    -- garantir o Map View aberto e maior (para caber a cidade no shot)
    if not mm.minimapWindow:isVisible() then
        pcall(function() mm.toggle() end)
    end
    pcall(function() mm.minimapWindow:setHeight(300) end)

    -- 1) zoom longe sobre Thais: label visivel, POI escondido
    mw:setCameraPosition(THAIS)
    mw:setZoom(1)
    scheduleEvent(function()
        local label = acharEntry("label", "Thais")
        local temple = acharEntry("poi", "Thais", "temple")
        rec("far", "label-existe", label ~= nil)
        rec("far", "label-visivel", label and label.widget:isVisible(),
            label and tostring(label.widget:isVisible()))
        rec("far", "poi-escondido", temple and not temple.widget:isVisible(),
            temple and tostring(temple.widget:isVisible()))
        shoot("far_thais")

        -- 2) zoom perto no templo de Thais: POI visivel e ancorado no tile
        mw:setZoom(4)
        scheduleEvent(function()
            rec("near", "label-escondido", label and not label.widget:isVisible(),
                label and tostring(label.widget:isVisible()))
            rec("near", "poi-visivel", temple and temple.widget:isVisible(),
                temple and tostring(temple.widget:isVisible()))
            if temple then
                -- getTilePoint ja devolve coordenada ABSOLUTA de tela
                local tp = mw:getTilePoint(temple.pos)
                local w = temple.widget
                local cx = w:getX() + math.floor(w:getWidth() / 2)
                local cy = w:getY() + math.floor(w:getHeight() / 2)
                local d = math.max(math.abs(cx - tp.x), math.abs(cy - tp.y))
                rec("near", "poi-ancorado", d <= 24, string.format(
                    "widgetCenter=(%d,%d) tilePoint=(%d,%d) d=%d", cx, cy, tp.x, tp.y, d))
            end
            shoot("near_thais_temple")

            -- 3) andar diferente: POI de z7 some
            mw:setCameraPosition({ x = THAIS.x, y = THAIS.y, z = 8 })
            scheduleEvent(function()
                rec("floor", "poi-z7-some", temple and not temple.widget:isVisible(),
                    temple and tostring(temple.widget:isVisible()))
                local depot8 = acharEntry("poi", "Thais", "depot")
                rec("floor", "info-depot", true, depot8 and ("depot z=" .. depot8.z) or "sem depot")
                shoot("floor8_thais")

                -- 4) Targuna com zoom medio (label + icones juntos no zoom 2..3)
                mw:setCameraPosition({ x = 31935, y = 31926, z = 7 })
                mw:setZoom(3)
                scheduleEvent(function()
                    local tLabel = acharEntry("label", "Targuna")
                    local tDepot = acharEntry("poi", "Targuna", "depot")
                    rec("targuna", "label-visivel", tLabel and tLabel.widget:isVisible())
                    rec("targuna", "depot-visivel", tDepot and tDepot.widget:isVisible())

                    -- diagnostico do label preso no topo: onde o layout deixou o
                    -- label vs onde o tile projeta, antes e depois de um update
                    local tr = mw:getTileRect({ x = 31935, y = 31926, z = 7 })
                    local lw = tLabel and tLabel.widget
                    rec("targuna", "diag-pre", true, string.format(
                        "label=(%d,%d %dx%d) tileRect=(%d,%d %dx%d) zoom=%d cam=%s",
                        lw and lw:getX() or -1, lw and lw:getY() or -1,
                        lw and lw:getWidth() or -1, lw and lw:getHeight() or -1,
                        tr.x or -1, tr.y or -1, tr.width or -1, tr.height or -1,
                        mw:getZoom(), json.encode(mw:getCameraPosition())))
                    shoot("targuna_mid")

                    mw:updateLayout()
                    scheduleEvent(function()
                        rec("targuna", "diag-pos-update", true, string.format(
                            "label=(%d,%d)", lw and lw:getX() or -1, lw and lw:getY() or -1))
                        shoot("targuna_pos_update")
                        flush(true)
                        scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1500)
                    end, 600)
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
