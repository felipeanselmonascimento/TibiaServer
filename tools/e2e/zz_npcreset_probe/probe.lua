-- Diagnostico do "conversa zerada depois do yes" (promocao do King Tibianus).
-- Reproduz com a Anna, cujo "no" da passage e' StdModule.say com reset=true --
-- o MESMO desfecho do promotePlayer sem dinheiro: say atrasado + resetNpc.
--
-- Registra, com timestamp, cada 0x1C (open/close), cada onTalk e o estado da
-- janela (visivel + linhas do console) a cada 400 ms, para provar quem fecha e
-- quem reabre a janela.

local CHAR_NAME = "Sorcerer Noob 2"

local RESULTS = {}

local function rec(kind, name, ok, detail)
    RESULTS[#RESULTS + 1] = {
        kind = kind,
        name = name,
        ok = ok and true or false,
        detail = detail and tostring(detail) or nil,
        ms = g_clock.millis()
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

-- ===== fase 2: reproducao =====

local win

local function consoleState()
    local console = win and win:recursiveGetChildById('npcConsole')
    if not console then
        return "sem console"
    end
    local lines = {}
    for _, child in ipairs(console:getChildren()) do
        lines[#lines + 1] = child:getText()
    end
    return "linhas=" .. #lines .. " [" .. table.concat(lines, " | ") .. "]"
end

local function verdict()
    -- sucesso = a janela CONTINUA aberta depois do "no" (resetNpc nao e' fim de
    -- conversa) e a resposta atrasada da Anna entrou na propria janela
    local vis = win:isVisible()
    local console = win:recursiveGetChildById('npcConsole')
    local gotReply = false
    for _, child in ipairs(console and console:getChildren() or {}) do
        if tostring(child:getText()):find("stay here for a little longer", 1, true) then
            gotReply = true
            break
        end
    end
    rec("assert", "janela aberta apos o no", vis, "visible=" .. tostring(vis))
    rec("assert", "resposta do no na janela", gotReply, consoleState())
    shoot("final")
    finish()
end

local function poll(step)
    rec("poll", "t+" .. (step * 0.4) .. "s", true,
        "visible=" .. tostring(win:isVisible()) .. " " .. consoleState())
    if step >= 15 then
        return verdict()
    end
    scheduleEvent(function() poll(step + 1) end, 400)
end

local function phaseNo()
    if not win:isVisible() then
        return fail("dialog", "janela sumiu antes do no")
    end
    rec("state", "antes do no", true, consoleState())
    shoot("before_no")
    local ok, err = pcall(function() g_game.talkPrivate(MessageModes.NpcTo, "Anna", "no") end)
    rec("talk", "no", ok, err)
    if not ok then
        return fail("no", err)
    end
    poll(1)
end

local function phasePassage()
    if not win:isVisible() then
        return fail("dialog", "janela de NPC nao abriu apos o hi")
    end
    local ok, err = pcall(function() g_game.talkPrivate(MessageModes.NpcTo, "Anna", "passage") end)
    rec("talk", "passage", ok, err)
    if not ok then
        return fail("passage", err)
    end
    scheduleEvent(phaseNo, 2500)
end

local function phaseTalk()
    win = g_ui.getRootWidget():recursiveGetChildById('npcDialogWindow')
    if not win then
        return fail("window", "npcDialogWindow nao existe (mod game_npcdialog carregou?)")
    end

    connect(win, {
        onVisibilityChange = function(_, visible)
            rec("vis", "onVisibilityChange", true, "visible=" .. tostring(visible))
        end
    })

    connect(g_game, {
        onTalk = function(name, level, mode, text)
            rec("say", name, true, "mode=" .. tostring(mode) .. " " .. tostring(text))
        end,
        onNpcChatWindow = function(data)
            local ids = {}
            for _, id in ipairs(data.npcIds or {}) do
                ids[#ids + 1] = tostring(id)
            end
            local btns = {}
            for _, b in ipairs(data.buttons or {}) do
                btns[#btns + 1] = b.id .. ":" .. b.text
            end
            rec("packet", "0x1C OPEN", true,
                "npcIds=[" .. table.concat(ids, ",") .. "] buttons=[" .. table.concat(btns, ",") .. "]")
        end,
        onNpcChatWindowClose = function()
            rec("packet", "0x1C CLOSE", true)
        end
    })

    local ok, err = pcall(function() g_game.talk("hi") end)
    rec("talk", "hi", ok, err)
    if not ok then
        return fail("talk", err)
    end
    scheduleEvent(phasePassage, 3000)
end

-- ===== fase 1: login @test2 / Sorcerer Noob 2 =====

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(phaseTalk, 4000)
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
        local c
        for _, entry in ipairs(chars) do
            if entry.name == CHAR_NAME then
                c = entry
                break
            end
        end
        if not c then
            return fail("characters", CHAR_NAME .. " nao esta na charlist")
        end
        rec("login", "characters", true, c.name)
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
    rec("boot", "init", true, "modulo carregado")
    flush()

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
