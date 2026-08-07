-- Lacunas de framework dos modulos portados do RubinOT.
--
-- Sao funcoes que o corelib/C++ deles tem e o do mehah nao. Ficam aqui, e nao no compat
-- de cada modulo, porque ja sao tres modulos portados (game_helper, game_console,
-- game_actionbar) precisando das mesmas.
--
-- Tudo aqui e guardado por 'if not <fn>': se um dia o binding de verdade aparecer, ele
-- ganha.

-- ===== g_keyboard =====
--
-- Os tres so tem efeito no macOS, onde as teclas modificadoras viram simbolo (⌘⌥⌃⇧) e
-- pedem uma fonte com esses glifos. No Windows o combo ja e o texto final -- por isso a
-- versao deles tambem nao faz nada aqui.

local function isMacOs()
    return g_app and g_app.getOs and g_app.getOs() == 'mac' or false
end

if not g_keyboard.useSymbolFont then
    function g_keyboard.useSymbolFont(widget, font)
        if widget and isMacOs() then
            widget:setFont(font or 'verdanab-ttf-11')
        end
    end
end

if not g_keyboard.parseDisplayCombo then
    function g_keyboard.parseDisplayCombo(combo)
        -- no macOS desfaz os simbolos de volta para "Ctrl+A"; aqui ja chega assim
        return combo
    end
end

if not g_keyboard.setComboLabel then
    function g_keyboard.setComboLabel(widget, combo, font)
        if not widget then
            return
        end

        g_keyboard.useSymbolFont(widget, font)
        widget:setText(combo or '')
    end
end

-- ===== g_ui.getCustomInputWidget =====
--
-- No client deles um widget pode "prender" a entrada de teclado (a janela de gravar
-- hotkey usa isso: enquanto ela captura, o resto da UI ignora tecla). Nao ha equivalente
-- aqui, e nil e a resposta certa: significa 'ninguem esta capturando'.

if not g_ui.getCustomInputWidget then
    function g_ui.getCustomInputWidget()
        return nil
    end
end

-- ===== UIWidget:insertLuaCall / removeLuaCall =====
--
-- No engine deles isso registra um nome de callback para o C++ disparar no widget. Aqui
-- nao existe -- e nem o evento que o game_actionbar pede por ele ('onScreenPositionChange',
-- que o nosso UIWidget nao emite). Sem o stub, o assignMultiAction morria na chamada e o
-- setPosition logo abaixo nunca rodava: o painel de multi-acao nascia no canto da tela em
-- vez de junto do botao.
--
-- Consequencia aceita: o painel e posicionado uma vez, na abertura, e nao acompanha o
-- botao se a barra se mover depois (ele e transitorio, fecha no Escape/clique fora). O
-- 'onVisibilityChange', esse sim, o nosso engine dispara -- entao o painel continua se
-- destruindo junto com o botao.

if UIWidget and not UIWidget.insertLuaCall then
    function UIWidget:insertLuaCall()
    end

    function UIWidget:removeLuaCall()
    end
end

-- ===== UIItem / Item: tier e hash =====
--
-- O UIItem deles tem atalhos que caem no Item de dentro (getTier/setTier/setHash); o nosso
-- so expoe getTier/setTier no proprio Item, entao chamadas no widget morriam com
-- "attempt to call method 'getTier' (a nil value)".
--
-- O "hash" e a identidade de UMA instancia de item no servidor deles (distingue duas
-- espadas iguais). Nao existe aqui nem no Canary: string vazia e a resposta honesta, e o
-- preset de equipamento passa a casar por itemId + tier.

if UIItem and not UIItem.getTier then
    function UIItem:getTier()
        local item = self:getItem()

        return item and item:getTier() or 0
    end

    function UIItem:setTier(tier)
        local item = self:getItem()

        if item then
            item:setTier(tier)
        end
    end
end

if UIItem and not UIItem.setHash then
    function UIItem:setHash()
    end

    function UIItem:getItemHash()
        return ''
    end
end

if Item and not Item.getItemHash then
    function Item:getItemHash()
        return ''
    end

    function Item:setHash()
    end
end

-- ===== g_mouse.updateGrabber =====
--
-- Re-registro do grabber de mouse deles; o nosso fluxo de arrastar nao precisa.

if not g_mouse.updateGrabber then
    function g_mouse.updateGrabber()
    end
end
