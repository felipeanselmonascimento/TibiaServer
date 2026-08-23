-- Janela de escolha de vocacao da Newhaven (ilha de iniciante do update 15.12).
--
-- A arte e' a do RubinOT, extraida do container deles (a chave AES girou no
-- update de 2026-08-23; a nova saiu com _tools/brute_zlib.exe). Cada card, cada
-- painel de spells/gear e cada botao ja vem com o TEXTO PINTADO — por isso este
-- modulo quase nao escreve nada na tela: ele so troca image-source e cuida do
-- fluxo. Se um dia a arte for trocada, o texto muda junto com ela.
--
-- Fluxo, igual ao deles: clicar em "Select X" nao escolhe — acende o botao
-- "Confirm" logo abaixo, e so o Confirm manda a escolha. Isso evita o acidente
-- de virar Knight para sempre com um clique errado.
--
-- Protocolo (extended opcode 117), no mesmo desenho do game_levelreward:
--   S->C  "show"                    abre a janela (o jogador pisou no altar)
--   S->C  "hide"                    fecha
--   C->S  "pick|<vocationBaseId>"   a escolha confirmada
--
-- Quem decide de verdade e' o SERVIDOR: ele valida que o jogador esta sem
-- vocacao e na ilha antes de aplicar. Esta janela so pergunta.

local OPCODE = 117

-- A ordem e' a do client oficial (e a do RubinOT): Knight primeiro.
local VOCATIONS = {
    { id = 4, key = "knight" },
    { id = 1, key = "sorcerer" },
    { id = 2, key = "druid" },
    { id = 3, key = "paladin" },
    { id = 9, key = "monk" },
}

local IMG = "/images/game/vocationselection/"

local window
local pendingShow = false

local function eachCard(fn)
    if not window then
        return
    end
    for _, card in ipairs(window:getChildById("cards"):getChildren()) do
        fn(card)
    end
end

local function pick(vocationId)
    local protocol = g_game.getProtocolGame()
    if protocol then
        protocol:sendExtendedOpcode(OPCODE, string.format("pick|%d", vocationId))

        -- avisa o infobanner: o BasicData que vem ai libera as magias da
        -- classe (level 1 ate o atual) com banner + auto-insert no actionbar
        local infobanner = modules.game_infobanner
        if infobanner and infobanner.expectVocationSpells then
            infobanner.expectVocationSpells()
        end
    end
    VocationSelection.hide()
end

-- Marca um card como escolhido: so ele mostra o Confirm, e os outros voltam ao
-- estado normal (senao daria para deixar dois Confirm acesos ao mesmo tempo).
--
-- O Select do card escolhido fica DESABILITADO — e' o terceiro estado da folha
-- de arte, o cinza. Serve de sinal: aquela escolha ja foi feita e o que falta
-- agora e' o Confirm logo abaixo. Clicar de novo no mesmo Select nao faz nada.
local function selectCard(alvo)
    eachCard(function(card)
        local escolhido = card == alvo
        card:getChildById("confirm"):setVisible(escolhido)
        card:getChildById("select"):setEnabled(not escolhido)
    end)
end

local function buildCard(parent, voc)
    -- O `cards` tem layout horizontalBox: os cards se posicionam sozinhos, na
    -- ordem de criacao.
    local card = g_ui.createWidget("VocationCard", parent)

    card:getChildById("backdrop"):setImageSource(IMG .. "card_" .. voc.key)

    local info = card:getChildById("info")
    info:setImageSource(IMG .. "info_" .. voc.key)

    local banner = card:getChildById("banner")
    banner:setImageSource(IMG .. "banner_" .. voc.key)
    banner:setImageAutoResize(true)

    local select = card:getChildById("select")
    select:setImageSource(IMG .. "button_" .. voc.key)
    select.onClick = function()
        selectCard(card)
    end

    local confirm = card:getChildById("confirm")
    confirm.onClick = function()
        pick(voc.id)
    end

    card.onHoverChange = function(widget, hovered)
        info:setVisible(hovered)
    end

    return card
end

VocationSelection = {}

function VocationSelection.show()
    pendingShow = false
    VocationSelection.hide()
    -- createWidget e nao displayUI: o .otui deste modulo so DECLARA estilos, e
    -- displayUI so instancia o que estiver no topo do arquivo — com um arquivo
    -- so de estilos ele devolve nil, e o erro aparece la na frente.
    window = g_ui.createWidget("VocationSelectionWindow", g_ui.getRootWidget())
    local cards = window:getChildById("cards")
    for _, voc in ipairs(VOCATIONS) do
        buildCard(cards, voc)
    end
    window:raise()
    window:focus()
end

function VocationSelection.hide()
    pendingShow = false
    if window then
        window:destroy()
        window = nil
    end
end

function onExtendedOpcode(protocol, opcode, buffer)
    if opcode ~= OPCODE then
        return
    end
    if buffer == "show" then
        -- O servidor manda no onStepIn; se o jogo ainda nao estiver pronto,
        -- guarda para o online() abrir (mesma cautela do game_levelreward).
        if g_game.isOnline() then
            VocationSelection.show()
        else
            pendingShow = true
        end
    elseif buffer == "hide" then
        VocationSelection.hide()
    end
end

function online()
    if pendingShow then
        VocationSelection.show()
    end
end

function offline()
    VocationSelection.hide()
end

function init()
    -- Sem isto o .otui nunca e' lido e createWidget devolve nil.
    g_ui.importStyle("vocationselection")
    ProtocolGame.registerExtendedOpcode(OPCODE, onExtendedOpcode)
    connect(g_game, { onGameStart = online, onGameEnd = offline })
end

function terminate()
    ProtocolGame.unregisterExtendedOpcode(OPCODE)
    disconnect(g_game, { onGameStart = online, onGameEnd = offline })
    VocationSelection.hide()
end
