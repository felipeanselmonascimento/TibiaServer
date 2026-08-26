-- E2E do relato de 2026-08-26: minimizar a janela e restaurar deixa o arco de
-- vida/mana fora de posicao/escala. O runner (run_arc_probe.ps1) minimiza e
-- restaura a janela via user32 entre as duas medicoes; este probe compara a
-- geometria dos arcos antes/depois.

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

local function rectOf(w)
    if not w then return nil end
    return { x = w:getX(), y = w:getY(), w = w:getWidth(), h = w:getHeight(),
        vis = w:isVisible() }
end

local function snapshot()
    local hc = HC()
    local mp = modules.game_interface.getMapPanel()
    return {
        window = { w = g_window.getWidth(), h = g_window.getHeight() },
        mapPanel = rectOf(mp),
        health = rectOf(hc.healthCircle),
        healthFront = rectOf(hc.healthCircleFront),
        mana = rectOf(hc.manaCircle),
        manaFront = rectOf(hc.manaCircleFront),
        imageSizeBroad = hc.imageSizeBroad,
        imageSizeThin = hc.imageSizeThin,
        arcImageBroad = hc.arcImageBroad,
    }
end

local PRE = nil

local function cmp(name, a, b)
    if not a or not b then
        rec("cmp", name, false, "widget ausente")
        return
    end
    local d = math.max(math.abs(a.x - b.x), math.abs(a.y - b.y),
        math.abs(a.w - b.w), math.abs(a.h - b.h))
    rec("cmp", name, d <= 2,
        string.format("pre=(%d,%d %dx%d vis=%s) pos=(%d,%d %dx%d vis=%s) dmax=%d",
            a.x, a.y, a.w, a.h, tostring(a.vis), b.x, b.y, b.w, b.h, tostring(b.vis), d))
end

-- A cada passo do runner (go_N.txt) tira snapshot + screenshot e confere a
-- INVARIANTE: o arco tem que estar centrado no mapPanel e com a altura
-- arcHeightPct * altura do painel.
local function checarInvariante(step, snap)
    local hc = HC()
    local mp = snap.mapPanel
    local expH = math.floor(mp.h * hc.arcHeightPct)
    local centerY = mp.y + math.floor(mp.h / 2)
    -- centro vertical do arco (usa o front, que guarda a altura cheia via getY do circle)
    local arcTop = snap.health.y
    local arcCenter = arcTop + math.floor(expH / 2)
    rec("step" .. step, "imageSizeBroad-vs-painel", math.abs(snap.imageSizeBroad - expH) <= 2,
        string.format("imageSizeBroad=%d expH=%d mapPanel=%dx%d@(%d,%d)",
            snap.imageSizeBroad, expH, mp.w, mp.h, mp.x, mp.y))
    rec("step" .. step, "centro-vertical", math.abs(arcCenter - centerY) <= math.floor(mp.h * 0.06),
        string.format("arcCenter=%d panelCenter=%d arcTop=%d", arcCenter, centerY, arcTop))
    local mpw = modules.game_interface.getMapPanel()
    local f = mpw.onGeometryChange
    local temHC = "?"
    if type(f) == "table" then
        temHC = "nao"
        for i, fn in ipairs(f) do
            if fn == HC().whenMapResizeChange then
                temHC = "sim@" .. i
            end
        end
    end
    local quem = {}
    if type(f) == "table" then
        for i, fn in ipairs(f) do
            local info = debug.getinfo(fn, "S")
            quem[#quem + 1] = i .. "=" .. tostring(info.source) .. ":" .. tostring(info.linedefined)
        end
    end
    rec("step" .. step, "sinal", true, string.format(
        "SENTINEL=%d fieldType=%s len=%s temWhenMapResize=%s mesmoPanel=%s [%s]",
        SENTINEL, type(f), type(f) == "table" and tostring(#f) or "-",
        temHC, tostring(HC().mapPanel == mpw), table.concat(quem, " ")))
    rec("step" .. step, "geom", true, json.encode({
        win = snap.window, mp = mp, h = snap.health, hf = snap.healthFront,
        m = snap.mana, mf = snap.manaFront, isb = snap.imageSizeBroad }))
end

local STEPS = 4

local function esperarPasso(n, t)
    if n > STEPS then
        pcall(function() HC().whenMapResizeChange() end)
        scheduleEvent(function()
            local snap = snapshot()
            shoot("manual_fix")
            checarInvariante(9, snap)
            flush(true)
            scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1000)
        end, 1000)
        return
    end
    if false then
        flush(true)
        scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1000)
        return
    end
    if g_resources.fileExists("/go_" .. n .. ".txt") then
        return scheduleEvent(function()
            local snap = snapshot()
            shoot("step_" .. n)
            checarInvariante(n, snap)
            flush()
            esperarPasso(n + 1, 0)
        end, 2500)
    end
    if t > 180 then
        return fail("step" .. n, "runner nunca sinalizou")
    end
    scheduleEvent(function() esperarPasso(n + 1 - 1, t + 1) end, 1000)
