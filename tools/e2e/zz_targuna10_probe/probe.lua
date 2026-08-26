-- E2E das duas primeiras missoes da Targuna concedidas no level 10 (2026-08-26).
--
-- creaturescripts_level10_grant.lua: quem chega ao level 10 (ou loga ja acima
-- dele) recebe "An Ancient Enemy" e "A Long Lost Treasure" concluidas, as
-- recompensas das duas e um banner "Quest completed" por missao.
--
-- Este probe cobre o caminho do LOGIN (o runner poe o char em level 12 e limpa
-- as kv/storages). Fases:
--   1. os dois banners "Quest completed" chegam, com o nome da missao;
--   2. a mensagem das recompensas chega;
--   3. o quest log tem "Targuna Quest" e as duas missoes com " (completed)".
-- Os itens entregues sao conferidos pelo runner no banco, depois do logout.
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_targuna10_probe.ps1);
-- resultado em /probe_results.json no user-dir.

local CONTA, SENHA, PERSONAGEM = "@test11", "test", "Sorcerer Noob 11"

local QUEST_NAME = "Targuna Quest"
local MISSOES = { "An Ancient Enemy", "A Long Lost Treasure" }

local RESULTS = {}
local banners = {} -- tudo que passou pelo game_infobanner.show
local todas = {} -- TODAS as mensagens de texto (diagnostico)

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
        RESULTS[#RESULTS + 1] = {
            kind = "msg",
            name = "todas-as-mensagens",
            ok = true,
            detail = table.concat(todas, " || ")
        }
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

local function onTextMessage(mode, text)
    if text then
        todas[#todas + 1] = text
    end
end

-- ===== fase 3: quest log =====

local questLogId
local questLineOk = false

local function onQuestLog(quests)
    for _, q in ipairs(quests or {}) do
        if q[2] == QUEST_NAME then
            questLogId = q[1]
            rec("questlog", "linha-visivel", true, "id=" .. tostring(q[1]) .. " completed=" .. tostring(q[3]))
        end
    end
end

local function onQuestLine(questId, missions)
    if questId ~= questLogId then
        return
    end

    local nomes = {}
    for _, m in ipairs(missions or {}) do
        nomes[#nomes + 1] = m[1]
    end
    local todosNomes = table.concat(nomes, " | ")

    local faltou
    for _, alvo in ipairs(MISSOES) do
        local achou = false
        for _, nome in ipairs(nomes) do
            if nome == alvo .. " (completed)" then
                achou = true
            end
        end
        if not achou then
            faltou = alvo
        end
    end

    rec("questlog", "missoes-completed", faltou == nil,
        faltou and ("faltou '" .. faltou .. " (completed)' em: " .. todosNomes) or todosNomes)
    questLineOk = true
    shoot("questlog")
    finish()
end

local function faseQuestLog()
    connect(g_game, { onQuestLog = onQuestLog, onQuestLine = onQuestLine })
    g_game.requestQuestLog()

    scheduleEvent(function()
        if not questLogId then
            return fail("questlog", "'" .. QUEST_NAME .. "' nao apareceu no quest log")
        end
        g_game.requestQuestLine(questLogId)

        scheduleEvent(function()
            if not questLineOk then
                fail("questline", "nenhuma resposta de quest line para o id " .. questLogId)
            end
        end, 8000)
    end, 4000)
end

-- ===== fases 1 e 2 =====

local function faseBanners()
    local completos = {}
    local resumo = {}
    for _, b in ipairs(banners) do
        resumo[#resumo + 1] = tostring(b.title) .. " / " .. tostring(b.line2)
        if b.title == "Quest completed" then
            completos[#completos + 1] = tostring(b.line2)
        end
    end
    rec("banner", "todos-os-banners", true, table.concat(resumo, " || "))

    for _, alvo in ipairs(MISSOES) do
        local achou = false
        for _, linha in ipairs(completos) do
            if linha:find(alvo, 1, true) then
                achou = true
            end
        end
        rec("banner", "quest-completed-" .. alvo, achou,
            achou and "banner com o nome da missao" or "banner nao chegou")
    end

    local recompensa = false
    for _, t in ipairs(todas) do
        if t:find("long lost treasure of Targuna", 1, true) then
            recompensa = true
        end
    end
    rec("reward", "mensagem-de-recompensa", recompensa)

    shoot("depois-dos-banners")
    faseQuestLog()
end

local function faseInicial()
    pcall(function()
        for _, id in ipairs({ "outfitWindow", "alternativeControlsWindow" }) do
            local w = g_ui.getRootWidget():recursiveGetChildById(id)
            if w then
                w:destroy()
            end
        end
    end)
    shoot("inicio")

    local player = g_game.getLocalPlayer()
    rec("login", "level", player:getLevel() >= 10, "level " .. player:getLevel())

    -- os banners entram na fila do infobanner e cada um segura ~5,5 s; a
    -- verificacao le a LISTA capturada no show(), nao a tela
    scheduleEvent(faseBanners, 6000)
end

local function hookBanner()
    local ib = modules.game_infobanner
    if not ib or not ib.show then
        rec("hook", "game_infobanner", false, "modulo/show ausente")
        return false
    end

    local original = ib.show
    ib.show = function(icon, title, line1, line2, ...)
        banners[#banners + 1] = { icon = icon, title = title, line1 = line1, line2 = line2 }
        return original(icon, title, line1, line2, ...)
    end
    rec("hook", "game_infobanner", true)
    return true
end

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(faseInicial, 3000)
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
        local alvo
        for _, c in ipairs(chars) do
            if c.name == PERSONAGEM then
                alvo = c
                break
            end
        end
        if not alvo then
            return fail("characters", "'" .. PERSONAGEM .. "' nao esta na charlist")
        end
        rec("login", "characters", true, alvo.name)
        local ok, err = pcall(function()
            L().CharacterList.doLoginNeutral(alvo.vocation or 0, {
                worldIp = alvo.worldIp,
                worldPort = alvo.worldPort,
                worldName = alvo.worldName,
                worldId = alvo.worldId,
                characterName = alvo.name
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
    connect(g_game, { onTextMessage = onTextMessage })
    scheduleEvent(function()
        -- o hook tem que estar de pe ANTES do login (os banners chegam junto
        -- com os pacotes de entrada em jogo), mas so DEPOIS que os modulos
        -- carregaram: no @onLoad do probe o game_infobanner ainda nao existe
        hookBanner()
        if not L() then
            return fail("client_login", "modulo ausente")
        end
        L().CharacterList.exitLagLoaded = true
        local ok, err = pcall(function()
            L().EnterGame.doLogin(CONTA, SENHA)
        end)
        rec("login", "doLogin", ok, err)
        flush()
        if not ok then
            return fail("doLogin", err)
        end
        waitCharacters(0)
    end, 8000)
end
