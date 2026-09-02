-- E2E da Between the Lines Quest (Summer Update 2025). Loga na @test2 com o Knight 2
-- (o runner poe o char no grupo god perto da poca de tinta de Carlin, com Inkwing = 1).
-- Percorre a corrente inteira de mecanicas novas usando os comandos de god
-- (/pos, /i, /setstorage, /kill, /spawn) para pular o que e dialogo de NPC ja existente:
--   Inkwing -> gate da academia -> 3 paginas -> livros das torres -> livro do castelo ->
--   entrar no Book World -> pena/tinta/tocha/flor de fogo -> contador de Lion Hydra ->
--   boat ticket -> Sir Leonard -> cela do familiar (selo + "saving") -> saida ->
--   tesouraria do Kruzak -> quadro do Tropical Desolator -> addons do Illuminator.

local RESULTS = {}
local MESSAGES = {}
local NPC_TALK = {}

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
        local parts = {}
        for _, r in ipairs(RESULTS) do
            local d = tostring(r.detail or ""):gsub('[%c"\\]', " ")
            parts[#parts + 1] = string.format('{"kind":"%s","name":"%s","ok":%s,"detail":"%s"}', r.kind, r.name, tostring(r.ok), d)
        end
        payload = "[" .. table.concat(parts, ",") .. "]"
    end
    pcall(g_resources.writeFileContents, "/probe_results.json", payload)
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
    scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1500)
end

local function L()
    return modules.client_login
end

