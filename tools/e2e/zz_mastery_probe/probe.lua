-- Sanidade do WeaponProficiency::onWeaponMastered (Summer Update 2025):
-- loga na @test2 (god), cria e equipa uma sword (3264), estoura a proficiency com
-- /proficiency e confere o achievement "The First of Many" na mensagem. O titulo
-- Armorer e silencioso (kv) — o runner confere no banco depois do save.

local RESULTS = {}
local MESSAGES = {}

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
        payload = "[]"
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

local function msgHas(needle)
    for _, m in ipairs(MESSAGES) do
        if m:find(needle, 1, true) then
            return true
        end
    end
    return false
end

local function rodar()
    connect(g_game, { onTextMessage = onTextMessage })
    g_game.talk("/i 3264")
    scheduleEvent(function()
        pcall(function() g_game.equipItemId(3264, 0) end)
        scheduleEvent(function()
            MESSAGES = {}
            g_game.talk("/proficiency 2000000000")
            scheduleEvent(function()
                rec("mastery", "xp-aplicada", msgHas("weapon experience"), table.concat(MESSAGES, " | "))
                rec("mastery", "first-of-many", msgHas("The First of Many"), table.concat(MESSAGES, " | "))
                -- forca o save para o kv do titulo ir ao banco
                g_game.talk("/save")
                scheduleEvent(function()
                    flush(true)
                    pcall(function() g_game.safeLogout() end)
                end, 2500)
            end, 3000)
        end, 1500)
    end, 1500)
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
            return scheduleEvent(rodar, 5000)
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
