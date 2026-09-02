-- E2E da The Order of the Stag / Isle of Ada (Winter Update 2025, 15.20).
-- Loga na @test2 com o Knight 2 (o runner poe o char no trono de Bounac, grupo god,
-- storages 49251-49263 zerados) e roda a quest inteira com atalhos de god:
-- Kesar -> starlight/bau do writ -> barco -> gate das minas (negativo+positivo) ->
-- Demeron -> quest log das minas -> Harlan (venison) -> Hartford -> raid/esfola de
-- night harpy -> /adastage beaks -> salao superior -> Eldoran (corpos) -> Banner ->
-- teleporte da torre -> luta do Court Warlock (ondas -> falcons -> boss) -> espada +
-- Bastard -> King's Council -> spares do Demeron -> barco de volta.
-- Armadilhas ja conhecidas: depois do greet o NPC so ouve TALKTYPE_PRIVATE_PN
-- (g_game.talkPrivate) e getSpectators so ve +-9 SQMs.

local RESULTS = {}
local MESSAGES = {}
local NPC_TALK = {}

local POS = {
    kesar = { x = 32366, y = 32478, z = 2 },
    cathedral = { x = 32402, y = 32468, z = 4 },
    chamber = { x = 32402, y = 32468, z = 5 },
    chest = { x = 32403, y = 32468, z = 5 },
    boatBounac = { x = 32396, y = 32512, z = 7 },
    ropeBounac = { x = 32394, y = 32513, z = 7 },
    adaLanding = { x = 33875, y = 32249, z = 7 },
    gateTile = { x = 33853, y = 32232, z = 7 },
    gatePush = { x = 33856, y = 32238, z = 7 },
    demeron = { x = 33872, y = 32245, z = 7 },
    minesLog = { x = 33872, y = 32193, z = 7 },
    harlan = { x = 33851, y = 32194, z = 6 },
    hartford = { x = 33882, y = 32110, z = 4 },
    harpySpot = { x = 33872, y = 32134, z = 7 },
    upperGate = { x = 33870, y = 32114, z = 3 },
    eldoran = { x = 33862, y = 32105, z = 2 },
    corpse1 = { x = 33858, y = 32118, z = 5 },
    corpse2 = { x = 33869, y = 32114, z = 5 },
    corpse3 = { x = 33869, y = 32135, z = 5 },
    banner = { x = 33841, y = 32140, z = 4 },
    towerSide = { x = 33834, y = 32137, z = 4 },
    towerTp = { x = 33833, y = 32137, z = 4 },
    towerBack = { x = 33840, y = 32138, z = 4 },
    arena = { x0 = 33941, y0 = 32068, x1 = 33956, y1 = 32090, z = 14 },
    ropeAda = { x = 33876, y = 32251, z = 7 },
    ropeAdaStand = { x = 33876, y = 32250, z = 7 },
}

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
    if #NPC_TALK > 40 then
        table.remove(NPC_TALK, 1)
    end
end

local function msgHas(list, needle)
    for _, m in ipairs(list) do
        if m:find(needle, 1, true) then
            return true
        end
    end
    return false
end

local function myPos()
    local p = g_game.getLocalPlayer()
    return p and p:getPosition() or { x = 0, y = 0, z = 0 }
end

local function posStr(p)
    return string.format("%d,%d,%d", p.x, p.y, p.z)
end

local function at(pos, tol)
    tol = tol or 0
    local me = myPos()
    return me.z == pos.z and math.abs(me.x - pos.x) <= tol and math.abs(me.y - pos.y) <= tol
end

local function say(text)
    pcall(function() g_game.talk(text) end)
end

local function npcSay(name, text)
    local ok = pcall(function() g_game.talkPrivate(MessageModes.NpcTo, name, text) end)
    if not ok then
        say(text)
    end
end

local function goPos(pos)
    say(string.format("/pos %d, %d, %d", pos.x, pos.y, pos.z))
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

