-- E2E probe das abas Bosstiary e Boss Slots da Cyclopedia.
-- Valida a ponte do rubinot_compat_cyclopedia: openBosstiaryWindow ->
-- requestBosstiaryInfo (0xAE) e onParseSendBosstiary -> onBosstiaryWindowData,
-- depois openBosstiarySlots -> requestBossSlootInfo (0xAF) e
-- onParseBosstiarySlots -> onBosstiarySlotsData.
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (ver run_bosstiary_probe.ps1);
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

local function C()
    return modules.game_cyclopedia
end

-- ===== fase 4: encerrar =====

local function finish()
    flush(true)
    scheduleEvent(function()
        g_game.safeLogout()
    end, 1000)
end

-- ===== fase 3: aba Boss Slots =====

local function waitSlots(tries)
    local points = g_ui.getRootWidget():recursiveGetChildById("bossPointsText")
    local txt = points and points:getText() or ""

    -- o widget nasce com "0/0"; o pacote real sempre traz um proximo bonus > 0
    if txt:match("^%d+/[1-9]%d*$") then
        local slot3 = g_ui.getRootWidget():recursiveGetChildById("slot3")
        local boosted = slot3 and slot3:getText() or "?"
        rec("bossslots", "abriu-com-dados", true,
            string.format("pontos=%s, slot3=%s", txt, boosted))
        shoot("boss_slots")
        finish()
        return
    end
    if tries > 15 then
        return fail("slots-sem-dados", "bossPointsText=" .. txt .. " (0x62 nao chegou? ponte quebrada?)")
    end
    scheduleEvent(function() waitSlots(tries + 1) end, 1000)
end

local function phaseSlots()
    local ok, err = pcall(function()
        C().BosstiarySlot.onSideButtonRedirect()
    end)
    if not ok then
        return fail("slots-abrir", err)
    end
    scheduleEvent(function() waitSlots(0) end, 2000)
end

-- ===== fase 2: aba Bosstiary =====

local function waitBosses(tries)
    local panel = g_ui.getRootWidget():recursiveGetChildById("bosstiaryMonsterPanel")
    local count = panel and panel:getChildCount() or 0

    if count > 0 then
        local pageW = g_ui.getRootWidget():recursiveGetChildById("pageCount")
        local first = panel:getChildByIndex(1)
        rec("bosstiary", "abriu-com-dados", true,
            string.format("%d bosses na pagina %s, 1o: %s", count,
                pageW and pageW:getText() or "?", first and first:getText() or "?"))
        shoot("bosstiary_list")
        phaseSlots()
        return
    end
    if tries > 15 then
        return fail("bosstiary-sem-dados", "painel vazio (0x73 nao chegou? ponte quebrada?)")
    end
    scheduleEvent(function() waitBosses(tries + 1) end, 1000)
end

local function phaseBosstiary()
    if not C() then
        return fail("modulo", "game_cyclopedia nao carregado")
    end

    -- captura warnings/erros da sessao (o otclient.log e' compartilhado com o
    -- client do Felipe e fica inutilizavel)
    g_logger.setOnLog(function(level, msg)
        -- so' erros, e fora o ruido conhecido (textura do anniversary-daily)
        if level >= 4 and not msg:find("anniversary") then
            rec("log", "level" .. level, false, msg)
            flush()
        end
    end)

    -- diagnostico: o 0x61 chegou com os valores reais? (so' dispara com o
    -- binario pos-rebuild; antes dele o parse descartava o pacote)
    local origBase = g_game.onParseBosstiaryData
    g_game.onParseBosstiaryData = function(kills, points)
        local flat = {}
        for _, cat in ipairs(kills or {}) do
            flat[#flat + 1] = table.concat(cat, "/")
        end
        rec("diag", "0x61", true, string.format("kills=%s pontos(cat1)=%s",
            table.concat(flat, " "), points and points[1] and table.concat(points[1], "/") or "?"))
        flush()
        return origBase(kills, points)
    end

    -- diagnostico: o pedido saiu?
    local origReq = g_game.requestBosstiaryInfo
    g_game.requestBosstiaryInfo = function(...)
        rec("diag", "0xAE-enviado", true)
        flush()
        return origReq(...)
    end

    -- diagnostico: intercepta o 0x73 para ver o que chega e o que casa com o
    -- catalogo de racas do staticdata
    local orig = g_game.onParseSendBosstiary
    g_game.onParseSendBosstiary = function(bosses)
        local list = g_things.getMonsterList()
        local listSize = 0
        for _ in pairs(list) do
            listSize = listSize + 1
        end

        local hits, sample = 0, {}
        for _, boss in ipairs(bosses or {}) do
            if list[boss.raceId] then
                hits = hits + 1
            end
            if #sample < 5 then
                sample[#sample + 1] = string.format("%d(cat %d, %s)", boss.raceId,
                    boss.category, list[boss.raceId] and list[boss.raceId][1] or "SEM RACA")
            end
        end

        rec("diag", "0x73", true, string.format("%d bosses, %d com raca no staticdata (catalogo=%d): %s",
            #(bosses or {}), hits, listSize, table.concat(sample, ", ")))
        flush()

        orig(bosses)
    end

    local ok, err = pcall(function()
        C().Bosstiary.onSideButtonRedirect()
    end)
    rec("bosstiary", "abrir", ok, err)
    flush()
    if not ok then
        return fail("bosstiary-abrir", err)
    end
    waitBosses(0)
end

-- ===== fase 1: login @test2 =====

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(phaseBosstiary, 3000)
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
            L().EnterGame.doLogin(os.getenv("PROBE_ACCOUNT") or "@test2", "test")
        end)
        rec("login", "doLogin", ok, err)
        flush()
        if not ok then
            return fail("doLogin", err)
        end
        waitCharacters(0)
    end, 8000)
end

function terminate()
end