local function onTextMessage(mode, text)
    MESSAGES[#MESSAGES + 1] = tostring(text)
    if #MESSAGES > 60 then
        table.remove(MESSAGES, 1)
    end
end

local function onTalk(name, level, mode, text, channelId, pos)
    NPC_TALK[#NPC_TALK + 1] = tostring(name) .. ": " .. tostring(text)
    if #NPC_TALK > 30 then
        table.remove(NPC_TALK, 1)
    end
end

local function msgHas(needle)
    for _, m in ipairs(MESSAGES) do
        if m:find(needle, 1, true) then
            return true
        end
    end
    return false
end

local function npcHas(needle)
    for _, m in ipairs(NPC_TALK) do
        if m:find(needle, 1, true) then
            return true
        end
    end
    return false
end

local function clearMsgs()
    MESSAGES = {}
end

local function myPos()
    local p = g_game.getLocalPlayer()
    return p and p:getPosition() or { x = 0, y = 0, z = 0 }
end

local function posStr(p)
    return string.format("%d,%d,%d", p.x, p.y, p.z)
end

local function say(text)
    pcall(function() g_game.talk(text) end)
end

local function tpTo(x, y, z)
    say(string.format("/pos %d, %d, %d", x, y, z))
end

local function setStorage(key, value)
    say(string.format("/setstorage %d, %d", key, value))
end

local function countByName(name)
    local n = 0
    for _, c in ipairs(g_map.getSpectators(myPos(), false) or {}) do
        if c:isMonster() and c:getName():lower() == name:lower() then
            n = n + 1
        end
    end
    return n
end

local function thingAt(x, y, z)
    local tile = g_map.getTile({ x = x, y = y, z = z })
    if not tile then
        return nil
    end
    return tile:getTopUseThing()
end

local function useAt(x, y, z)
    local thing = thingAt(x, y, z)
    if not thing then
        return false, "sem thing em " .. x .. "," .. y .. "," .. z
    end
    return pcall(function() g_game.use(thing) end)
end

local function useItemOn(itemId, x, y, z)
    local thing = thingAt(x, y, z)
    if not thing then
        return false, "sem thing em " .. x .. "," .. y .. "," .. z
    end
    return pcall(function() g_game.useInventoryItemWith(itemId, thing) end)
end

local function dirTo(dx, dy)
    if dx > 0 and dy < 0 then return NorthEast end
    if dx > 0 and dy > 0 then return SouthEast end
    if dx < 0 and dy < 0 then return NorthWest end
    if dx < 0 and dy > 0 then return SouthWest end
    if dx > 0 then return East end
    if dx < 0 then return West end
    if dy < 0 then return North end
    return South
end

local function andarAte(dest, tentativa, depois, ultimo)
    tentativa = tentativa or 0
    local me = myPos()
    if (me.x == dest.x and me.y == dest.y and me.z == dest.z) or me.z ~= dest.z then
        return depois(true)
    end
    if tentativa > 40 then
        return depois(false, "nao chegou: " .. posStr(me))
    end
    local dx, dy = dest.x - me.x, dest.y - me.y
    local dir
    if ultimo and ultimo.x == me.x and ultimo.y == me.y and ultimo.dir then
        local alt = { North, East, South, West, NorthEast, SouthEast, SouthWest, NorthWest }
        dir = alt[(tentativa % #alt) + 1]
    else
        dir = dirTo(dx, dy)
    end
    pcall(function() g_game.walk(dir) end)
    scheduleEvent(function() andarAte(dest, tentativa + 1, depois, { x = me.x, y = me.y, dir = dir }) end, 400)
end

-- storages
local S_PAGES, S_BOOKMARK, S_QUILLMISSION, S_REWARD = 49223, 49225, 49226, 49229

-- ---------------------------------------------------------------------------
local terminar

local function faseAddons()
    clearMsgs()
    say("/i 51656")
    scheduleEvent(function()
        local me = myPos()
        useItemOn(51656, me.x, me.y, me.z)
        scheduleEvent(function()
            if not msgHas("more impressive") then
                useAt(me.x, me.y, me.z) -- mochila cheia: o /i soltou a shell no chao
            end
        end, 1200)
        scheduleEvent(function()
            rec("addons", "shell-addon1", msgHas("more impressive"), table.concat(MESSAGES, " | "))
            clearMsgs()
            say("/i 51657")
            scheduleEvent(function()
                local me2 = myPos()
                useItemOn(51657, me2.x, me2.y, me2.z)
                scheduleEvent(function()
                    if not (msgHas("achievement") or msgHas("more impressive")) then
                        useAt(me2.x, me2.y, me2.z)
                    end
                end, 1200)
                scheduleEvent(function()
                    rec("addons", "horn-addon2", msgHas("achievement") or msgHas("more impressive"), table.concat(MESSAGES, " | "))
                    shoot("addons")
                    terminar()
                end, 3000)
            end, 1200)
        end, 3000)
    end, 1200)
end

local function faseDesolator()
    setStorage(S_REWARD, 1)
    scheduleEvent(function()
        tpTo(32315, 32855, 6)
        scheduleEvent(function()
            clearMsgs()
            local ok, err = useAt(32314, 32855, 6)
            if not ok then
                rec("desolator", "quadro-use", false, err)
                return faseAddons()
            end
            scheduleEvent(function()
                local me = myPos()
                local dentro = me.z == 15 and me.x >= 32840 and me.x <= 32856
                rec("desolator", "entrou-no-quadro", dentro, "pos=" .. posStr(me))
                if not dentro then
                    return faseAddons()
                end
                scheduleEvent(function()
                    local boss = countByName("Tropical Desolator")
                    rec("desolator", "boss-nasceu", boss >= 1, boss .. " Tropical Desolator")
                    shoot("desolator")
                    -- as frutas comecam aos 10 s e somem aos 15 (explosao): amostra 3x
                    local fruta = false
                    local function amostraFruta()
                        for dx = -8, 8 do
                            for dy = -8, 8 do
                                local tile = g_map.getTile({ x = 32847 + dx, y = 31448 + dy, z = 15 })
                                if tile then
                                    for _, it in ipairs(tile:getItems() or {}) do
                                        local id = it:getId()
                                        if id == 3588 or id == 11459 or id == 3587 then
                                            fruta = true
                                        end
                                    end
                                end
                            end
                        end
                    end
                    scheduleEvent(amostraFruta, 12000)
                    scheduleEvent(amostraFruta, 16000)
                    scheduleEvent(amostraFruta, 22000)
                    scheduleEvent(function()
                        rec("desolator", "fruta-no-chao", fruta, "")
                        clearMsgs()
                        say("/kill Tropical Desolator")
                        scheduleEvent(function()
                            rec("desolator", "boss-morto", msgHas("thief is defeated"), table.concat(MESSAGES, " | "))
                            tpTo(32844, 31444, 15)
                            scheduleEvent(function()
                                pcall(function() g_game.walk(West) end)
                                scheduleEvent(function()
                                    local p = myPos()
                                    rec("desolator", "saida-quadro", p.z == 6 and p.x >= 32313 and p.x <= 32317, "pos=" .. posStr(p))
                                    faseAddons()
                                end, 2500)
                            end, 1000)
                        end, 4000)
                    end, 24000)
                end, 4000)
            end, 3000)
        end, 2000)
    end, 800)
end

local function faseTesouraria()
    tpTo(32542, 32585, 10)
    scheduleEvent(function()
        clearMsgs()
        local ok, err = useAt(32543, 32585, 10)
        scheduleEvent(function()
            rec("tesouraria", "figurines", msgHas("familiar figurines"), (err or "") .. " | " .. table.concat(MESSAGES, " | "))
            faseDesolator()
        end, 2500)
    end, 800)
end

local function faseFamiliar()
    -- na camara norte da cela 1, os 5 familiares moram em 32549-53,32621-23
    connect(g_game, { onTalk = onTalk })
    say("hi")
    scheduleEvent(function()
        rec("familiar", "greet", npcHas("I was sure you would be able to save me"), table.concat(NPC_TALK, " | "))
        local seq = { "experience", "plan", "darkness", "saving" }
        local i = 0
        local function proximo()
            i = i + 1
            if i > #seq then
                scheduleEvent(function()
                    rec("familiar", "rescued", msgHas("You have rescued your familiar"), table.concat(NPC_TALK, " | "))
                    shoot("familiar")
                    -- volta pela porta e sai pelo "sol" da cela
                    andarAte({ x = 32549, y = 32624, z = 11 }, 0, function()
                        useItemOn(51440, 32549, 32625, 11)
                    end)
                    scheduleEvent(function()
                        andarAte({ x = 32547, y = 32631, z = 11 }, 0, function()
                            scheduleEvent(function()
                                local p = myPos()
                                rec("familiar", "saida-cela", p.z == 7 and math.abs(p.x - 33185) <= 2, "pos=" .. posStr(p))
                                faseTesouraria()
                            end, 2500)
                        end)
                    end, 1500)
                end, 2500)
                return
            end
            pcall(function() g_game.talkPrivate(MessageModes.NpcTo, "Skullfrost", seq[i]) end)
            scheduleEvent(proximo, 2500)
        end
        proximo()
    end, 3000)
end

local function faseCela()
    local me = myPos()
    local naCela = me.z == 11 and math.abs(me.x - 32550) <= 2 and math.abs(me.y - 32628) <= 2
    rec("cela", "caiu-na-cela", naCela, "pos=" .. posStr(me))
    if not naCela then
        return faseTesouraria()
    end
    say("/i 51440")
    scheduleEvent(function()
        andarAte({ x = 32549, y = 32626, z = 11 }, 0, function()
        clearMsgs()
        local ok, err = useItemOn(51440, 32549, 32625, 11)
        scheduleEvent(function()
            local p = myPos()
            local passou = p.y <= 32623
            rec("cela", "selo-abriu", passou, "pos=" .. posStr(p) .. " msg=" .. table.concat(MESSAGES, " | ") .. (err or ""))
            shoot("cela")
            if not passou then
                return faseTesouraria()
            end
            andarAte({ x = 32551, y = 32622, z = 11 }, 0, function()
                faseFamiliar()
            end)
        end, 2000)
        end)
    end, 1200)
end

local function faseLeonard()
    setStorage(S_PAGES, 5)
    setStorage(S_QUILLMISSION, 2)
    scheduleEvent(function()
        clearMsgs()
        tpTo(32630, 32560, 11)
        scheduleEvent(function()
            local me = myPos()
            local noCamp = me.z == 11 and me.x >= 32572 and me.x <= 32593 and me.y >= 32584 and me.y <= 32605
            rec("leonard", "teleporte-camp", noCamp, "pos=" .. posStr(me))
            if not noCamp then
                return faseTesouraria()
            end
            scheduleEvent(function()
                local boss = countByName("Sir Leonard")
                rec("leonard", "boss-nasceu", boss >= 1, boss .. " Sir Leonard")
                shoot("leonard")
                clearMsgs()
                say("/kill Crusader Guardian")
                scheduleEvent(function()
                    say("/kill Sir Leonard")
                    scheduleEvent(function()
                        rec("leonard", "boss-morto", msgHas("Sir Leonard is defeated"), table.concat(MESSAGES, " | "))
                        -- 20 s depois o encounter joga todo mundo na cela do familiar
                        scheduleEvent(faseCela, 24000)
                    end, 3000)
                end, 1500)
            end, 4000)
        end, 3000)
    end, 800)
end

local function faseBarco()
    say("/i 51377")
    scheduleEvent(function()
        tpTo(32594, 32571, 10)
        scheduleEvent(function()
            clearMsgs()
            local ok, err = useItemOn(51377, 32594, 32570, 10)
            scheduleEvent(function()
                rec("barco", "escreveu-ticket", msgHas("boat ticket"), (err or "") .. " | " .. table.concat(MESSAGES, " | "))
                andarAte({ x = 32594, y = 32568, z = 10 }, 0, function()
                    scheduleEvent(function()
                        local p = myPos()
                        rec("barco", "embarcou", p.z == 11 and math.abs(p.x - 32585) <= 2, "pos=" .. posStr(p))
                        shoot("barco")
                        faseLeonard()
                    end, 2500)
                end)
            end, 2000)
        end, 800)
    end, 1200)
end

local function faseHydra()
    setStorage(S_QUILLMISSION, 1)
    scheduleEvent(function()
        -- spawn real de Lion Hydra do mapa (cap. III)
        tpTo(32589, 32511, 10)
        scheduleEvent(function()
            clearMsgs()
            local n = countByName("Lion Hydra")
            say("/kill Lion Hydra")
            scheduleEvent(function()
                rec("hydra", "contador", msgHas("Lion hydras defeated"), n .. " hydras a vista | " .. table.concat(MESSAGES, " | "))
                faseBarco()
            end, 3000)
        end, 2500)
    end, 800)
end

local function faseFerramentas()
    -- capitulo I: pena (32533,32513), tinta (32518,32526), escrever, flor de fogo (32518,32516)
    tpTo(32533, 32514, 8)
    scheduleEvent(function()
        clearMsgs()
        local ok1, e1 = useAt(32533, 32513, 8)
        scheduleEvent(function()
            rec("ferramentas", "colheu-pena", msgHas("harvest a dip pen"), (e1 or "") .. " | " .. table.concat(MESSAGES, " | "))
            tpTo(32519, 32526, 8)
            scheduleEvent(function()
                clearMsgs()
                local ok2, e2 = useItemOn(51376, 32518, 32526, 8)
                scheduleEvent(function()
                    rec("ferramentas", "molhou-pena", msgHas("dripping with ink"), (e2 or "") .. " | " .. table.concat(MESSAGES, " | "))
                    clearMsgs()
                    local ok3, e3 = useItemOn(51377, 32520, 32526, 8)
                    scheduleEvent(function()
                        rec("ferramentas", "escreveu-tocha", msgHas("one appears"), (e3 or "") .. " | " .. table.concat(MESSAGES, " | "))
                        tpTo(32519, 32517, 8)
                        scheduleEvent(function()
                            local ok4, e4 = useItemOn(51236, 32518, 32516, 8)
                            scheduleEvent(function()
                                local p = myPos()
                                rec("ferramentas", "flor-de-fogo", p.z == 9, "pos=" .. posStr(p) .. (e4 and (" " .. e4) or ""))
                                shoot("ferramentas")
                                faseHydra()
                            end, 2500)
                        end, 800)
                    end, 2000)
                end, 2000)
            end, 800)
        end, 2000)
    end, 800)
end

local function faseEntrarNoLivro()
    say("/i 50975")
    setStorage(S_BOOKMARK, 1)
    scheduleEvent(function()
        tpTo(33185, 31795, 7)
        scheduleEvent(function()
            local ok, err = useAt(33185, 31794, 7)
            scheduleEvent(function()
                local p = myPos()
                rec("livro", "entrou-no-book-world", p.z == 8 and p.x >= 32515 and p.x <= 32525, "pos=" .. posStr(p) .. (err and (" " .. err) or ""))
                shoot("bookworld")
                if p.z ~= 8 then
                    return faseHydra()
                end
                faseFerramentas()
            end, 2500)
        end, 800)
    end, 1200)
end

local function fasePaginaC()
    setStorage(S_PAGES, 4)
    scheduleEvent(function()
        tpTo(33185, 31795, 7)
        scheduleEvent(function()
            local ok, err = useItemOn(50981, 33185, 31794, 7)
            scheduleEvent(function()
                rec("paginas", "pagina-c-devolvida", msgHas("inky claws"), "pos=" .. posStr(myPos()) .. " " .. (err or "") .. " | " .. table.concat(MESSAGES, " | "))
                faseEntrarNoLivro()
            end, 2500)
        end, 1600)
    end, 800)
end

local function faseDevolverAB()
    setStorage(S_PAGES, 2)
    scheduleEvent(function()
        tpTo(33265, 31832, 5)
        scheduleEvent(function()
            clearMsgs()
            local okA, errA = useItemOn(50979, 33265, 31831, 5)
            scheduleEvent(function()
                rec("paginas", "pagina-a-devolvida", msgHas("carefully place"), (errA or "") .. " | " .. table.concat(MESSAGES, " | "))
                tpTo(33269, 31845, 3)
                scheduleEvent(function()
                    local okB, errB = useItemOn(50980, 33269, 31844, 3)
                    scheduleEvent(function()
                        rec("paginas", "pagina-b-devolvida", msgHas("Both academy pages"), "pos=" .. posStr(myPos()) .. " " .. (errB or "") .. " | " .. table.concat(MESSAGES, " | "))
                        fasePaginaC()
                    end, 2500)
                end, 1600)
            end, 2500)
        end, 800)
    end, 800)
end

local function faseColherPaginas()
    setStorage(S_PAGES, 1)
    scheduleEvent(function()
        local spots = {
            { x = 33364, y = 31812, name = "pagina-a" },
            { x = 33382, y = 31835, name = "pagina-b" },
            { x = 33432, y = 31838, name = "pagina-c" },
        }
        local i = 0
        local function proxima()
            i = i + 1
            if i > #spots then
                return faseDevolverAB()
            end
            local s = spots[i]
            tpTo(s.x, s.y - 1, 10)
            scheduleEvent(function()
                clearMsgs()
                local ok, err = useAt(s.x, s.y, 10)
                scheduleEvent(function()
                    rec("paginas", s.name, msgHas("illuminated book page"), (err or "") .. " | " .. table.concat(MESSAGES, " | "))
                    proxima()
                end, 2000)
            end, 800)
        end
        proxima()
    end, 800)
end

local function faseGate()
    -- sem Pages o corredor da academia empurra de volta
    setStorage(S_PAGES, -1)
    scheduleEvent(function()
        tpTo(33265, 31831, 10)
        scheduleEvent(function()
            clearMsgs()
            pcall(function() g_game.walk(East) end)
            scheduleEvent(function()
                local p = myPos()
                rec("gate", "bloqueado-sem-storage", p.x <= 33265 and msgHas("magical seal"), "pos=" .. posStr(p))
                setStorage(S_PAGES, 1)
                scheduleEvent(function()
                    pcall(function() g_game.walk(East) end)
                    scheduleEvent(function()
                        local p2 = myPos()
                        rec("gate", "passa-com-storage", p2.x >= 33266, "pos=" .. posStr(p2))
                        faseColherPaginas()
                    end, 1500)
                end, 800)
            end, 1500)
        end, 800)
    end, 800)
end

local function faseInkwing()
    connect(g_game, { onTextMessage = onTextMessage })
    andarAte({ x = 32530, y = 31781, z = 9 }, 0, function(chegou, det)
        scheduleEvent(function()
            local n = countByName("Inkwing")
            rec("inkwing", "nasceu-na-poca", n >= 1, n .. " Inkwing " .. (det or "") .. " pos=" .. posStr(myPos()))
            shoot("inkwing")
            clearMsgs()
            say("/kill Inkwing")
            scheduleEvent(function()
                rec("inkwing", "morto-avanca", msgHas("Report back to Phillip"), table.concat(MESSAGES, " | "))
                faseGate()
            end, 3000)
        end, 2500)
    end)
end

terminar = function()
    rec("msgs", "servidor", true, table.concat(MESSAGES, " | "))
    flush(true)
    scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1500)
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
            return scheduleEvent(faseInkwing, 5000)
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
