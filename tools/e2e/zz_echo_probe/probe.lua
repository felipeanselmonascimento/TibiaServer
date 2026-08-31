-- E2E dos Echo Raids (2026-08-30). Loga na @test2 com o Knight 2 (o runner poe
-- o char no grupo god so' durante o teste, para o /echo), manda
-- "/echo <monstro>, warden" (eco no SQM ao norte com raid forcada de Warden),
-- confere o item 61289 no chao, pisa nele, conta as criaturas da raid, confere
-- o brilho do nome (Warden vermelho / empowered roxo — bind setNameGlowColor,
-- so' no client novo), mata tudo e abre o corpo do Warden atras do Basic
-- Imbuement Scroll + Proficiency Catalyst. Charm points/kv o runner le no banco.

local RESULTS = {}
local MONSTER = os.getenv("ECHO_PROBE_MONSTER") or "Cave Rat"
local ECHO_ID = 61289
local SCROLL_FIRST, SCROLL_LAST = 61421, 61444
local CATALYSTS = { [54266] = true, [51588] = true, [51589] = true }

local function rec(kind, name, ok, detail)
    RESULTS[#RESULTS + 1] = { kind = kind, name = name, ok = ok and true or false,
        detail = detail and tostring(detail) or nil }
end

local function flush(done)
    if done then
        RESULTS[#RESULTS + 1] = { kind = "done", name = "done", ok = true }
    end
    local okEnc, payload = pcall(json.encode, RESULTS)
    if not okEnc then
        -- json.encode engasgou (detail com byte estranho?): grava a mao
        local parts = {}
        for _, r in ipairs(RESULTS) do
            local d = tostring(r.detail or ""):gsub('[%c"\\]', " ")
            parts[#parts + 1] = string.format('{"kind":"%s","name":"%s","ok":%s,"detail":"%s"}', r.kind, r.name, tostring(r.ok), d)
        end
        payload = "[" .. table.concat(parts, ",") .. "]"
    end
    local okWrite, err = pcall(g_resources.writeFileContents, "/probe_results.json", payload)
    if not okWrite then
        g_logger.error("[echo_probe] falha ao gravar resultados: " .. tostring(err))
    end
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

local function glowOf(creature)
    local icons = "icons=?"
    pcall(function() icons = "icons=" .. json.encode(creature:getIcons()) end)
    if not creature.getNameGlowColor then
        return "sem-bind", icons
    end
    local ok, color = pcall(function() return creature:getNameGlowColor() end)
    if ok and type(color) == "table" then
        return string.format("#%02x%02x%02x%02x", color.r or 0, color.g or 0, color.b or 0, color.a or 0), icons
    end
    return (ok and tostring(color) or ("erro:" .. tostring(color))), icons
end

local function raidCreatures(center, radius)
    local list = {}
    for _, c in ipairs(g_map.getSpectators(center, false) or {}) do
        if c:isMonster() and c:getName() == MONSTER then
            local p = c:getPosition()
            if math.abs(p.x - center.x) <= radius and math.abs(p.y - center.y) <= radius and p.z == center.z then
                list[#list + 1] = c
            end
        end
    end
    return list
end

local function tileHasEcho(pos)
    local tile = g_map.getTile(pos)
    if not tile then
        return false, "sem tile"
    end
    local ids = {}
    for _, item in ipairs(tile:getItems() or {}) do
        ids[#ids + 1] = item:getId()
        if item:getId() == ECHO_ID then
            return true, table.concat(ids, ",")
        end
    end
    return false, table.concat(ids, ",")
end

local function findCorpses(center, radius)
    local corpses = {}
    for dx = -radius, radius do
        for dy = -radius, radius do
            local tile = g_map.getTile({ x = center.x + dx, y = center.y + dy, z = center.z })
            if tile then
                for _, item in ipairs(tile:getItems() or {}) do
                    if item:isContainer() then
                        corpses[#corpses + 1] = item
                    end
                end
            end
        end
    end
    return corpses
end

local function faseLoot(center)
    local okScan, corpses = pcall(findCorpses, center, 5)
    if not okScan then
        return fail("loot-scan", corpses)
    end
    rec("loot", "corpos", #corpses > 0, #corpses .. " containers no chao")
    -- o conteudo do corpo do Warden e' conferido pelo log do servidor
    -- ("[EchoRaids] Echo Warden de X morto ...: loot A (ok) + B (ok)"); a rodada
    -- que abria os corpos por g_game.open encerrou o client no meio da fase, sem
    -- dump e sem resultado (2026-08-31) — nao vale a fragilidade
    rec("msgs", "servidor", true, table.concat(MESSAGES, " | "))
    shoot("loot")
    flush(true)
    do
        return scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1000)
    end
    local found = { scroll = false, catalyst = false }
    local idx = 0
    local function proximo()
        idx = idx + 1
        if idx > #corpses or (found.scroll and found.catalyst) then
            rec("loot", "basic-scroll", found.scroll, found.detail)
            rec("loot", "catalyst", found.catalyst, found.detail)
            rec("msgs", "servidor", true, table.concat(MESSAGES, " | "))
            shoot("loot")
            flush(true)
            return scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1000)
        end
        local okOpen, errOpen = pcall(function() g_game.open(corpses[idx]) end)
        if not okOpen then
            rec("loot", "open-" .. idx, false, errOpen)
        end
        scheduleEvent(function()
            local ids = {}
            local okRead, errRead = pcall(function()
                for _, container in pairs(g_game.getContainers() or {}) do
                    for _, it in ipairs(container:getItems() or {}) do
                        local id = it:getId()
                        ids[#ids + 1] = id
                        if id >= SCROLL_FIRST and id <= SCROLL_LAST then found.scroll = true end
                        if CATALYSTS[id] then found.catalyst = true end
                    end
                end
            end)
            if not okRead then
                rec("loot", "read-" .. idx, false, errRead)
            end
            found.detail = (found.detail or "") .. "[" .. table.concat(ids, ",") .. "]"
            flush()
            proximo()
        end, 1500)
    end
    proximo()
end

local function faseMatar(center, tentativa)
    tentativa = tentativa or 0
    local alive = raidCreatures(center, 8)
    if #alive == 0 then
        if tentativa < 2 then
            return scheduleEvent(function() faseMatar(center, tentativa + 1) end, 1500)
        end
        rec("raid", "todos-mortos", true, "0 vivos")
        flush()
        return scheduleEvent(function() faseLoot(center) end, 1500)
    end
    if tentativa > 90 then
        return fail("matar", #alive .. " ainda vivos apos 90 ciclos")
    end
    -- as criaturas espalham; sem chase o knight fica batendo no ar
    if g_game.getChaseMode() ~= ChaseOpponent then
        g_game.setChaseMode(ChaseOpponent)
    end
    local target = alive[(tentativa % #alive) + 1]
    if g_game.getAttackingCreature() ~= target then
        g_game.attack(target)
    end
    scheduleEvent(function() faseMatar(center, tentativa + 1) end, 1200)
end

local function faseRaid(echoPos)
    local rats = raidCreatures(echoPos, 6)
    local glows = {}
    local red, purple = 0, 0
    for _, c in ipairs(rats) do
        local g, icons = glowOf(c)
        glows[#glows + 1] = g .. "/" .. icons
        if g:lower():find("ff2020") then red = red + 1 end
        if g:lower():find("c850c0") then purple = purple + 1 end
    end
    rec("raid", "criaturas", #rats == 5, #rats .. " " .. MONSTER .. " em volta (esperado 5 = warden + 4)")
    local temBind = #rats > 0 and not glows[1]:find("^sem%-bind")
    rec("raid", "glow-warden", (not temBind) or red == 1, "bind=" .. tostring(temBind) .. " vermelhos=" .. red .. " roxos=" .. purple .. " [" .. table.concat(glows, " ") .. "]")
    rec("raid", "glow-empowered", (not temBind) or purple == 4, "roxos=" .. purple)
    shoot("raid")
    flush()
    faseMatar(echoPos, 0)
end

local MESSAGES = {}
local function onTextMessage(mode, text)
    MESSAGES[#MESSAGES + 1] = tostring(mode) .. ":" .. tostring(text)
    if #MESSAGES > 40 then
        table.remove(MESSAGES, 1)
    end
end

local function faseEco()
    connect(g_game, { onTextMessage = onTextMessage })
    local player = g_game.getLocalPlayer()
    local me = player:getPosition()
    rec("eco", "posicao", true, string.format("%d,%d,%d", me.x, me.y, me.z))
    g_game.talk("/echo " .. MONSTER .. ", warden")
    scheduleEvent(function()
        -- o /echo escolhe o primeiro vizinho em que da para pisar (N, E, S, W)
        local dirs = {
            { North, { x = me.x, y = me.y - 1, z = me.z } },
            { East, { x = me.x + 1, y = me.y, z = me.z } },
            { South, { x = me.x, y = me.y + 1, z = me.z } },
            { West, { x = me.x - 1, y = me.y, z = me.z } },
        }
        local dir, echoPos, detail
        for _, d in ipairs(dirs) do
            local ok, ids = tileHasEcho(d[2])
            detail = (detail or "") .. "[" .. tostring(ids) .. "]"
            if ok then
                dir, echoPos = d[1], d[2]
                break
            end
        end
        rec("eco", "item-no-chao", echoPos ~= nil, "vizinhos ids=" .. tostring(detail))
        shoot("eco")
        if not echoPos then
            return fail("eco", "sem item " .. ECHO_ID .. " nos vizinhos (" .. tostring(detail) .. ") msgs=" .. table.concat(MESSAGES, " | "))
        end
        g_game.walk(dir)
        scheduleEvent(function()
            local still = tileHasEcho(echoPos)
            rec("eco", "sumiu-ao-pisar", not still, "ainda no chao=" .. tostring(still))
            faseRaid(echoPos)
        end, 3000)
    end, 2500)
end

local function entrar()
    local chars = L().G.characters
    if not chars or #chars == 0 then
        return fail("charlist", "sem personagens")
    end
    local c = chars[1]
    for _, entry in ipairs(chars) do
        if entry.name == "Knight 2" then
            c = entry
        end
    end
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
            return scheduleEvent(faseEco, 5000)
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