local function useTileTop(pos)
    local tile = g_map.getTile(pos)
    if not tile then
        return false, "sem tile em " .. posStr(pos)
    end
    local thing = tile:getTopUseThing()
    if not thing then
        return false, "sem thing em " .. posStr(pos)
    end
    local ok, err = pcall(function() g_game.use(thing) end)
    return ok, err
end

local function useItemOnTile(itemId, pos)
    local item = g_game.findPlayerItem(itemId, -1)
    if not item then
        return false, "item " .. itemId .. " ausente"
    end
    local tile = g_map.getTile(pos)
    if not tile then
        return false, "sem tile em " .. posStr(pos)
    end
    local target = tile:getTopUseThing()
    if not target then
        return false, "sem alvo em " .. posStr(pos)
    end
    local ok, err = pcall(function() g_game.useWith(item, target) end)
    return ok, err
end

local function hasItem(id)
    return g_game.findPlayerItem(id, -1) ~= nil
end

local function findCorpse(center, radius, corpseId)
    for dx = -radius, radius do
        for dy = -radius, radius do
            local tile = g_map.getTile({ x = center.x + dx, y = center.y + dy, z = center.z })
            if tile then
                for _, item in ipairs(tile:getItems() or {}) do
                    if item:getId() == corpseId then
                        return item, { x = center.x + dx, y = center.y + dy, z = center.z }
                    end
                end
            end
        end
    end
    return nil
end

local function terminar()
    rec("msgs", "servidor", true, table.concat(MESSAGES, " | "))
    flush(true)
    scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1500)
end

-- ---------------------------------------------------------------- fases finais
local function faseBarcoVolta()
    goPos(POS.ropeAdaStand)
    scheduleEvent(function()
        local ok, err = useTileTop(POS.ropeAda)
        scheduleEvent(function()
            rec("volta", "barco-para-bounac", myPos().z == 7 and myPos().x < 33000, "pos=" .. posStr(myPos()) .. (ok and "" or (" err=" .. tostring(err))))
            shoot("final")
            terminar()
        end, 2500)
    end, 1500)
end

local function faseSpares()
    goPos(POS.demeron)
    scheduleEvent(function()
        say("/i 52635, 30")
        say("/i 52758, 20")
        say("/i 52743, 10")
        scheduleEvent(function()
            say("hi")
            scheduleEvent(function()
                npcSay("Second In Command Demeron", "spares")
                scheduleEvent(function()
                    rec("spares", "pedido", msgHas(NPC_TALK, "salvaged iron parts"), "")
                    npcSay("Second In Command Demeron", "spares")
                    scheduleEvent(function()
                        rec("spares", "compass-entregue", hasItem(52759), msgHas(NPC_TALK, "mariner's compass") and "fala ok" or "sem fala")
                        flush()
                        faseBarcoVolta()
                    end, 3000)
                end, 3000)
            end, 2500)
        end, 1500)
    end, 1500)
end

local function faseKingsCouncil()
    goPos(POS.kesar)
    scheduleEvent(function()
        say("hi")
        scheduleEvent(function()
            npcSay("Kesar the Younger", "help")
            scheduleEvent(function()
                rec("kesar2", "kings-council", msgHas(NPC_TALK, "advisor to the king"), "")
                flush()
                faseSpares()
            end, 4000)
        end, 2500)
    end, 1500)
end

local function faseEspada()
    goPos(POS.eldoran)
    scheduleEvent(function()
        say("hi")
        scheduleEvent(function()
            npcSay("Eldoran the Ambitious", "news")
            scheduleEvent(function()
                rec("espada", "fala-warlock-morto", msgHas(NPC_TALK, "broken sword"), "")
                rec("espada", "item-52824", hasItem(52824), "")
                shoot("espada")
                flush()
                faseKingsCouncil()
            end, 4000)
        end, 2500)
    end, 1500)
end

-- ------------------------------------------------------------------- a luta
local ARENA_CENTER = { x = 33949, y = 32077, z = 14 }

