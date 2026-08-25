-- Reproduz o "quadro nao fecha no yes" da Anna (e o consequente "fechar duas
-- vezes"): conversa que termina por removeInteraction (passage -> yes, com
-- teleporte para Targuna) tem que fechar a janela de dialogo SOZINHA via 0x1C.
--
-- Pre-requisito do runner: "Sorcerer Noob 2" da @test2 posicionado ao lado da
-- Anna em Newhaven (32551,32498,7) e servidor reiniciado com o fix do
-- npc_handler (NpcDialog.remove/sendWindow no removeInteraction).
--
-- Resultado em /probe_results.json no user-dir; sucesso = a janela abre no hi
-- e fecha sem nenhum clique depois do yes (e o char aparece em Targuna).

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

local function playerPos()
    local p = g_game.getLocalPlayer()
    if not p then
        return "?"
    end
    local pos = p:getPosition()
    return pos.x .. "," .. pos.y .. "," .. pos.z
end

local function phaseAfterYes(step)
    local vis = win:isVisible()
    rec("poll", "t+" .. step .. "s", true, "visible=" .. tostring(vis) .. " pos=" .. playerPos())
    if not vis then
        rec("autoclose", "janela fechou sozinha apos o yes", true, "em t+" .. step .. "s")
        shoot("closed")
        return finish()
    end
    if step >= 8 then
        rec("autoclose", "janela NAO fechou sozinha (bug)", false, "pos=" .. playerPos())
        shoot("stuck_open")
        return finish()
    end
    scheduleEvent(function() phaseAfterYes(step + 1) end, 1000)
end

local function phaseYes()
    if not win:isVisible() then
        return fail("dialog", "janela sumiu antes do yes")
    end
    shoot("before_yes")
    local ok, err = pcall(function() g_game.talkPrivate(MessageModes.NpcTo, "Anna", "yes") end)
    rec("talk", "yes", ok, err)
    if not ok then
        return fail("yes", err)
    end
    scheduleEvent(function() phaseAfterYes(1) end, 1000)
end

local function phasePassage()
    if not win:isVisible() then
        return fail("dialog", "janela de NPC nao abriu apos o hi")
    end
    rec("open", "janela aberta", true,
        "npcName=" .. tostring(win:recursiveGetChildById('npcNameLabel'):getText()))
    local ok, err = pcall(function() g_game.talkPrivate(MessageModes.NpcTo, "Anna", "passage") end)
    rec("talk", "passage", ok, err)
    if not ok then
        return fail("passage", err)
    end
    scheduleEvent(phaseYes, 2500)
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

    -- toda fala (NPC e propria) entra no relatorio, para ver o que a Anna respondeu
    connect(g_game, {
        onTalk = function(name, level, mode, text)
            rec("say", name, true, "mode=" .. tostring(mode) .. " " .. tostring(text))
        end
    })

    rec("pos", "antes do hi", true, playerPos())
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
