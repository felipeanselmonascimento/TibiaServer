-- E2E: velocidade MONTADO vs DESMONTADO (investigacao "perco velocidade montado").
--
-- Loga o Sorcerer 2 da @test2 (mount 23 dado por storage no DB), mede:
--   - getSpeed()/getStepDuration(true) antes e depois de montar
--   - cadencia REAL (ms por tile, via onPositionChange) andando 4s desmontado
--     e 4s montado, no mesmo trecho de rua (W ida, E volta)
-- Resultado em /probe_results.json no user-dir (run_mount_probe.ps1).

local RESULTS = {}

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

local function finish()
    flush(true)
    scheduleEvent(function()
        pcall(function() g_game.safeLogout() end)
    end, 1000)
end

local function stepDur(p)
    local ok, v = pcall(function() return p:getStepDuration(true) end)
    if ok and v then return v end
    ok, v = pcall(function() return p:getStepDuration(true, 0) end)
    if ok and v then return v end
    return -1
end

local function snapshot(label)
    local p = g_game.getLocalPlayer()
    local o = p:getOutfit()
    local mounted = (o and o.mount) or 0
    local dur = stepDur(p)
    rec("state", label, true, string.format(
        "speed=%d baseSpeed=%d stepDuration=%d mount=%d",
        p:getSpeed(), p:getBaseSpeed(), dur, mounted))
    return { speed = p:getSpeed(), dur = dur, mount = mounted }
end

