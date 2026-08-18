-- E2E do Soul/Cap do inventario.
--
-- Valida (1) o shim tokformat do rubinot_compat (bind C++ deles: "%.0fk" de
-- v/1000, lido do rubinot_dx.exe), (2) o capLabel preenchido no caminho normal
-- (@test2, cap < 100k) e no caminho GM (onFreeCapacityChange com o maxu32/100
-- que o Canary manda para quem tem cap infinita -- era o que estourava
-- "attempt to call global 'tokformat'" e deixava o Cap: vazio), e (3) tira
-- screenshot do inventario para conferir a centralizacao vertical do valor
-- na caixinha do soulcap.png (text-offset 6/7 -> 3).
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_soulcap_probe.ps1);
-- resultado em /probe_results.json no user-dir.

local RESULTS = {}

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

local function finish()
    flush(true)
    scheduleEvent(function()
        pcall(function() g_game.safeLogout() end)
    end, 1000)
end

-- ===== fase 2: os testes =====

local function phaseTests()
    local inv = modules.game_inventory
    local player = g_game.getLocalPlayer()

    -- 1. o shim em si
    rec("tokformat", "existe", type(tokformat) == "function", type(tokformat))
    if type(tokformat) == "function" then
        local ok, got = pcall(tokformat, 254321)
        rec("tokformat", "254321", ok and got == "254k", tostring(got))
        ok, got = pcall(tokformat, 42949672.95)          -- maxu32/100: o free cap de GM
        rec("tokformat", "gm-cap", ok and got == "42950k", tostring(got))
        ok, got = pcall(tokformat, 100001)
        rec("tokformat", "arredonda", ok and got == "100k", tostring(got))
    end

    -- 2. widgets do inventario
    local capLabel = inv and inv.capLabel
    local soulLabel = inv and inv.soulLabel
    if not capLabel or not soulLabel then
        return fail("widgets", "capLabel/soulLabel nao encontrados no modulo")
    end

    -- caminho normal: o refresh do login ja deve ter preenchido
    local capText = capLabel.label and capLabel.label:getText() or ""
    local soulText = soulLabel:getText() or ""
    local freeCap = math.floor(player:getFreeCapacity())
    rec("caminho-normal", "cap-preenchido", capText ~= "", string.format(
        "capLabel='%s' (freeCap=%d)", capText, freeCap))
    rec("caminho-normal", "soul-preenchido", soulText ~= "", string.format(
        "soulLabel='%s' (soul=%d)", soulText, player:getSoul()))
    shoot("inventario_normal")

    -- 3. caminho GM: o valor que o Canary manda para cap infinita
    local ok, err = pcall(inv.onFreeCapacityChange, player, 42949672.95)
    rec("caminho-gm", "sem-excecao", ok, err)
    if ok then
        local got = capLabel.label:getText()
        rec("caminho-gm", "texto", got == "42950k", string.format("capLabel='%s'", got))
    end
    pcall(inv.onSoulChange, player, 58)
    shoot("inventario_gm")

    -- 4. volta ao estado real
    pcall(inv.refresh)

    finish()
end

-- ===== fase 1: login @test2 =====

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(phaseTests, 4000)
        return
    end
    if tries > 60 then
        return fail("online", "timeout esperando entrar em jogo")
    end
    scheduleEvent(function() waitOnline(tries + 1) end, 1000)
end

local function waitCharacters(tries)
    local chars = L().G.characters
    if chars and #chars > 0 then
        rec("login", "characters", true, chars[1].name)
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
            return fail("doLoginNeutral", err)
        end
        waitOnline(0)
        return
    end
    if tries > 30 then
        return fail("characters", "timeout esperando charlist")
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
        rec("login", "doLogin", ok, err)
        flush()
        if not ok then
            return fail("doLogin", err)
        end
        waitCharacters(0)
    end, 8000)
end
