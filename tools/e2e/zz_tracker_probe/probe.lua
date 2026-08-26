-- E2E do quest tracker: o fluxo do "Show in quest tracker" fim a fim.
--
-- Loga no "Druid 2" da @test2 (storages 49154/49158 = Newhaven Citizen +
-- MissingBook semeados no banco), abre o quest log, foca a quest line Newhaven,
-- foca uma missao, le o estado do checkbox showInTracker, marca ele e observa:
--   - os sinais g_game.onQuestTracker/onUpdateQuestTracker (com o payload cru,
--     para expor divergencia de formato entre o C++ nosso e o mod do RubinOT)
--   - o conteudo do widget questTracker
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_tracker_probe.ps1);
-- resultado em /probe_results.json no user-dir.

local CHAR = "Druid 2"

local RESULTS = {}
local TRACKER_EVENTS = {}

local function rec(kind, name, ok, detail)
    RESULTS[#RESULTS + 1] = {
        kind = kind,
        name = name,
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

-- captura crua dos sinais do tracker
local function hookSignals()
    connect(g_game, {
        onQuestTracker = function(remaining, missions)
            local first = ""
            if type(missions) == "table" and missions[1] then
                local parts = {}
                for i, v in ipairs(missions[1]) do
                    parts[#parts + 1] = i .. "=" .. tostring(v)
                end
                first = table.concat(parts, " | ")
            end
            TRACKER_EVENTS[#TRACKER_EVENTS + 1] = {
                sig = "onQuestTracker",
                remaining = remaining,
                count = type(missions) == "table" and #missions or -1,
                first = first
            }
        end,
        onUpdateQuestTracker = function(a, b, c, d, e)
            TRACKER_EVENTS[#TRACKER_EVENTS + 1] = {
                sig = "onUpdateQuestTracker",
                args = table.concat({ tostring(a), tostring(b), tostring(c), tostring(d), tostring(e) }, " | ")
            }
        end
    })
end

local function dumpEvents(label)
    rec("signals", label .. "-total", true, "#eventos=" .. #TRACKER_EVENTS)
    for i, ev in ipairs(TRACKER_EVENTS) do
        if ev.sig == "onQuestTracker" then
            rec("signals", label .. "-" .. i, true, string.format(
                "onQuestTracker remaining=%s count=%s first={%s}",
                tostring(ev.remaining), tostring(ev.count), ev.first))
        else
            rec("signals", label .. "-" .. i, true, "onUpdateQuestTracker " .. ev.args)
        end
    end
end

-- ===== fase 7: quest line SEM missao — o tick fantasma =====
--
-- Foca quest lines ate achar uma cuja lista de missoes chega vazia e confere
-- que o checkbox foi limpo e desabilitado (fix do rubinot_compat_post); sem o
-- fix ele ficava exibindo o estado da quest anterior.

local function phaseEmptyLine()
    local win = rootWidget:recursiveGetChildById("questLogWindow")
    local list = win and win:recursiveGetChildById("questContent")
    if not list then
        return fail("emptyline", "quest log sumiu")
    end
    local kids = list:getChildren()

    local function tryIdx(i)
        if i > #kids then
            rec("emptyline", "nenhuma-vazia", true, "todas as quest lines tem missao; teste pulado")
            return finish()
        end
        list:focusChild(kids[i])
        scheduleEvent(function()
            local mlist = win:recursiveGetChildById("missionTitle")
            local ms = mlist and mlist:getChildren() or {}
            if #ms > 0 then
                return tryIdx(i + 1)
            end
            local cb = win:recursiveGetChildById("showInTracker")
            rec("emptyline", "quest-vazia", true, "'" .. tostring(kids[i].questName) .. "'")
            rec("emptyline", "checkbox-limpo", cb and not cb:isChecked(),
                "checked=" .. tostring(cb and cb:isChecked()))
            rec("emptyline", "checkbox-desabilitado", cb and not cb:isEnabled(),
                "enabled=" .. tostring(cb and cb:isEnabled()))
            shoot("quest_vazia")
            finish()
        end, 1200)
    end

    tryIdx(1)
end

-- ===== fase 6: navegar entre quest lines e voltar (o flip-flop do setChecked) =====
--
-- Com o setChecked de 1 arg, o sync visual do onMissionListFocus disparava o
-- onCheckChange e trackeava/destrackeava missao so de navegar. Aqui: foca outra
-- quest line, volta pra Newhaven, refoca a missao e confere que o tick ficou,
-- que nenhum 0xD0 fantasma saiu e que o tracker manteve a entrada.

local function phaseBrowse()
    local win = rootWidget:recursiveGetChildById("questLogWindow")
    local list = win and win:recursiveGetChildById("questContent")
    if not list then
        return fail("browse", "quest log sumiu antes do browse")
    end

    local kids = list:getChildren()
    local other, newhaven
    for _, kid in ipairs(kids) do
        if kid.questName == "Newhaven" then
            newhaven = kid
        elseif not other then
            other = kid
        end
    end
    if not other or not newhaven then
        return fail("browse", "faltou quest line para navegar")
    end

    local before = #TRACKER_EVENTS
    list:focusChild(other)
    scheduleEvent(function()
        list:focusChild(newhaven)
        scheduleEvent(function()
            local mlist = win:recursiveGetChildById("missionTitle")
            local ms = mlist and mlist:getChildren() or {}
            if #ms > 0 then
                mlist:focusChild(ms[1])
            end
            scheduleEvent(function()
                local cb = win:recursiveGetChildById("showInTracker")
                rec("browse", "checkbox-ainda-marcado", cb and cb:isChecked(),
                    "checked=" .. tostring(cb and cb:isChecked()))
                local extra = #TRACKER_EVENTS - before
                rec("browse", "sem-pacote-fantasma", extra == 0,
                    "eventos-durante-browse=" .. extra)
                local tracker = rootWidget:recursiveGetChildById("questTracker")
                local tlist = tracker and tracker:recursiveGetChildById("list")
                local n = tlist and #tlist:getChildren() or -1
                rec("browse", "tracker-mantem-entrada", n == 1, "#entradas=" .. tostring(n))
                shoot("apos_browse")
                phaseEmptyLine()
            end, 1500)
        end, 2000)
    end, 2000)
end

-- ===== fase 5: depois de marcar o checkbox =====

local function phaseAfterTick(win, checkbox)
    rec("tick", "checkbox-checked-depois", checkbox:isChecked(),
        "checked=" .. tostring(checkbox:isChecked()))

    dumpEvents("depois-do-tick")

    -- o widget do tracker (miniwindow criada pelo mod no right panel)
    local tracker = rootWidget:recursiveGetChildById("questTracker")
    if not tracker then
        rec("tracker", "widget", false, "questTracker nao existe")
        return finish()
    end
    if not tracker:isVisible() then
        pcall(function() modules.game_questlog.toggleTracker() end)
    end

    scheduleEvent(function()
        local list = tracker:recursiveGetChildById("list")
        local kids = list and list:getChildren() or {}
        rec("tracker", "entradas", #kids > 0, "#entradas=" .. #kids)
        for i, kid in ipairs(kids) do
            local qn = kid:recursiveGetChildById("questName")
            local mn = kid:recursiveGetChildById("missionName")
            local ds = kid:recursiveGetChildById("description")
            rec("tracker", "entrada-" .. i, true, string.format(
                "missionId=%s quest='%s' mission='%s' desc='%s'",
                tostring(kid.missionId),
                qn and qn:getText() or "?", mn and mn:getText() or "?",
                ds and string.sub(ds:getText() or "", 1, 40) or "?"))
        end
        shoot("tracker_final")
        phaseBrowse()
    end, 1500)
end

-- ===== fase 4: missao focada — estado do checkbox e o tick =====

local function phaseMission(win)
    local missionList = win:recursiveGetChildById("missionTitle")
    if not missionList then
        return fail("missionTitle", "lista de missoes nao existe")
    end
    local missions = missionList:getChildren()
    rec("missoes", "lista", #missions > 0, "#missoes=" .. #missions)
    if #missions == 0 then
        return fail("missoes", "quest line focada sem missoes")
    end

    missionList:focusChild(missions[1])

    scheduleEvent(function()
        local checkbox = win:recursiveGetChildById("showInTracker")
        if not checkbox then
            return fail("checkbox", "showInTracker nao existe")
        end
        rec("checkbox", "enabled", checkbox:isEnabled(),
            "enabled=" .. tostring(checkbox:isEnabled()) ..
            " checked=" .. tostring(checkbox:isChecked()) ..
            " tooltip='" .. tostring(checkbox:getTooltip()) .. "'")
        shoot("antes_do_tick")

        -- o tick do usuario
        local ok, err = pcall(function() checkbox:setChecked(true) end)
        rec("tick", "setChecked", ok, err)

        scheduleEvent(function() phaseAfterTick(win, checkbox) end, 2000)
    end, 1500)
end

-- ===== fase 3: quest log aberto — focar a Newhaven =====

local function phaseQuestLog()
    local win = rootWidget:recursiveGetChildById("questLogWindow")
    if not win or not win:isVisible() then
        return fail("questlog", "questLogWindow nao abriu")
    end
    shoot("questlog_aberto")

    local list = win:recursiveGetChildById("questContent")
    if not list then
        return fail("questContent", "lista de quest lines nao existe")
    end
    local kids = list:getChildren()
    rec("questlines", "lista", #kids > 0, "#questlines=" .. #kids)
    if #kids == 0 then
        return fail("questlines", "quest log vazio")
    end

    local target
    for _, kid in ipairs(kids) do
        if kid.questName == "Newhaven" then
            target = kid
            break
        end
    end
    rec("questlines", "newhaven-presente", target ~= nil,
        target and ("questId=" .. tostring(target.questId)) or "nao achada; usando a primeira")
    target = target or kids[1]

    list:focusChild(target)
    scheduleEvent(function() phaseMission(rootWidget:recursiveGetChildById("questLogWindow")) end, 2000)
end

-- ===== fase 2: em jogo — estado do shim e sinais iniciais =====

local function phaseOnline()
    rec("shim", "questTrackerFlags", type(g_game.questTrackerFlags) == "function",
        "type=" .. type(g_game.questTrackerFlags))
    rec("shim", "sendRequestTrackerQuestLog",
        type(g_game.sendRequestTrackerQuestLog) == "function",
        "type=" .. type(g_game.sendRequestTrackerQuestLog))

    dumpEvents("login")

    local ok, err = pcall(function() modules.game_questlog.show() end)
    if not ok then
        ok, err = pcall(function() modules.game_questlog.toggle() end)
    end
    rec("questlog", "abrir", ok, err)
    if not ok then
        return fail("questlog-abrir", err)
    end
    scheduleEvent(phaseQuestLog, 2500)
end

-- ===== fase 1: login =====

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(phaseOnline, 6000)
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
        for _, ch in ipairs(chars) do
            if ch.name == CHAR then
                c = ch
                break
            end
        end
        if not c then
            return fail("characters", CHAR .. " nao esta na charlist")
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
    hookSignals()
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
