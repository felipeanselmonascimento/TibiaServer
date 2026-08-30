-- E2E dos nomes de area escritos no mapa do huntfinder (RealMap.setAreaLabels).
-- Loga com @test2, abre o huntfinder e confere:
--   - os dados (RubinotMapAreas com center + RubinotMapRegions) chegaram
--   - o attach criou um label por area posicionavel, sem duplicar em re-attach
--   - os nomes do print do RubinOT existem (Carlin City, Ghostlands, Fields of
--     Glory, Ice Islands, Carlin) e cada um cai na posicao do map.dat
--   - camera em Carlin z7: labels visiveis; z10 (andar de hunt): escondidos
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
    rec("build", "labels", #state.labels >= 150 and #state.labels <= 260,
        string.format("labels=%d", #state.labels))

    -- re-attach nao pode duplicar (MapFinder.init roda a cada onGameStart)
    local antes = #state.labels
    RealMap.setAreaLabels(mw)
    rec("build", "sem-duplicar", #mw.mapAreaLabelsState.labels == antes,
        string.format("%d -> %d", antes, #mw.mapAreaLabelsState.labels))

    -- 2) os nomes do print deles
    for _, nome in ipairs({ "Carlin City", "Ghostlands", "Fields of Glory",
                            "Ice Islands", "Carlin", "Carlin Surroundings" }) do
        rec("nomes", nome, labelPorNome(state, nome) ~= nil)
    end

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
                flush(true)
                scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1500)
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