end

SENTINEL = 0

local function fasePre()
    local mp = modules.game_interface.getMapPanel()
    connect(mp, { onGeometryChange = function() SENTINEL = SENTINEL + 1 end })
    PRE = snapshot()
    shoot("pre")
    checarInvariante(0, PRE)
    rec("ready", "ready", true)
    flush()
    esperarPasso(1, 0)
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
            return scheduleEvent(fasePre, 4000)
        end
        if t > 60 then
            return fail("online", "timeout")
        end
        scheduleEvent(function() esperar(t + 1) end, 1000)
    end
    esperar(0)
end

-- vigia do campo onGeometryChange do mapPanel: registra cada TRANSICAO
FIELD_LOG = {}
local lastSig = nil

local function describeField()
    local gi = modules.game_interface
    if not gi or not gi.getMapPanel or not gi.getMapPanel() then
        return "sem-mapPanel"
    end
    local mp = gi.getMapPanel()
    local f = mp.onGeometryChange
    if type(f) ~= "table" then
        return type(f) .. (type(f) == "function" and (":" .. tostring(debug.getinfo(f, "S").source) .. ":" .. debug.getinfo(f, "S").linedefined) or "")
    end
    local parts = {}
    for i, fn in ipairs(f) do
        local info = debug.getinfo(fn, "S")
        local tag = tostring(info.source) .. ":" .. tostring(info.linedefined)
        if HC() and fn == HC().whenMapResizeChange then tag = tag .. "(HC)" end
        parts[#parts + 1] = tag
    end
    return "table{" .. table.concat(parts, ",") .. "}"
end

local function vigiar()
    local ok, sig = pcall(describeField)
    sig = ok and sig or ("erro:" .. tostring(sig))
    if sig ~= lastSig then
        FIELD_LOG[#FIELD_LOG + 1] = string.format("%d: %s", g_clock.millis(), sig)
        lastSig = sig
        rec("vigia", "transicao", true, FIELD_LOG[#FIELD_LOG])
        flush()
    end
    scheduleEvent(vigiar, 100)
end

function init()
    vigiar()
    -- pushFront: roda ANTES de todo mundo no onGameStart; arma um line-hook que
    -- detecta a troca do campo e grava o traceback do culpado
    connect(g_game, { onGameStart = function()
        rec("vigia", "onGameStart", true, tostring(g_clock.millis()))
        local mp = modules.game_interface.getMapPanel()
        if not mp then return end
        local ref = mp.onGeometryChange
        local armed = true
        debug.sethook(function()
            if not armed then return end
            local cur = mp.onGeometryChange
            if cur ~= ref then
                armed = false
                debug.sethook()
                rec("vigia", "CULPADO", true, debug.traceback("campo trocou aqui", 2))
                flush()
            end
        end, "l")
        -- desarma sozinho depois de 5s para nao pesar a sessao inteira
        scheduleEvent(function()
            if armed then armed = false; debug.sethook() end
        end, 5000)
    end }, true)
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