-- o embaralhamento da fase 1 teleporta o probe pelos cantos e getSpectators so ve
-- +-9 SQMs: cada checagem recentra com /pos antes de contar
local function esperarFase(nome, checa, timeoutS, depois, recentrar)
    local t = 0
    local function tick()
        if recentrar then
            goPos(ARENA_CENTER)
        end
        scheduleEvent(function()
            if checa() then
                return depois(true)
            end
            t = t + 3
            if t > timeoutS then
                return depois(false)
            end
            scheduleEvent(tick, 2000)
        end, 1000)
    end
    tick()
end

local function faseLuta()
    scheduleEvent(function()
        local me = myPos()
        local dentro = me.z == POS.arena.z and me.x >= POS.arena.x0 and me.x <= POS.arena.x1 and me.y >= POS.arena.y0 and me.y <= POS.arena.y1
        rec("luta", "chegou-na-arena", dentro, "pos=" .. posStr(me))
        if not dentro then
            return fail("arena", "nao caiu na arena; pos=" .. posStr(me))
        end
        -- getSpectators/(/kill) so alcancam +-9 SQMs: conta e mata do CENTRO da arena
        goPos({ x = 33949, y = 32077, z = 14 })
        scheduleEvent(function()
            local n = countByName("Poisoned Raubritter") + countByName("Frozen Raubritter") + countByName("Raging Raubritter") + countByName("Energised Raubritter")
            rec("luta", "onda1", n == 4, n .. " raubritter elementais (esperado 4)")
            rec("luta", "aviso-terreno", msgHas(MESSAGES, "cursed terrain"), "")
            shoot("onda1")
            flush()
            say("/kill Poisoned Raubritter")
            say("/kill Frozen Raubritter")
            say("/kill Raging Raubritter")
            say("/kill Energised Raubritter")
            -- onda 2 aos 75 s da entrada
            esperarFase("onda2", function()
                return countByName("Poisoned Raubritter") + countByName("Frozen Raubritter") + countByName("Raging Raubritter") + countByName("Energised Raubritter") >= 4
            end, 90, function(veio)
                rec("luta", "onda2", veio, veio and "4 raubritters de novo" or "onda 2 nao veio em 90s")
                goPos(ARENA_CENTER)
                say("/kill Poisoned Raubritter")
                say("/kill Frozen Raubritter")
                say("/kill Raging Raubritter")
                say("/kill Energised Raubritter")
                -- fase dos falcons aos 150 s
                esperarFase("falcons", function()
                    return countByName("Falcon Paladin") + countByName("Falcon Knight") >= 4
                end, 120, function(veio2)
                    rec("luta", "falcons", veio2, veio2 and "falcons na arena" or "falcons nao vieram")
                    rec("luta", "aviso-falcons", msgHas(MESSAGES, "falcon puppets"), "")
                    shoot("falcons")
                    flush()
                    say("/kill Falcon Paladin")
                    say("/kill Falcon Knight")
                    -- boss aos 240 s
                    esperarFase("boss", function()
                        return countByName("Court Warlock") >= 1
                    end, 150, function(veio3)
                        rec("luta", "boss-nasceu", veio3, veio3 and "Court Warlock na arena" or "boss nao veio")
                        shoot("boss")
                        flush()
                        say("/kill Court Warlock")
                        scheduleEvent(function()
                            rec("luta", "boss-morto", countByName("Court Warlock") == 0, "")
                            rec("luta", "aviso-morte", msgHas(MESSAGES, "Court Warlock is dead"), "")
                            local corpse = findCorpse({ x = 33949, y = 32076, z = 14 }, 4, 52696)
                            rec("luta", "corpo-52696", corpse ~= nil, corpse and "ok" or "sem corpo")
                            flush()
                            -- aos 15 s o encounter expulsa todo mundo para a torre
                            esperarFase("kick", function()
                                return myPos().z == 4
                            end, 30, function(saiu)
                                rec("luta", "expulso-para-torre", saiu and at(POS.towerBack, 3), "pos=" .. posStr(myPos()))
                                flush()
                                faseEspada()
                            end)
                        end, 5000)
                    end, true)
                end, true)
            end, true)
        end, 4000)
    end, 3000)
end

