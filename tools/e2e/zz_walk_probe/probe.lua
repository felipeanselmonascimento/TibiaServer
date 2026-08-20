-- E2E do New Walking (OTCv8 predictive walk) — fim-a-fim client+server.
--
-- Loga na @test2, confirma que a feature GameNewWalking esta ligada e que o
-- m_walkMaxSteps subiu, entao dirige um padrao de passos COM VIRADAS pelo caminho
-- real do teclado (modules.game_walking.walk) e mede:
--   - quantos passos foram pedidos vs quantas vezes o player REALMENTE andou (onWalk)
--   - quantos onCancelWalk (desync / tile bloqueado) aconteceram
--   - deslocamento total em tiles (soma dos |delta| entre amostras)
-- Sucesso: feature ligada, walkMaxSteps>=2, o player anda (protocolo 0x45 fim-a-fim)
-- e nao ha enxurrada de cancelWalk (rubber-band).
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_walk_probe.ps1);
-- resultado em /probe_results.json no user-dir.

local RESULTS = {}
local moves = 0
local cancels = 0
local samples = {}

local function rec(kind, name, ok, detail)
    RESULTS[#RESULTS + 1] = {
        kind = kind, name = name,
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

local function fail(name, detail)
    rec("fail", name, false, detail)
    flush(true)
end

local function L()
    return modules.client_login
end

local function pos()
    local p = g_game.getLocalPlayer()
    local q = p and p:getPosition()
    return q and { x = q.x, y = q.y, z = q.z } or nil
end

local function finish()
    flush(true)
    scheduleEvent(function()
        pcall(function() g_game.safeLogout() end)
    end, 1000)
end

-- ===== fase 2: dirige o padrao de walk com viradas =====

local DIRS = { North, East, South, West }

-- padrao heavy em VIRADAS: quadrado ida e volta, cada troca de seta e' uma virada
-- (E S W N repetido) — fica na area aberta do templo e volta perto da origem.
local PATTERN = {
    East, East, South, South, West, West, North, North,
    East, South, West, North, East, South, West, North,
}

local function driveStep(i, startPos)
    if i > #PATTERN then
        -- resumo
        local displacement = 0
        for k = 2, #samples do
            local a, b = samples[k - 1], samples[k]
            displacement = displacement + math.abs(a.x - b.x) + math.abs(a.y - b.y)
        end
        rec("walk", "moves", moves > 0, "onWalk disparou " .. moves .. " vezes (pedidos=" .. #PATTERN .. ")")
        rec("walk", "displacement", displacement > 0, "tiles percorridos=" .. displacement)
        rec("walk", "no-rubberband", cancels <= 4, "onCancelWalk=" .. cancels .. " (>4 = desync/rubber-band)")
        local endP = pos()
        rec("walk", "moved-from-start",
            startPos and endP and (startPos.x ~= endP.x or startPos.y ~= endP.y or moves > 0),
            string.format("start=(%d,%d) end=(%d,%d)",
                startPos.x, startPos.y, endP.x, endP.y))
        finish()
        return
    end

    local dir = PATTERN[i]
    pcall(function()
        -- caminho real do teclado (canWalk -> preWalk -> g_game.walk(dir, preWalked))
        modules.game_walking.walk(dir, 0)
    end)
    samples[#samples + 1] = pos()

    -- cadencia: passo do char 500 e' rapido (~200-300ms); 380ms deixa completar
    scheduleEvent(function() driveStep(i + 1, startPos) end, 380)
end

local function phaseWalk()
    local player = g_game.getLocalPlayer()
    if not player then
        return fail("player", "sem localplayer apos login")
    end

    -- pre-condicoes do New Walking
    local featureOn = g_game.getFeature(GameNewWalking)
    rec("cfg", "feature-newwalking", featureOn, "GameNewWalking(137)=" .. tostring(featureOn))
    local maxSteps = 0
    pcall(function() maxSteps = g_game.getWalkMaxSteps() end)
    rec("cfg", "walk-max-steps", maxSteps >= 2, "getWalkMaxSteps()=" .. maxSteps)

    -- conta movimentos reais e cancelamentos (desync)
    connect(LocalPlayer, {
        onWalk = function() moves = moves + 1 end,
        onCancelWalk = function() cancels = cancels + 1 end,
    })

    local startPos = pos()
    samples[#samples + 1] = startPos
    rec("walk", "start", startPos ~= nil,
        startPos and string.format("(%d,%d,%d)", startPos.x, startPos.y, startPos.z) or "sem pos")

    scheduleEvent(function() driveStep(1, startPos) end, 500)
end

-- ===== fase 1: login @test2 =====

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(phaseWalk, 4000)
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
                worldIp = c.worldIp, worldPort = c.worldPort,
                worldName = c.worldName, worldId = c.worldId,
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
