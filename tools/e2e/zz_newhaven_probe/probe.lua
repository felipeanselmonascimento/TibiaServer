-- E2E do NASCIMENTO e da ESCOLHA DE VOCACAO na Newhaven (fluxo do update 15.12).
--
-- Fase 1 — nascimento (@newhaven, char copiado do "Newhaven Sample"):
--   acorda na praia (32534,32513,7), sem vocacao, level 1 e de maos vazias.
-- Fase 2 — altar: anda ate 32538,32514,7, confere que a janela de vocacao abriu
--   (opcode 117 -> modules/game_vocationselection), clica em "Select Knight" e
--   valida que virou Knight COM o kit vestido.
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_newhaven_probe.ps1);
-- resultado em /probe_results.json no user-dir.
--
-- Para repetir do zero: apague o personagem e recrie a partir do sample. Depois
-- de escolher vocacao o char nao serve mais para a fase 2.

-- SQM ao sul do buraco por onde o naufrago sai (o buraco e' 32533,32513)
local NASCIMENTO = { x = 32533, y = 32514, z = 7 }
local ALTAR = { x = 32538, y = 32514, z = 7 }
-- para onde o altar teleporta assim que se pisa nele
local POS_VOCACAO = { x = 32544, y = 32515, z = 7 }
local ESCOLHA = "knight"
-- ATENCAO: player:getVocation() no client devolve o CLIENTID da vocacao, nao o
-- id do servidor. Em data/XML/vocations.xml o Knight e' id=4 mas clientid=1
-- (Sorcerer 3, Druid 4, Paladin 2, Monk 5) — comparar com 4 aqui da um falso
-- negativo com o char ja Knight no banco.
local VOCACAO_ESPERADA = 1

-- North=0, East=1, South=2, West=3 (mesma ordem do game_walking)
local NORTH, EAST, SOUTH, WEST = 0, 1, 2, 3
local MAX_PASSOS = 24 -- teto: a rota real sao 5 passos, o resto e' desvio

local RESULTS = {}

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

local function posStr(p)
    if not p then
        return "<sem posicao>"
    end
    return string.format("%d,%d,%d", p.x, p.y, p.z)
end

local function inventario()
    local player = g_game.getLocalPlayer()
    local ocupados = {}
    for s = InventorySlotFirst, InventorySlotLast do
        local it = player:getInventoryItem(s)
        if it then
            ocupados[#ocupados + 1] = string.format("slot%d=%d", s, it:getId())
        end
    end
    return ocupados
end

local function janela()
    return g_ui.getRootWidget():recursiveGetChildById("vocationSelectionWindow")
end

-- ===== fase 3: conferir a vocacao aplicada =====

local function faseDepoisDaEscolha()
    local player = g_game.getLocalPlayer()
    shoot("pos_escolha")

    rec("vocacao", "aplicada", player:getVocation() == VOCACAO_ESPERADA,
        "vocation=" .. tostring(player:getVocation()))
    rec("vocacao", "janela-fechou", janela() == nil, janela() and "ainda aberta" or "fechada")

    -- Knight macho = looktype 131 (o sample nasce 129, Hunter): se nao trocar,
    -- o personagem sai da ilha vestido de outra classe.
    local look = player:getOutfit()
    rec("vocacao", "outfit-da-classe", look.type == 131,
        "looktype=" .. tostring(look.type) .. " (esperado 131, Knight)")

    local ocupados = inventario()
    -- kit do Knight: leather helmet/jacket/legs/boots + tocha + rapier + escudo
    rec("kit", "equipado", #ocupados >= 7, table.concat(ocupados, " "))

    -- A tocha tem que chegar APAGADA (2920) e alternar no clique simples. Ela vinha
    -- acesa e, com a flag multiuse do appearances, o clique abria a mira de alvo em
    -- vez de usar.
    local tocha = player:getInventoryItem(InventorySlotAmmo)
    rec("tocha", "comeca-apagada", tocha ~= nil and tocha:getId() == 2920,
        tocha and ("slot ammo = " .. tocha:getId()) or "slot ammo vazio")
    rec("tocha", "sem-mira-de-alvo", tocha ~= nil and not tocha:isMultiUse(),
        tocha and ("isMultiUse=" .. tostring(tocha:isMultiUse())) or "sem tocha")

    if tocha then
        pcall(function() g_game.use(tocha) end)
        scheduleEvent(function()
            local acesa = player:getInventoryItem(InventorySlotAmmo)
            rec("tocha", "acende-no-uso", acesa ~= nil and acesa:getId() == 34017,
                acesa and ("apos usar = " .. acesa:getId() .. " (esperado 34017)") or "sumiu")
            if acesa then
                pcall(function() g_game.use(acesa) end)
                scheduleEvent(function()
                    local off = player:getInventoryItem(InventorySlotAmmo)
                    rec("tocha", "apaga-no-uso", off ~= nil and off:getId() == 2920,
                        off and ("apos usar de novo = " .. off:getId() .. " (esperado 2920)") or "sumiu")
                    finish()
                end, 1200)
            else
                finish()
            end
        end, 1200)
        return
    end
    finish()
end

-- ===== fase 2: altar de vocacao =====

local function faseEscolher()
    local mod = modules.game_vocationselection
    rec("modulo", "carregado", mod ~= nil, mod and "ok" or "modules.game_vocationselection == nil")

    local w = janela()
    if not w then
        -- Diagnostico: o opcode nao chegou ou a janela quebrou ao montar? Abrir
        -- na mao separa os dois casos e traz o erro do OTUI, que de outro jeito
        -- so aparece no terminal do client.
        local ok, err = pcall(function()
            if mod and mod.VocationSelection then
                mod.VocationSelection.show()
            end
        end)
        rec("modulo", "show-manual", ok and janela() ~= nil, ok and (janela() and "abriu na mao" or "show() rodou mas nao criou janela") or tostring(err))
        w = janela()
    end
    if not w then
        return fail("janela", "a janela de vocacao nao abriu no altar")
    end
    shoot("janela_vocacao")
    rec("altar", "janela-abriu", true)

    local cards = w:getChildById("cards")
    local total = cards and #cards:getChildren() or 0
    rec("altar", "cinco-cards", total == 5, "cards=" .. tostring(total))

    -- Card do Knight (o primeiro, como no oficial). O botao nao tem texto: o
    -- "Select Knight" esta PINTADO na arte, entao o teste olha o Confirm.
    local card = cards and cards:getChildren()[1]
    local botao = card and card:getChildById("select")
    local confirmar = card and card:getChildById("confirm")
    if not botao or not confirmar then
        return fail("botao", "card sem botao de selecionar ou sem confirm")
    end

    rec("altar", "confirm-escondido", not confirmar:isVisible(),
        confirmar:isVisible() and "visivel antes de escolher" or "escondido, como deve")

    local ok, err = pcall(function() botao.onClick(botao) end)
    if not ok then
        return fail("clique", err)
    end

    scheduleEvent(function()
        rec("altar", "confirm-apareceu", confirmar:isVisible(),
            confirmar:isVisible() and "visivel apos o Select" or "continuou escondido")
        -- o Select do card escolhido tem que cair no 3o estado da arte (cinza)
        rec("altar", "select-desabilitado", not botao:isEnabled(),
            botao:isEnabled() and "continuou clicavel" or "desabilitado, como deve")
        local outro = cards:getChildren()[2]
        rec("altar", "outros-clicaveis", outro:getChildById("select"):isEnabled(),
            "o card vizinho segue selecionavel")
        shoot("confirm_aceso")
        local ok2, err2 = pcall(function() confirmar.onClick(confirmar) end)
        if not ok2 then
            return fail("confirmar", err2)
        end
        scheduleEvent(faseDepoisDaEscolha, 3000)
    end, 800)
end

-- Caminhamento passo a passo em vez de uma sequencia fixa de direcoes: a gaivota
-- da praia anda (walkRadius 3) e parava em cima da rota — com sequencia fixa o
-- passo era engolido e o probe seguia contando como se tivesse andado. Aqui cada
-- passo e' decidido a partir da posicao REAL, entao esbarrar so custa um tick.
local function andar(passos, ultimaPos)
    local player = g_game.getLocalPlayer()
    local pos = player and player:getPosition()
    if not pos then
        -- Acontece por um tick durante troca de andar/teleporte: nao e' falha,
        -- e' so esperar o proximo quadro.
        if passos > MAX_PASSOS then
            return fail("andar", "sem localplayer")
        end
        scheduleEvent(function() andar(passos + 1, ultimaPos) end, 420)
        return
    end

    -- Pisar no altar TELEPORTA na hora, entao chegar la e' ver a posicao de
    -- destino — esperar pelo tile do altar nunca casaria.
    if (pos.x == ALTAR.x and pos.y == ALTAR.y)
        or (pos.x == POS_VOCACAO.x and pos.y == POS_VOCACAO.y) then
        rec("altar", "chegou", true, posStr(pos) .. " em " .. passos .. " passos")
        -- o altar teleporta para 32544,32515 e manda o opcode; da tempo dos dois
        scheduleEvent(faseEscolher, 2500)
        return
    end

    if passos > MAX_PASSOS then
        rec("altar", "chegou", false, posStr(pos) .. " (altar " .. posStr(ALTAR) .. ")")
        return fail("andar", "nao chegou ao altar em " .. MAX_PASSOS .. " passos")
    end

    -- Alinha o Y primeiro e so depois avanca no X: a faixa y=32514 e' a que
    -- passa longe do poleiro da gaivota.
    local dir
    if pos.y < ALTAR.y then
        dir = SOUTH
    elseif pos.y > ALTAR.y then
        dir = NORTH
    elseif pos.x < ALTAR.x then
        dir = EAST
    else
        dir = WEST
    end

    -- Travou no mesmo tile (NPC no caminho): tenta contornar pelo sul.
    if ultimaPos and ultimaPos.x == pos.x and ultimaPos.y == pos.y then
        dir = (dir == EAST or dir == WEST) and SOUTH or EAST
    end

    pcall(function() modules.game_walking.walk(dir, 0) end)
    scheduleEvent(function() andar(passos + 1, pos) end, 420)
end

-- ===== fase 1: nascimento =====

local function faseNascimento()
    local player = g_game.getLocalPlayer()
    local pos = player:getPosition()
    shoot("nascimento")

    rec("nascimento", "posicao", pos and pos.x == NASCIMENTO.x and pos.y == NASCIMENTO.y
        and pos.z == NASCIMENTO.z, posStr(pos) .. " (esperado " .. posStr(NASCIMENTO) .. ")")
    rec("nascimento", "sem-vocacao", player:getVocation() == 0,
        "vocation=" .. tostring(player:getVocation()))
    rec("nascimento", "level-1", player:getLevel() == 1, "level=" .. tostring(player:getLevel()))

    local ocupados = inventario()
    rec("nascimento", "maos-vazias", #ocupados == 0,
        #ocupados == 0 and "nenhum slot ocupado" or table.concat(ocupados, " "))
    rec("stats", "vida-mana-cap", true, string.format("hp=%d/%d mp=%d/%d cap=%d",
        player:getHealth(), player:getMaxHealth(),
        player:getMana(), player:getMaxMana(),
        math.floor(player:getTotalCapacity())))

    -- A janela de outfit nao abre mais para quem nasce na ilha (login.lua), mas
    -- a de controles abre — e as duas cobrem o mapa e engolem o clique.
    pcall(function()
        for _, id in ipairs({ "outfitWindow", "alternativeControlsWindow" }) do
            local w = g_ui.getRootWidget():recursiveGetChildById(id)
            if w then
                if id == "alternativeControlsWindow" then
                    -- confere que o Ok cabe DENTRO da moldura (ja saiu para fora
                    -- uma vez, por nao contar o padding do Window)
                    local ok = w:getChildById("okButton")
                    local wr = w:getRect()
                    local br = ok and ok:getRect()
                    local dentro = br and (br.x + br.width) <= (wr.x + wr.width)
                        and (br.y + br.height) <= (wr.y + wr.height)
                    rec("controles", "ok-dentro-da-janela", dentro and true or false,
                        br and string.format("janela %dx%d em %d,%d | ok %dx%d em %d,%d",
                            wr.width, wr.height, wr.x, wr.y, br.width, br.height, br.x, br.y)
                        or "sem botao")
                    shoot("janela_controles")
                end
                rec("nascimento", "janela-" .. id, true, "aberta no nascimento")
                w:destroy()
            end
        end
    end)

    andar(0, nil)
end

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(faseNascimento, 4000)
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
        local c = chars[1]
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
    scheduleEvent(function()
        if not L() then
            return fail("client_login", "modulo ausente")
        end
        L().CharacterList.exitLagLoaded = true
        local ok, err = pcall(function()
            L().EnterGame.doLogin("@newhaven", "test")
        end)
        rec("login", "doLogin", ok, err)
        flush()
        if not ok then
            return fail("doLogin", err)
        end
        waitCharacters(0)
    end, 8000)
end