-- autoWalk (server-paced) ate um destino dx tiles a partir da pos atual,
-- gravando o timestamp de cada mudanca real de posicao
local stepTimes = nil
local function driveLeg(dx, durMs, onDone)
    stepTimes = {}
    local p = g_game.getLocalPlayer()
    local q = p:getPosition()
    local dest = { x = q.x + dx, y = q.y, z = q.z }
    pcall(function() p:autoWalk(dest) end)
    scheduleEvent(function()
        local times = stepTimes
        stepTimes = nil
        local deltas = {}
        for i = 2, #times do deltas[#deltas + 1] = times[i] - times[i - 1] end
        local avg = 0
        for _, d in ipairs(deltas) do avg = avg + d end
        if #deltas > 0 then avg = avg / #deltas end
        onDone(#times, avg, deltas)
    end, durMs)
end

local function fmtDeltas(deltas)
    local s = {}
    for _, d in ipairs(deltas) do s[#s + 1] = tostring(math.floor(d)) end
    return table.concat(s, ",")
end

-- walk MANUAL (mesmo caminho do teclado): shuttle W/E alternando a direcao a
-- cada tap (direcao repetida sem tecla fisica cai no gate key-released-stop)
local wdbgTags = {}
local function driveManual(durMs, onDone)
    stepTimes = {}
    wdbgTags = {}
    pcall(function()
        modules.game_walking._WDBG = function(tag, dir, ticks)
            if #wdbgTags < 40 then
                wdbgTags[#wdbgTags + 1] = tostring(tag) .. ":" .. tostring(dir)
            end
        end
    end)
    local deadline = g_clock.millis() + durMs
    local function pump()
        if g_clock.millis() >= deadline then
            local times = stepTimes
            stepTimes = nil
            local deltas = {}
            for i = 2, #times do deltas[#deltas + 1] = times[i] - times[i - 1] end
            local avg = 0
            for _, d in ipairs(deltas) do avg = avg + d end
            if #deltas > 0 then avg = avg / #deltas end
            onDone(#times, avg, deltas)
            return
        end
        -- direcao pela paridade dos passos JA dados: spam da mesma direcao ate o
        -- passo sair (taps repetidos em voo sao ignorados), troca quando anda
        local dir = (#stepTimes % 2 == 0) and West or East
        pcall(function() modules.game_walking.walk(dir, 0) end)
        scheduleEvent(pump, 60)
    end
    pump()
end

local function phaseMount()
    -- o login pode vir montado (storage currentmount) -- garante desmontado
    pcall(function() g_game.mount(false) end)
    scheduleEvent(function()
        local before = snapshot("before-mount")
        rec("mount", "starts-dismounted", before.mount == 0, "outfit.mount=" .. before.mount)

        -- perna 1: desmontado, 6 tiles para W (autoWalk, server-paced)
        driveLeg(-6, 5000, function(steps1, avg1, deltas1)
            rec("walk", "unmounted-leg", steps1 >= 3,
                string.format("steps=%d avgMsPerTile=%.0f [%s]", steps1, avg1, fmtDeltas(deltas1)))

            -- monta (exhaust de 3s do toggle anterior ja venceu)
            pcall(function() g_game.mount(true) end)
            scheduleEvent(function()
                local after = snapshot("after-mount")
                rec("mount", "is-mounted", after.mount ~= 0, "outfit.mount=" .. after.mount)
                rec("mount", "speed-went-up", after.speed > before.speed,
                    string.format("speed %d -> %d", before.speed, after.speed))
                rec("mount", "stepduration-went-down", after.dur <= before.dur,
                    string.format("stepDuration %d -> %d", before.dur, after.dur))

                -- perna 2: montado, 6 tiles para E (volta pelo mesmo trecho)
                driveLeg(6, 5000, function(steps2, avg2, deltas2)
                    rec("walk", "mounted-leg", steps2 >= 3,
                        string.format("steps=%d avgMsPerTile=%.0f [%s]", steps2, avg2, fmtDeltas(deltas2)))
                    rec("verdict", "autowalk-mounted-not-slower", avg2 <= avg1 * 1.05,
                        string.format("desmontado=%.0fms/tile montado=%.0fms/tile", avg1, avg2))

                    -- fase manual: shuttle W/E pelo caminho do teclado, MONTADO
                    pcall(function() modules.game_walking.walk(North, 0) end)
                    scheduleEvent(function()
                        driveManual(5000, function(m1, mavg1, mdel1)
                            rec("walk", "manual-mounted", m1 >= 3,
                                string.format("steps=%d avgMs=%.0f [%s]", m1, mavg1, fmtDeltas(mdel1)))
                            rec("dbg", "wdbg-mounted", true, table.concat(wdbgTags, " "))

                            -- desmonta e repete o shuttle DESMONTADO
                            pcall(function() g_game.mount(false) end)
                            scheduleEvent(function()
                                pcall(function() modules.game_walking.walk(South, 0) end)
                                scheduleEvent(function()
                                    driveManual(5000, function(m2, mavg2, mdel2)
                                        rec("walk", "manual-unmounted", m2 >= 3,
                                            string.format("steps=%d avgMs=%.0f [%s]", m2, mavg2, fmtDeltas(mdel2)))
                                        rec("dbg", "wdbg-unmounted", true, table.concat(wdbgTags, " "))
                                        rec("verdict", "manual-mounted-not-slower", mavg1 <= mavg2 * 1.05,
                                            string.format("montado=%.0fms desmontado=%.0fms", mavg1, mavg2))
                                        finish()
                                    end)
                                end, 500)
                            end, 3500)
                        end)
                    end, 500)
                end)
            end, 2500)
        end)
    end, 3500)
end

local function phaseSetup()
    local player = g_game.getLocalPlayer()
    if not player then
        return fail("player", "sem localplayer apos login")
    end

    local q = player:getPosition()
    rec("login", "pos", true, string.format("(%d,%d,%d)", q.x, q.y, q.z))

    connect(LocalPlayer, {
        onPositionChange = function()
            if stepTimes then stepTimes[#stepTimes + 1] = g_clock.millis() end
        end,
    })

    -- espera o exhaust de toggle (3s do login) e o mapa assentar
    scheduleEvent(phaseMount, 3500)
end

-- ===== login @test2 / Sorcerer 2 =====

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(phaseSetup, 4000)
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
        local c = nil
        for _, ch in ipairs(chars) do
            if ch.name == "Sorcerer 2" then c = ch break end
        end
        if not c then
            return fail("characters", "Sorcerer 2 nao esta na charlist")
        end
        rec("login", "characters", true, c.name)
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
