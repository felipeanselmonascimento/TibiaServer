-- E2E probe da janela de Highscores.
-- Valida a ponte g_game.highscore/onHighscores do rubinot_compat: abre a
-- janela (que dispara o pedido), espera as linhas chegarem do servidor,
-- troca a categoria para Magic Level via Submit e clica Show Own Rank.
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (ver run_highscores_probe.ps1);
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

local function win()
    return g_ui.getRootWidget():recursiveGetChildById("highscoresWindow")
end

-- linhas preenchidas da lista (as de enchimento ficam com rank vazio)
local function filledRows()
    local w = win()
    local list = w and w:recursiveGetChildById("highscoreList")
    if not list then
        return {}
    end

    local rows = {}
    for _, row in ipairs(list:getChildren()) do
        local rank = row:getChildById("rank")
        local txt = rank and rank:getText() or ""
        if txt ~= "" then
            local function t(id)
                local c = row:getChildById(id)
                return c and c:getText() or "?"
            end
            rows[#rows + 1] = {
                rank = txt,
                name = t("name"),
                vocation = t("vocation"),
                world = t("gameworld"),
                level = t("level"),
                points = t("points")
            }
        end
    end
    return rows
end

local function comboText(id)
    local ok, txt = pcall(function()
        local w = win():recursiveGetChildById(id)
        return w and w:getCurrentOption().text or "?"
    end)
    return ok and txt or "?"
end

local function rowLine(r)
    return string.format("#%s %s (%s, %s, lvl %s, %s pts)", r.rank, r.name, r.vocation, r.world, r.level, r.points)
end

-- ===== fase 4: Show Own Rank =====

local function checkOwnRank(tries)
    local rows = filledRows()
    local me = g_game.getLocalPlayer() and g_game.getLocalPlayer():getName() or "?"
    local found = nil
    for _, r in ipairs(rows) do
        if r.name == me then
            found = r
        end
    end

    if found then
        local pageW = win():recursiveGetChildById("page")
        rec("highscores", "own-rank", true, string.format("%d linhas, pagina %s, %s", #rows, pageW and pageW:getText() or "?", rowLine(found)))
        shoot("own_rank")
        flush(true)
        scheduleEvent(function()
            g_game.safeLogout()
        end, 1000)
        return
    end

    if tries > 8 then
        rec("highscores", "own-rank", false, string.format("%d linhas e %s nao apareceu", #rows, me))
        shoot("own_rank_fail")
        flush(true)
        return
    end
    scheduleEvent(function() checkOwnRank(tries + 1) end, 1000)
end

local function phaseOwnRank()
    local ok, err = pcall(function()
        win():recursiveGetChildById("showOwnRank").onClick()
    end)
    if not ok then
        return fail("own-rank-click", err)
    end
    scheduleEvent(function() checkOwnRank(0) end, 3000)
end

-- ===== fase 3: trocar categoria e Submit =====

local function checkCategory(beforeFirst, tries)
    local rows = filledRows()
    -- a lista de Magic Level tem pontos != da de Experience; basta a primeira
    -- linha ter mudado (ou continuar preenchida com a categoria certa no combo)
    if #rows > 0 and (rowLine(rows[1]) ~= beforeFirst or tries > 5) then
        local okCat = comboText("categorybox") == "Magic Level"
        rec("highscores", "categoria-magic-level", okCat and #rows > 0,
            string.format("%d linhas, combo=%s, 1a: %s", #rows, comboText("categorybox"), rowLine(rows[1])))
        shoot("category_magic")
        phaseOwnRank()
        return
    end
    if tries > 10 then
        return fail("categoria", "lista nao atualizou apos Submit")
    end
    scheduleEvent(function() checkCategory(beforeFirst, tries + 1) end, 1000)
end

local function phaseCategory()
    local rows = filledRows()
    local beforeFirst = #rows > 0 and rowLine(rows[1]) or ""
    local ok, err = pcall(function()
        win():recursiveGetChildById("categorybox"):setCurrentOption("Magic Level")
        win():recursiveGetChildById("submit").onClick()
    end)
    if not ok then
        return fail("categoria-submit", err)
    end
    scheduleEvent(function() checkCategory(beforeFirst, 0) end, 2000)
end

-- ===== fase 2: abrir a janela e esperar os dados =====

local function waitRows(tries)
    local rows = filledRows()
    if #rows > 0 then
        local pageW = win():recursiveGetChildById("page")
        local lastW = win():recursiveGetChildById("lastUpdate")
        rec("highscores", "abriu-com-dados", true,
            string.format("%d linhas, pagina %s, world=%s, cat=%s, voc=%s, %s | 1a: %s",
                #rows, pageW and pageW:getText() or "?", comboText("gameworldbox"),
                comboText("categorybox"), comboText("vocationbox"),
                lastW and lastW:getText() or "?", rowLine(rows[1])))
        shoot("highscores_open")
        phaseCategory()
        return
    end
    if tries > 20 then
        return fail("sem-dados", "janela aberta mas nenhuma linha chegou (ponte quebrada?)")
    end
    scheduleEvent(function() waitRows(tries + 1) end, 1000)
end

local function phaseOpen()
    if not modules.game_highscores then
        return fail("modulo", "game_highscores nao carregado")
    end
    local ok, err = pcall(function()
        modules.game_highscores.show()
    end)
    rec("highscores", "show", ok, err)
    flush()
    if not ok then
        return fail("show", err)
    end
    waitRows(0)
end

-- ===== fase 1: login @test2 =====

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(phaseOpen, 3000)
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

function terminate()
end