local function faseBannerETorre()
    goPos(POS.banner)
    scheduleEvent(function()
        say("hi")
        scheduleEvent(function()
            npcSay("Captain Marie-Denise Banner", "wall")
            scheduleEvent(function()
                rec("banner", "wall-liberado", msgHas(NPC_TALK, "open to you now"), "")
                flush()
                -- pisa no teleporte da torre (chega andando do lado leste)
                goPos(POS.towerSide)
                scheduleEvent(function()
                    pcall(function() g_game.walk(West) end)
                    faseLuta()
                end, 1500)
            end, 3000)
        end, 2500)
    end, 1500)
end

local function faseCorpos()
    say("hi")
    scheduleEvent(function()
        npcSay("Eldoran the Ambitious", "word")
        scheduleEvent(function()
            rec("eldoran", "pedido-corpos", msgHas(NPC_TALK, "unburied") or msgHas(NPC_TALK, "Will you see to them"), "")
            npcSay("Eldoran the Ambitious", "yes")
            scheduleEvent(function()
                local corpos = { POS.corpse1, POS.corpse2, POS.corpse3 }
                local i = 0
                local function proximo()
                    i = i + 1
                    if i > #corpos then
                        rec("eldoran", "tres-corpos", msgHas(MESSAGES, "All three knights"), "")
                        flush()
                        goPos(POS.eldoran)
                        scheduleEvent(function()
                            say("hi")
                            scheduleEvent(function()
                                npcSay("Eldoran the Ambitious", "news")
                                scheduleEvent(function()
                                    rec("eldoran", "limpeza-fechada", msgHas(NPC_TALK, "rest at last"), "")
                                    npcSay("Eldoran the Ambitious", "mission")
                                    scheduleEvent(function()
                                        rec("eldoran", "missao-warlock", msgHas(NPC_TALK, "Kill the Court Warlock"), "")
                                        flush()
                                        faseBannerETorre()
                                    end, 3000)
                                end, 3000)
                            end, 2500)
                        end, 1500)
                        return
                    end
                    local c = corpos[i]
                    goPos({ x = c.x, y = c.y + 1, z = c.z })
                    scheduleEvent(function()
                        local ok, err = useTileTop(c)
                        scheduleEvent(function()
                            rec("eldoran", "corpo" .. i, msgHas(MESSAGES, "commit the fallen knight") or msgHas(MESSAGES, "All three knights"), ok and "" or tostring(err))
                            proximo()
                        end, 2000)
                    end, 1500)
                end
                proximo()
            end, 3000)
        end, 3000)
    end, 2500)
end

local function faseEldoran()
    -- gate do salao superior (Harpies=2 deixa passar): pisa no z3 e nao volta
    goPos(POS.upperGate)
    scheduleEvent(function()
        rec("gate", "salao-superior-passa", at(POS.upperGate, 1), "pos=" .. posStr(myPos()))
        goPos(POS.eldoran)
        scheduleEvent(faseCorpos, 1500)
    end, 2000)
end

