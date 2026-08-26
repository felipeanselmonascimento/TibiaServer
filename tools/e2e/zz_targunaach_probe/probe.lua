-- E2E do Castle Crasher de brinde na chegada a Targuna (2026-08-26).
--
-- O eventcallbacks_arrival_hint.lua da Targuna ganhou um player:addAchievement
-- ("Castle Crasher") na saida de PZ de quem tem town Targuna. Este probe loga o
-- Sorcerer 10 (@test10) com o town_id JA trocado para 34 pelo runner (o char
-- fica no templo de Thais — a callback so olha a TOWN, nao a posicao, entao
-- qualquer fronteira de PZ serve e a do templo de Thais e' conhecida).
--
-- O char comeca no DOCK de Targuna (31938,31929,7 — o runner poe la), o mesmo
-- tile para onde a Anna teleporta quem desembarca. A PZ do dock no z7 e' a
-- faixa x 31937..31939, y 31927..31929 (lida do proprio .otbm): um passo ao
-- SUL de y=31929 ja e' a saida de PZ que o recem-chegado real faz.
-- (A 1a tentativa usava o templo de Thais, mas a reforma RubinOT poe o salao
-- num terraco cheio de decoracao que entope caminhada cega.)
--
-- Fases:
--   1. sair da PZ andando para o sul → tem que vir "Congratulations! You
--      earned the achievement Castle Crasher."
--   2. voltar para a PZ e sair de novo → NAO pode vir segunda mensagem (dedup
--      do isUnlocked no PlayerAchievement::add).
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_targunaach_probe.ps1);
-- resultado em /probe_results.json no user-dir.

local CONTA, SENHA, PERSONAGEM = "@test10", "test", "Sorcerer 10"

-- North=0, East=1, South=2, West=3 (mesma ordem do game_walking)
local NORTH, EAST, SOUTH, WEST = 0, 1, 2, 3
local MAX_PASSOS = 30

local RESULTS = {}
local mensagens = {} -- toda MESSAGE recebida com "Castle Crasher" no texto
local todas = {}     -- TODAS as mensagens (diagnostico, vai nos results no fim)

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
        RESULTS[#RESULTS + 1] = { kind = "msg", name = "todas-as-mensagens", ok = true,
            detail = table.concat(todas, " || ") }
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

local function posStr(p)
    if not p then
        return "<sem posicao>"
    end
    return string.format("%d,%d,%d", p.x, p.y, p.z)
end

