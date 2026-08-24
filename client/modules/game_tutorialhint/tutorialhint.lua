-- "Alternative Controls" — a janela que ensina a andar, na chegada a Newhaven.
--
-- Nao usa opcode custom: o proprio protocolo tem a dica de tutorial (0xDC), que
-- o servidor dispara com `player:sendTutorial(id)` e o nosso client ja traduz
-- para o evento onTutorialHint (src/client/game.cpp:400). O id 1 e' o dos
-- controles — a numeracao vem dos nomes dos arquivos do client oficial
-- (hint_01_alternativecontrols).
--
-- Alem do id 1, moram aqui os hints de vocacao da 1a saida de PZ da Newhaven:
-- o guia da classe (Strengths / How to play / Spells), arte extraida do
-- RubinOT. Os ids 30..34 sao NOSSOS, de proposito fora da numeracao das artes
-- oficiais: os ids baixos ja circulam no datapack (o 3 e a dica de caca do
-- movements_tutorial_hunting) e colidir mostrava a arte errada. Id sem
-- entrada na tabela e' ignorado em silencio, que e' melhor do que janela
-- vazia.

local ALTERNATIVE_CONTROLS = 1
-- Popup de chegada ao continente (Targuna): layout proprio (dois pergaminhos +
-- banner + Journey on), nao passa pela janela generica.
local MAIN_CONTINENT = 35

-- id -> arte e tamanho dela (a moldura e' calculada: +32 de largura, +87 de
-- altura — padding do MainWindow + separador + botao, mesma conta do
-- AlternativeControlsWindow documentada no .otui)
local HINTS = {
    [30] = { art = "/images/game/tutorialhint/vocation_knight", width = 400, height = 400 },
    [31] = { art = "/images/game/tutorialhint/vocation_paladin", width = 400, height = 400 },
    [32] = { art = "/images/game/tutorialhint/vocation_sorcerer", width = 400, height = 400 },
    [33] = { art = "/images/game/tutorialhint/vocation_druid", width = 400, height = 400 },
    [34] = { art = "/images/game/tutorialhint/vocation_monk", width = 400, height = 400 },
}

local window

local function hide()
    if window then
        window:destroy()
        window = nil
    end
end

local function show()
    hide()
    window = g_ui.createWidget("AlternativeControlsWindow", g_ui.getRootWidget())
    window:getChildById("okButton").onClick = hide
    window:raise()
    window:focus()
end

local function showHint(hint)
    hide()
    window = g_ui.createWidget("TutorialHintWindow", g_ui.getRootWidget())
    window:setText(tr('Hint'))
    window:setWidth(hint.width + 32)
    window:setHeight(hint.height + 87)

    local art = window:getChildById("art")
    art:setWidth(hint.width)
    art:setHeight(hint.height)
    art:setImageSource(hint.art)

    window:getChildById("okButton").onClick = hide
    window:raise()
    window:focus()
end

local function showMainContinent()
    hide()
    window = g_ui.createWidget("MainContinentHintWindow", g_ui.getRootWidget())
    -- UIWidget puro nao se centra sozinho como MainWindow — ancora na mao
    window:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)
    window:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
    window:getChildById("journeyOnButton").onClick = hide
    window:raise()
    window:focus()
end

function onTutorialHint(id)
    if id == ALTERNATIVE_CONTROLS then
        show()
    elseif id == MAIN_CONTINENT then
        showMainContinent()
    elseif HINTS[id] then
        showHint(HINTS[id])
    end
end

function init()
    g_ui.importStyle("tutorialhint")
    connect(g_game, {
        onTutorialHint = onTutorialHint,
        onGameEnd = hide,
    })
end

function terminate()
    disconnect(g_game, {
        onTutorialHint = onTutorialHint,
        onGameEnd = hide,
    })
    hide()
end
