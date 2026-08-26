-- E2E do relato 2026-08-27: "Ctrl+F nao preenche a tela".
-- Fase A: alterna fullscreen pelo MESMO caminho do keybind (Lua direto) e mede.
-- Fase B: o runner manda Ctrl+F de verdade (SendInput) e o probe so' observa.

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

local function estado(tag)
    local d = g_window.getDisplaySize()
    rec(tag, "estado", true, string.format(
        "fullscreen=%s maximized=%s win=%dx%d display=%dx%d",
        tostring(g_window.isFullscreen()), tostring(g_window.isMaximized()),
        g_window.getWidth(), g_window.getHeight(), d.width, d.height))
end

KEYSPY = {}

local function armarEspiao()
    connect(rootWidget, { onKeyDown = function(w, keyCode, keyText)
        KEYSPY[#KEYSPY + 1] = string.format("%d:code=%s mods=%s", g_clock.millis(),
            tostring(keyCode), tostring(g_keyboard.getModifiers and g_keyboard.getModifiers() or "?"))
    end })
end

local function dumpCombos(tag)
    local combos = rootWidget.boundKeyDownCombos
    if type(combos) ~= "table" then
        rec(tag, "combos", true, "boundKeyDownCombos=" .. type(combos))
        return
    end
    local comF, total = {}, 0
    for k, v in pairs(combos) do
        total = total + 1
        if tostring(k):lower():find("f") then
            local vt = type(v)
            local extra = ""
            if vt == "function" then
                local i = debug.getinfo(v, "S")
                extra = i.source .. ":" .. i.linedefined
            elseif vt == "table" then
                extra = "#" .. #v
            end
            comF[#comF + 1] = tostring(k) .. "(" .. vt .. (extra ~= "" and ":" .. extra or "") .. ")"
        end
    end
    rec(tag, "combos", true, string.format("total=%d comF=[%s]", total, table.concat(comF, " ")))
    -- o handler registrado para Ctrl+F, se existir, chamado na mao
    local h = combos["Ctrl+F"]
    if h then
        local ok, err = pcall(function()
            if type(h) == "table" then
                for _, fn in ipairs(h) do fn() end
            else
                h()
            end
        end)
        rec(tag, "handler-manual", ok, ok and ("fs depois=" .. tostring(g_window.isFullscreen())) or tostring(err))
    else
        rec(tag, "handler-manual", true, "sem handler Ctrl+F na tabela")
    end
end

-- fase B: runner mandou Ctrl+F de verdade; ver se o estado virou
local function faseB(esperado, tentativa)
    if g_window.isFullscreen() == esperado or tentativa > 8 then
        estado("ctrlF-real")
        shoot("ctrlF_real")
        rec("ctrlF-real", "virou-fullscreen", g_window.isFullscreen() == esperado,
            "esperado=" .. tostring(esperado) .. " obtido=" .. tostring(g_window.isFullscreen()))
        dumpCombos("diagnostico")
        rec("diagnostico", "keyspy", true, "eventos=" .. #KEYSPY .. " [" .. table.concat(KEYSPY, " | ") .. "]")
        flush(true)
        scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1500)
        return
    end
    scheduleEvent(function() faseB(esperado, tentativa + 1) end, 500)
end

local function esperarRunner()
    if g_resources.fileExists("/go_ctrlf.txt") then
        -- o runner acabou de mandar Ctrl+F; estado atual deve estar invertido
        return faseB(not FS_ANTES_DO_CTRLF, 0)
    end
    scheduleEvent(esperarRunner, 500)
end

-- fase A: replicar exatamente o handler do keybind "Toggle Fullscreen"
local function faseA()
    estado("boot")
    shoot("antes")

    -- liga
    local alvo = not g_window.isFullscreen()
    g_window.setBorderless(false)
    g_window.setFullscreen(alvo)
    scheduleEvent(function()
        estado("apos-toggle1")
        shoot("toggle1")
        rec("toggle1", "estado-virou", g_window.isFullscreen() == alvo,
            "alvo=" .. tostring(alvo) .. " obtido=" .. tostring(g_window.isFullscreen()))

        -- desliga de volta
        local alvo2 = not g_window.isFullscreen()
        g_window.setBorderless(false)
        g_window.setFullscreen(alvo2)
        scheduleEvent(function()
            estado("apos-toggle2")
            shoot("toggle2")
            rec("toggle2", "estado-virou", g_window.isFullscreen() == alvo2,
                "alvo=" .. tostring(alvo2) .. " obtido=" .. tostring(g_window.isFullscreen()))
            -- termina em MODO JANELA (o cenario do relato: janela -> Ctrl+F deveria encher)
            if g_window.isFullscreen() then
                g_window.setBorderless(false)
                g_window.setFullscreen(false)
            end
            scheduleEvent(function()
                armarEspiao()
                FS_ANTES_DO_CTRLF = g_window.isFullscreen()
                rec("pronto-pro-ctrlf", "ready", true, "fs=" .. tostring(FS_ANTES_DO_CTRLF))
                flush()
                esperarRunner()
            end, 1500)
        end, 2000)
    end, 2000)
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
            return scheduleEvent(faseA, 4000)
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