local function onTextMessage(mode, text)
    if not text then
        return
    end
    todas[#todas + 1] = text
    if text:find("Castle Crasher") then
        mensagens[#mensagens + 1] = text
    end
end

-- Caminhada passo a passo no eixo Y (a rota templo de Thais → praca e' reta
-- para o sul), com desvio lateral se travar no mesmo tile (padrao do
-- zz_newhaven_probe).
local travadoSeguidos = 0

local function andar(dirPrincipal, passos, ultimaPos, pronto)
    local player = g_game.getLocalPlayer()
    local pos = player and player:getPosition()
    if not pos then
        if passos > MAX_PASSOS then
            return fail("andar", "sem localplayer")
        end
        scheduleEvent(function() andar(dirPrincipal, passos + 1, ultimaPos, pronto) end, 420)
        return
    end

    if pronto(pos, passos) then
        return
    end

    if passos > MAX_PASSOS then
        return fail("andar", "condicao nao satisfeita em " .. MAX_PASSOS ..
            " passos (parou em " .. posStr(pos) .. ")")
    end

    local dir = dirPrincipal
    if ultimaPos and ultimaPos.x == pos.x and ultimaPos.y == pos.y then
        travadoSeguidos = travadoSeguidos + 1
        -- Na 1a travada tenta ABRIR o que estiver na frente (a porta do templo
        -- de Thais fica na rota e andar contra porta fechada so rende "Sorry,
        -- not possible"); se continuar travado (parede de verdade), desvia.
        if travadoSeguidos == 1 then
            local alvo = { x = pos.x, y = pos.y, z = pos.z }
            if dirPrincipal == SOUTH then
                alvo.y = alvo.y + 1
            elseif dirPrincipal == NORTH then
                alvo.y = alvo.y - 1
            elseif dirPrincipal == EAST then
                alvo.x = alvo.x + 1
            else
                alvo.x = alvo.x - 1
            end
            pcall(function()
                local tile = g_map.getTile(alvo)
                local coisa = tile and tile:getTopUseThing()
                if coisa then
                    g_game.use(coisa)
                end
            end)
        else
            -- encurralado: revezar leste/oeste/norte (o dock tem agua ao sul e
            -- tralha nos flancos; qualquer travessia de zona serve)
            local volta = { EAST, WEST, NORTH }
            dir = volta[(passos % 3) + 1]
        end
    else
        travadoSeguidos = 0
    end

    pcall(function() modules.game_walking.walk(dir, 0) end)
    scheduleEvent(function() andar(dirPrincipal, passos + 1, pos, pronto) end, 420)
end

-- A PZ do dock e' a faixa y 31927..31929 (x 31937..31939); ao sul e' agua,
-- entao o circuito e' pelo NORTE (grama): y<=31926 esta fora da PZ.
local DENTRO_SUL, FORA_NORTE = 31928, 31926

-- ===== fases 1 e 2 =====

local function faseDedup()
    local antes = #mensagens
    -- volta para dentro da PZ (sul ate o dock)...
    andar(SOUTH, 0, nil, function(pos, passos)
        if pos.y >= DENTRO_SUL then
            -- ...e sai de novo (norte)
            andar(NORTH, 0, nil, function(pos2, passos2)
                if pos2.y <= FORA_NORTE then
                    scheduleEvent(function()
                        rec("dedup", "sem-segunda-mensagem", #mensagens == antes,
                            "mensagens=" .. #mensagens .. " (antes da re-saida: " .. antes .. ")")
                        shoot("fim")
                        finish()
                    end, 2500)
                    return true
                end
                return false
            end)
            return true
        end
        return false
    end)
end

local function faseSaida()
    local player = g_game.getLocalPlayer()
    -- janelas que abrem sozinhas no login (outfit/controles) cobrem a tela dos
    -- screenshots; fora isso nao atrapalham o walk(), mas fechar e' mais limpo
    pcall(function()
        for _, id in ipairs({ "outfitWindow", "alternativeControlsWindow" }) do
            local w = g_ui.getRootWidget():recursiveGetChildById(id)
            if w then
                w:destroy()
            end
        end
    end)
    shoot("inicio")
    rec("login", "posicao-inicial", true, posStr(player:getPosition()))

    -- sai da PZ do dock andando para o norte (grama), ate a mensagem chegar
    andar(NORTH, 0, nil, function(pos, passos)
        if #mensagens == 0 then
            -- ja cruzou a borda e nada chegou = falha objetiva da callback
            if pos.y <= FORA_NORTE - 1 then
                fail("achievement", "cruzou a PZ (esta em " .. posStr(pos) ..
                    ") e a mensagem nao veio")
                return true
            end
            return false
        end
        rec("achievement", "mensagem-chegou", true,
            "'" .. mensagens[1] .. "' apos " .. passos .. " passos, em " .. posStr(pos))
        shoot("achievement")
        -- o popup de chegada (sendTutorial 35) pode abrir por cima; registra
        -- e fecha para nao atrapalhar a fase 2
        pcall(function()
            for _, id in ipairs({ "tutorialHintWindow", "mainContinentHintWindow" }) do
                local w = g_ui.getRootWidget():recursiveGetChildById(id)
                if w then
                    rec("hint", "popup-" .. id, true, "abriu junto (esperado p/ 1a chegada)")
                    w:destroy()
                end
            end
        end)

        local function continua()
            -- garante que esta de fato FORA da PZ antes do circuito de dedup
            andar(NORTH, 0, nil, function(pos2)
                if pos2.y <= FORA_NORTE then
                    scheduleEvent(faseDedup, 1200)
                    return true
                end
                return false
            end)
        end

        -- o banner "New Achievement" do game_infobanner (o "Quest started" da
        -- questline entra na fila ANTES e segura ~5,5 s, dai o teto folgado)
        local function esperaBanner(tries)
            local titulo = ""
            pcall(function()
                local painel = g_ui.getRootWidget():recursiveGetChildById("infoBannerPanel")
                if painel and painel:isVisible() then
                    titulo = painel:getChildById("wrapper"):getChildById("title"):getText() or ""
                end
            end)
            if titulo == "New Achievement" then
                rec("banner", "new-achievement-abriu", true, "titulo do pergaminho confere")
                -- espera o pergaminho desenrolar (300 ms de delay + 260 ms de
                -- animacao) para o screenshot sair aberto, com o texto visivel
                scheduleEvent(function()
                    shoot("banner")
                    continua()
                end, 1000)
                return
            end
            if tries > 40 then -- ~20 s
                rec("banner", "new-achievement-abriu", false,
                    "banner nao abriu (ultimo titulo visivel: '" .. titulo .. "')")
                shoot("fail_banner")
                continua()
                return
            end
            scheduleEvent(function() esperaBanner(tries + 1) end, 500)
        end
        esperaBanner(0)
        return true
    end)
end

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(faseSaida, 4000)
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
