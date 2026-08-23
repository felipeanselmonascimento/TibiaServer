-- "Alternative Controls" — a janela que ensina a andar, na chegada a Newhaven.
--
-- Nao usa opcode custom: o proprio protocolo tem a dica de tutorial (0xDC), que
-- o servidor dispara com `player:sendTutorial(id)` e o nosso client ja traduz
-- para o evento onTutorialHint (src/client/game.cpp:400). O id 1 e' o dos
-- controles — a numeracao vem dos nomes dos arquivos do client oficial
-- (hint_01_alternativecontrols).
--
-- So o id 1 tem janela aqui. Os outros hints do oficial (vocacoes, chegada ao
-- continente) existem como arte mas nao foram portados: se um deles chegar, a
-- dica e' ignorada em silencio, que e' melhor do que abrir uma janela vazia.

local ALTERNATIVE_CONTROLS = 1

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

function onTutorialHint(id)
    if id == ALTERNATIVE_CONTROLS then
        show()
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