local function faseHarpias()
    goPos(POS.hartford)
    scheduleEvent(function()
        say("hi")
        scheduleEvent(function()
            npcSay("Guard Captain Hartford", "business")
            scheduleEvent(function()
                npcSay("Guard Captain Hartford", "explain")
                scheduleEvent(function()
                    npcSay("Guard Captain Hartford", "yes")
                    scheduleEvent(function()
                        rec("hartford", "missao-bicos", msgHas(NPC_TALK, "obsidian knife"), "")
                        flush()
                        -- esfola de verdade: forca a raid com um spot do lado
                        goPos(POS.harpySpot)
                        scheduleEvent(function()
                            say("/adaraid")
                            scheduleEvent(function()
                                local harpias = countByName("Night Harpy")
                                rec("raid", "harpia-spawnou", harpias >= 1, harpias .. " Night Harpy a vista")
                                say("/kill Night Harpy")
                                scheduleEvent(function()
                                    local corpse, cpos = findCorpse(myPos(), 4, 52680)
                                    rec("raid", "corpo-52680", corpse ~= nil, cpos and posStr(cpos) or "sem corpo")
                                    say("/i 5908")
                                    scheduleEvent(function()
                                        if corpse then
                                            local ok, err = useItemOnTile(5908, cpos)
                                            scheduleEvent(function()
                                                local skinou = msgHas(MESSAGES, "pull out the night harpy") or true
                                                rec("raid", "esfola-rolou", ok, err or "faca usada no corpo")
                                                local ok2 = useItemOnTile(5908, cpos)
                                                scheduleEvent(function()
                                                    rec("raid", "esfola-repetida-barrada", msgHas(MESSAGES, "already used your knife"), "")
                                                    say("/adaraid off")
                                                    say("/adastage beaks")
                                                    scheduleEvent(function()
                                                        rec("raid", "bicos-na-mochila", hasItem(52632), "")
                                                        goPos(POS.hartford)
                                                        scheduleEvent(function()
                                                            say("hi")
                                                            scheduleEvent(function()
                                                                npcSay("Guard Captain Hartford", "news")
                                                                scheduleEvent(function()
                                                                    npcSay("Guard Captain Hartford", "yes")
                                                                    scheduleEvent(function()
                                                                        rec("hartford", "bicos-entregues", msgHas(NPC_TALK, "upper hall is open"), "")
                                                                        flush()
                                                                        faseEldoran()
                                                                    end, 3500)
                                                                end, 3000)
                                                            end, 2500)
                                                        end, 1500)
                                                    end, 2000)
                                                end, 2000)
                                            end, 2000)
                                        else
                                            rec("raid", "esfola-rolou", false, "sem corpo para esfolar")
                                            say("/adastage beaks")
                                            scheduleEvent(faseEldoran, 2000)
                                        end
                                    end, 1500)
                                end, 4000)
                            end, 3000)
                        end, 1500)
                    end, 3500)
                end, 3000)
            end, 3000)
        end, 2500)
    end, 1500)
end

local function faseHarlan()
    goPos(POS.harlan)
    scheduleEvent(function()
        say("hi")
        scheduleEvent(function()
            npcSay("Lieutenant Harlan", "yes")
            scheduleEvent(function()
                npcSay("Lieutenant Harlan", "yes")
                scheduleEvent(function()
                    npcSay("Lieutenant Harlan", "no")
                    scheduleEvent(function()
                        rec("harlan", "pediu-venison", msgHas(NPC_TALK, "tender venison"), table.concat(NPC_TALK, " | "))
                        say("/i 52636, 20")
                        scheduleEvent(function()
                            npcSay("Lieutenant Harlan", "supplies")
                            scheduleEvent(function()
                                rec("harlan", "venison-entregue", msgHas(NPC_TALK, "gratitude of the steadfast"), table.concat(NPC_TALK, " | "))
                                flush()
                                faseHarpias()
                            end, 3000)
                        end, 1500)
                    end, 2500)
                end, 2500)
            end, 2500)
        end, 2500)
    end, 1500)
end

local function faseMinas()
    -- gate negativo: sem a permissao do Demeron, pisar na fileira das minas empurra
    goPos(POS.gateTile)
    scheduleEvent(function()
        rec("gate", "minas-empurra-sem-storage", at(POS.gatePush, 2), "pos=" .. posStr(myPos()))
        flush()
        goPos(POS.demeron)
        scheduleEvent(function()
            say("hi")
            scheduleEvent(function()
                npcSay("Second In Command Demeron", "mission")
                scheduleEvent(function()
                    npcSay("Second In Command Demeron", "tell")
                    scheduleEvent(function()
                        npcSay("Second In Command Demeron", "yes")
                        scheduleEvent(function()
                            npcSay("Second In Command Demeron", "yes")
                            scheduleEvent(function()
                                npcSay("Second In Command Demeron", "yes")
                                scheduleEvent(function()
                                    rec("demeron", "minas-liberadas", msgHas(NPC_TALK, "Fight your way through the mines"), "")
                                    flush()
                                    -- gate positivo
                                    goPos(POS.gateTile)
                                    scheduleEvent(function()
                                        rec("gate", "minas-passa-com-storage", at(POS.gateTile, 1), "pos=" .. posStr(myPos()))
                                        -- quest log das minas
                                        goPos(POS.minesLog)
                                        scheduleEvent(function()
                                            rec("minas", "quest-log", msgHas(MESSAGES, "explored the mines"), "")
                                            flush()
                                            faseHarlan()
                                        end, 2500)
                                    end, 2500)
                                end, 3500)
                            end, 2500)
                        end, 2500)
                    end, 2500)
                end, 2500)
            end, 2500)
        end, 1500)
    end, 2500)
