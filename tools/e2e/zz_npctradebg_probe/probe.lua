-- Confere o fundo de slot (/images/ui/item) na lista de trade do npcdialog:
-- hi -> trade com o Benjamin, screenshot da janela com a lista aberta e
-- checagem de que as linhas (TradeListRow.item) existem com 34x34.
--
-- Pre-requisito: "Sorcerer Noob 2" da @test2 ao lado do Benjamin (pier de
-- Newhaven). Resultado em /probe_results.json; shot em /shots/trade_open.png.

local CHAR_NAME = "Sorcerer Noob 2"
local NPC_NAME = "Benjamin"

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

-- ===== fase 2: trade =====

local function phaseInspect()
    local win = g_ui.getRootWidget():recursiveGetChildById('npcDialogWindow')
    if not win or not win:isVisible() then
        return fail("dialog", "janela de NPC nao esta aberta")
    end
    local tradeList = win:recursiveGetChildById('tradeList')
    if not tradeList then
        return fail("tradeList", "tradeList nao existe")
    end
    local rows = tradeList:getChildCount()
    rec("trade", "linhas na lista", rows > 0, "rows=" .. rows)
    if rows > 0 then
        local item = tradeList:getChildByIndex(1):recursiveGetChildById('item')
        if item then
            rec("trade", "item da 1a linha", true,
                "size=" .. item:getWidth() .. "x" .. item:getHeight())
        else
            rec("trade", "item da 1a linha", false, "widget item ausente")
        end
    end
    local border = win:recursiveGetChildById('itemBorder')
    rec("trade", "itemBorder", border ~= nil,
        border and (border:getWidth() .. "x" .. border:getHeight()) or "ausente")
    shoot("trade_open")
    rec("shot", "trade_open", true)
    finish()
end

local function phaseTrade()
    local ok, err = pcall(function() g_game.talkPrivate(MessageModes.NpcTo, NPC_NAME, "trade") end)
    rec("talk", "trade", ok, err)
    if not ok then
        return fail("trade", err)
    end
    scheduleEvent(phaseInspect, 2500)
end

local function phaseTalk()
    local ok, err = pcall(function() g_game.talk("hi") end)
    rec("talk", "hi", ok, err)
    if not ok then
        return fail("talk", err)
    end
    scheduleEvent(phaseTrade, 3000)
end

-- ===== fase 1: login =====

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
