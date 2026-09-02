-- E2E do "Modify" do Weapon Proficiency (SU2026). Loga na @test2 com o Knight 2
-- (runner: templo de Thais = PZ, grupo god, fire sword 3280 na mao, kv de
-- proficiency zerado) e valida a corrente inteira contra o server novo:
-- gate de nivel 3 -> modify 250 dust -> re-roll (repaga 250) -> gate de mastery
-- na 2a celula -> mastery + modify 1000 -> restore -> gate de dust. O estado
-- chega pelo rabo novo do 0xC4 (5o argumento de onWeaponProficiency).

local RESULTS = {}
local MESSAGES = {}
local WEAPON = 3280 -- fire sword
local LAST_MODS = nil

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

local function fail(name, detail)
    rec("fail", name, false, detail)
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

local LAST_EXP = -1
local function onWP(itemId, exp, perks, category, mods)
    if itemId == WEAPON then
        LAST_MODS = mods or {}
        LAST_EXP = exp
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

local function clearMsgs()
    MESSAGES = {}
end

local function say(text)
    pcall(function() g_game.talk(text) end)
end

local function modCount()
    return LAST_MODS and #LAST_MODS or -1
end

local function requestWindow(next, delayMs)
    LAST_MODS = nil
    pcall(function() g_game.sendWeaponProficiencyAction(0, WEAPON) end)
    scheduleEvent(next, delayMs or 1500)
end

local function terminar()
    rec("msgs", "servidor", true, table.concat(MESSAGES, " | "))
    flush(true)
    scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1500)
end

-- fase G: sem dust, modify barra. Depois do restore ainda ha UMA modificacao
-- ativa (celula 1,0), entao modificar outra celula e a SEGUNDA concorrente:
-- o custo cobrado e 1000.
local function faseSemDust()
    clearMsgs()
    say("/removedusts Knight 2, 100000")
    scheduleEvent(function()
        pcall(function() g_game.sendWeaponProficiencyModify(WEAPON, 0, 0, false) end)
        scheduleEvent(function()
            rec("dust", "sem-dust-barra", msgHas("You need 1000 dust"), "")
            terminar()
        end, 2000)
    end, 1500)
end

-- fase F: restore da 1a celula
local function faseRestore()
    clearMsgs()
    pcall(function() g_game.sendWeaponProficiencyModify(WEAPON, 0, 0, true) end)
    scheduleEvent(function()
        rec("restore", "fala-restaurado", msgHas("restored to its original state"), "")
        requestWindow(function()
            rec("restore", "mods-1", modCount() == 1, modCount() .. " mods (esperado 1)")
            flush()
            faseSemDust()
        end)
    end, 2000)
end

-- fase E: mastery + 2a celula (1000 dust)
local function faseSegunda()
    clearMsgs()
    say("/proficiency 200000000")
    scheduleEvent(function()
        pcall(function() g_game.sendWeaponProficiencyModify(WEAPON, 1, 0, false) end)
        scheduleEvent(function()
            rec("segunda", "fala-1000-dust", msgHas("modified for 1000 dust"), "")
            requestWindow(function()
                rec("segunda", "mods-2", modCount() == 2, modCount() .. " mods (esperado 2)")
                flush()
                faseRestore()
            end)
        end, 2000)
    end, 2000)
end

-- fase D: 2a celula sem mastery barra
local function faseGateMastery()
    clearMsgs()
    pcall(function() g_game.sendWeaponProficiencyModify(WEAPON, 1, 0, false) end)
    scheduleEvent(function()
        rec("gate", "mastery-barra", msgHas("must be mastered"), "")
        flush()
        faseSegunda()
    end, 2000)
end

-- fase C: re-roll da mesma celula repaga 250
local function faseReroll()
    clearMsgs()
    pcall(function() g_game.sendWeaponProficiencyModify(WEAPON, 0, 0, false) end)
    scheduleEvent(function()
        rec("reroll", "fala-250-de-novo", msgHas("modified for 250 dust"), "")
        requestWindow(function()
            rec("reroll", "mods-continua-1", modCount() == 1, modCount() .. " mods")
            flush()
            faseGateMastery()
        end)
    end, 2000)
end

-- fase B: nivel 3 + primeiro modify (250)
local function faseModify()
    clearMsgs()
    say("/proficiency 1000000")
    scheduleEvent(function()
        pcall(function() g_game.sendWeaponProficiencyModify(WEAPON, 0, 0, false) end)
        scheduleEvent(function()
            rec("modify", "fala-250-dust", msgHas("modified for 250 dust"), "")
            requestWindow(function()
                rec("modify", "mods-1", modCount() == 1, modCount() .. " mods (esperado 1)")
                rec("modify", "mod-aponta-origem", LAST_MODS and LAST_MODS[1] and #LAST_MODS[1] == 5, LAST_MODS and LAST_MODS[1] and table.concat(LAST_MODS[1], ",") or "sem entrada")
                flush()
                faseReroll()
            end)
        end, 2000)
    end, 2000)
end

-- fase A: nivel baixo barra
local function faseGateNivel()
    clearMsgs()
    say("/proficiency 10")
    scheduleEvent(function()
        pcall(function() g_game.sendWeaponProficiencyAction(0, WEAPON) end)
        scheduleEvent(function()
        pcall(function() g_game.sendWeaponProficiencyModify(WEAPON, 0, 0, false) end)
        scheduleEvent(function()
            rec("gate", "nivel-3-barra", msgHas("at least at proficiency level 3"), "exp=" .. tostring(LAST_EXP) .. " | " .. table.concat(MESSAGES, " | "))
            flush()
            faseModify()
        end, 2000)
        end, 1500)
    end, 2000)
end

local function comecar()
    connect(g_game, { onTextMessage = onTextMessage, onWeaponProficiency = onWP })
    local lp = g_game.getLocalPlayer()
    rec("inicio", "pz", lp and lp:isInProtectionZone() or false, "")
    -- estado inicial: 0 mods no 0xC4
    requestWindow(function()
        rec("inicio", "mods-0", modCount() == 0, modCount() .. " mods (esperado 0)")
        flush()
        faseGateNivel()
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