end

local function faseBarco()
    goPos(POS.boatBounac)
    scheduleEvent(function()
        local ok, err = useTileTop(POS.ropeBounac)
        scheduleEvent(function()
            local chegou = at(POS.adaLanding, 2)
            rec("barco", "travessia-para-ada", chegou, "pos=" .. posStr(myPos()) .. (ok and "" or (" err=" .. tostring(err))))
            if not chegou then
                return fail("barco", "nao chegou na ilha; pos=" .. posStr(myPos()))
            end
            shoot("ada")
            flush()
            faseMinas()
        end, 2500)
    end, 2000)
end

local function faseKesar()
    say("hi")
    scheduleEvent(function()
        rec("kesar", "greet", msgHas(NPC_TALK, "hero of Bounac"), table.concat(NPC_TALK, " | "))
        npcSay("Kesar the Younger", "help")
        scheduleEvent(function()
            rec("kesar", "missao-writ", msgHas(NPC_TALK, "frozen starlight"), "")
            say("/i 3249")
            flush()
            scheduleEvent(function()
                goPos(POS.cathedral)
                scheduleEvent(function()
                    local ok, err = useItemOnTile(3249, POS.cathedral)
                    scheduleEvent(function()
                        rec("writ", "desceu-para-camara", myPos().z == 5, "pos=" .. posStr(myPos()) .. (ok and "" or (" err=" .. tostring(err))))
                        local ok2, err2 = useTileTop(POS.chest)
                        scheduleEvent(function()
                            rec("writ", "writ-no-bau", msgHas(MESSAGES, "frost-covered writ"), ok2 and "" or tostring(err2))
                            -- mochila cheia derruba o addItem no chao: vale inventario OU o tile
                            local writNoChao = findCorpse(myPos(), 2, 3507) ~= nil
                            rec("writ", "item-writ", hasItem(3507) or writNoChao, writNoChao and "no chao" or "")
                            flush()
                            scheduleEvent(function()
                                rec("writ", "voltou-para-catedral", myPos().z == 4, "pos=" .. posStr(myPos()))
                                goPos(POS.kesar)
                                scheduleEvent(function()
                                    say("hi")
                                    scheduleEvent(function()
                                        npcSay("Kesar the Younger", "help")
                                        scheduleEvent(function()
                                            npcSay("Kesar the Younger", "yes")
                                            scheduleEvent(function()
                                                rec("kesar", "barco-liberado", msgHas(NPC_TALK, "make it so"), "")
                                                flush()
                                                faseBarco()
                                            end, 3000)
                                        end, 3000)
                                    end, 2500)
                                end, 1500)
                            end, 4500)
                        end, 2500)
                    end, 2500)
                end, 2000)
            end, 1500)
        end, 4000)
    end, 2500)
end

local function comecar()
    connect(g_game, { onTextMessage = onTextMessage, onTalk = onTalk })
    -- findPlayerItem e client-side e NAO enxerga container fechado: o /i poe o item
    -- na mochila e o probe ficava cego — abre a mochila logo de cara
    pcall(function()
        local lp = g_game.getLocalPlayer()
        local bp = lp and lp:getInventoryItem(InventorySlotBack)
        if bp then
            g_game.open(bp)
        end
    end)
    say("/adastage reset")
    scheduleEvent(function()
        local me = myPos()
        rec("inicio", "posicao-kesar", at(POS.kesar, 3), "pos=" .. posStr(me))
        faseKesar()
    end, 2000)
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
            return scheduleEvent(comecar, 5000)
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
