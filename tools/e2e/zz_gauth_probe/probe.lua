-- E2E probe do login social (gauth) e do authType=session.
-- Fase 1: login com senha (@test2) — prova que o sessionKey aleatorio do
--         login-server autentica no game server (authType=session).
-- Fase 2: EnterGame.onGoogleClick() com o gauth em modo dev fake (@test3) —
--         prova o fluxo browser/polling/token/login inteiro do client.
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (ver run_gauth_probe.ps1);
-- resultado em /probe_results.json no user-dir.

local RESULTS = {}
local LOGLINES = {}

local function rec(kind, name, ok, detail)
    RESULTS[#RESULTS + 1] = {
        kind = kind,
        name = name,
        ok = ok and true or false,
        detail = detail and tostring(detail) or nil
    }
end

local function flush(done)
    if done then
        RESULTS[#RESULTS + 1] = { kind = "done", name = "done", ok = true }
    end
    pcall(function()
        g_resources.writeFileContents("/probe_results.json", json.encode(RESULTS))
        g_resources.writeFileContents("/probe_log.txt", table.concat(LOGLINES, "\n"))
    end)
end

-- NAO usar g_logger.setOnLog aqui: a closure e' coletada pelo GC e cada linha
-- de log vira "expired lua function" -> que loga outro erro -> loop infinito
-- (18M de linhas em 4 min na rodada de 2026-08-17).

local function L()
    return modules.client_login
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

-- ===== fase 2: google =====

local function waitOnlineGoogle(tries)
    if g_game.isOnline() then
        rec("google", "online", true, "em jogo via token google (conta " .. tostring(L().G.account) .. ")")
        shoot("google_online")
        flush(true)
        return
    end
    if tries > 60 then
        return fail("google-online", "timeout esperando entrar em jogo")
    end
    scheduleEvent(function() waitOnlineGoogle(tries + 1) end, 1000)
end

local function waitGoogleCharacters(tries)
    local chars = L().G.characters
    if chars and #chars > 0 and L().G.account == "@test3" then
        rec("google", "characters", true, chars[1].name .. " (gtoken=" .. tostring(L().G.gtoken ~= "" and L().G.gtoken ~= nil) .. ")")
        local c = chars[1]
        local ok, err = pcall(function()
            L().CharacterList.doLoginNeutral(c.vocation or 0, {
                worldIp = c.worldIp,
                worldPort = c.worldPort,
                worldName = c.worldName,
                worldId = c.worldId,
                characterName = c.name
            })
        end)
        if not ok then
            return fail("google-doLoginNeutral", err)
        end
        waitOnlineGoogle(0)
        return
    end
    if tries > 45 then
        return fail("google-characters", "timeout no polling do gauth (browser abriu?)")
    end
    scheduleEvent(function() waitGoogleCharacters(tries + 1) end, 1000)
end

local function phaseGoogle()
    -- limpa o estado da fase 1 para nao confundir a espera
    L().G.characters = nil
    L().G.account = ""
    -- diagnostico: o que o client enxerga de serverinfo/googleLogin, e o HTTP
    -- do client alcanca o gauth?
    local si = L().getSelectedServerInfo and L().getSelectedServerInfo() or nil
    rec("diag", "serverInfo", si ~= nil, si and (tostring(si.name) .. " googleLogin=" .. tostring(si.googleLogin)) or "nil")
    pcall(function()
        HTTP.getJSON("http://127.0.0.1:8093/healthz", function(data, err2)
            rec("diag", "http-gauth-healthz", err2 == nil or err2 == "", err2 or (data and json.encode(data)))
            flush()
        end)
    end)
    -- o openUrl abre mesmo o navegador nesta maquina? (ShellExecute agendado
    -- +50ms; o retorno true aqui so diz que foi agendado)
    local okUrl, retUrl = pcall(function()
        return g_platform.openUrl("http://127.0.0.1:8093/healthz?probe=openurl")
    end)
    rec("diag", "openUrl", okUrl, tostring(retUrl))
    flush()
    local ok, err = pcall(function()
        L().CharacterList.exitLagLoaded = true
        L().EnterGame.onGoogleClick()
    end)
    rec("google", "onGoogleClick", ok, err)
    flush()
    if not ok then
        return fail("google-click", err)
    end
    waitGoogleCharacters(0)
end

-- ===== fase 1: senha normal em modo session =====

local function waitOffline(tries)
    if not g_game.isOnline() then
        rec("password", "logout", true)
        scheduleEvent(phaseGoogle, 3000)
        return
    end
    if tries > 20 then
        return fail("logout", "timeout no logout")
    end
    scheduleEvent(function() waitOffline(tries + 1) end, 1000)
end

local function waitOnlinePassword(tries)
    if g_game.isOnline() then
        rec("password", "online", true, "em jogo com sessionKey aleatorio (authType=session)")
        shoot("password_online")
        flush()
        scheduleEvent(function()
            g_game.safeLogout()
            waitOffline(0)
        end, 3000)
        return
    end
    if tries > 60 then
        return fail("password-online", "timeout esperando entrar em jogo")
    end
    scheduleEvent(function() waitOnlinePassword(tries + 1) end, 1000)
end

local function waitCharacters(tries)
    local chars = L().G.characters
    if chars and #chars > 0 then
        rec("password", "characters", true, chars[1].name)
        local c = chars[1]
        local ok, err = pcall(function()
            L().CharacterList.doLoginNeutral(c.vocation or 0, {
                worldIp = c.worldIp,
                worldPort = c.worldPort,
                worldName = c.worldName,
                worldId = c.worldId,
                characterName = c.name
            })
        end)
        if not ok then
            return fail("password-doLoginNeutral", err)
        end
        waitOnlinePassword(0)
        return
    end
    if tries > 30 then
        return fail("password-characters", "timeout esperando charlist")
    end
    scheduleEvent(function() waitCharacters(tries + 1) end, 1000)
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
        rec("password", "doLogin", ok, err)
        flush()
        if not ok then
            return fail("password-doLogin", err)
        end
        waitCharacters(0)
    end, 8000)
end

function terminate()
end
