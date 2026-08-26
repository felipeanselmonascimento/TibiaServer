-- Lacunas de engine que so podem ser definidas DEPOIS do corelib do RubinOT:
-- o keyboard.lua deles comeca com `g_keyboard = {}`, entao stub anterior morre.
-- Carregado pelo init.lua logo apos ensureModuleLoaded('corelib').

-- combo "reservado" e' conceito do engine deles (teclas que a UI nao pode roubar);
-- aqui nenhum combo e' reservado
if not g_keyboard.unreservedCombo then
    function g_keyboard.unreservedCombo()
        return true
    end
end

-- ===== UIRealMinimap =====
--
-- No engine deles e' classe C++ (minimapa real do game_realminimap). Aqui vira
-- classe Lua sobre o nosso UIMinimap; o gamelib/ui/uirealminimap.lua deles pendura
-- os metodos em cima.

if not UIRealMinimap then
    UIRealMinimap = extends(UIMinimap, 'UIRealMinimap')

    -- A superficie inteira do widget deles: regioes recortadas do mapa real,
    -- cruz de posicao, separador de andar, eventos de mouse por area. Nada disso
    -- existe aqui (nem a arte das regioes), entao ficam no-op ate o
    -- g_realMinimap virar subsistema de verdade. O que NAO pode e' faltar: o
    -- game_huntfinder monta esse mapa no onGameStart, e o erro calava todo
    -- modulo conectado depois dele na fila do sinal.
    local noop = {
        'addCustomMouseEvent', 'resetCustomMouseEvent', 'hideCross',
        'setCrossPosition', 'setLevelSeparator', 'setSelectedCity',
        'setCurrentView', 'setDrawRegions', 'setDrawWaypoints',
        'clearRoutePath', 'addWidget', 'removeWidget'
    }

    for _, name in ipairs(noop) do
        if not UIRealMinimap[name] then
            UIRealMinimap[name] = function() end
        end
    end

    -- tipados: o chamador usa o retorno
    function UIRealMinimap:hasClickedRegion()
        return false
    end
end

-- getAreaNameById fica FORA do bloco acima: desde que o UIRealMinimap virou
-- classe C++ (huntfinder) o bloco inteiro e' pulado, mas este metodo nunca foi
-- bindado no C++ -- no RubinOT ele le nome/respawn do map.dat deles. Aqui delega
-- para g_things.getAreaNameById, que le a tabela RubinotMapAreas (gerada do
-- map.dat). Sem isto, clicar numa regiao do mapa da cyclopedia estourava o
-- callback (realmap.lua) e o painel Subarea nem era rolado para a vista.
if not UIRealMinimap.getAreaNameById then
    function UIRealMinimap:getAreaNameById(id)
        if g_things.getAreaNameById then
            return g_things.getAreaNameById(id)
        end

        return '', ''
    end
end

-- ===== table.remove_if (compat REVERSA) =====
--
-- O corelib do RubinOT nao tem, mas o NOSSO modulelib (controller/watchlist, que
-- continua nosso) usa. Remove da lista todo item que o predicado aprovar.

if not table.remove_if then
    function table.remove_if(t, predicate)
        for i = #t, 1, -1 do
            if predicate(t[i], i) then
                table.remove(t, i)
            end
        end

        return t
    end
end

-- ===== adaptacao do g_http =====
--
-- O C++ deles entrega a resposta como TABELA ({body=..., error=...}); o nosso
-- entrega o corpo como STRING (protocolhttp.cpp: onPost(op, url, error, body)).
-- Sem isto o handler deles le response.body de uma string, ve corpo vazio e o
-- callback do login recebe nil -- mesmo com o server respondendo 200.

do
    local origOnGet = g_http.onGet
    local origOnPost = g_http.onPost

    if origOnGet then
        g_http.onGet = function(op, url, err, body)
            if type(body) == 'string' then
                body = { body = body, error = err }
            end

            return origOnGet(op, url, err, body)
        end
    end

    if origOnPost then
        g_http.onPost = function(op, url, err, body)
            if type(body) == 'string' then
                body = { body = body, error = err }
            end

            return origOnPost(op, url, err, body)
        end
    end
end

-- ===== sonda de login para teste headless =====
--
-- Com ELYSERA_PROBE_LOGIN=email:senha no ambiente, dispara o doLogin do
-- client_login sozinho apos o boot -- e' como os testes automatizados logam sem
-- clicar na UI (o fluxo do launcher de producao vira' depois).

do
    local probe = os.getenv('ELYSERA_PROBE_LOGIN')

    if probe and probe ~= '' then
        -- ELYSERA_PROBE_LOGIN=hit: loga quem esta sob o ponto do botao LOGIN
        -- (diagnostico de overlay roubando clique)
        if probe == 'hit' then
            scheduleEvent(function()
                local root = g_ui.getRootWidget()
                local size = root:getSize()
                local x = math.floor(size.width * 0.4994)
                local y = math.floor(size.height * 0.655)
                local w = root:recursiveGetChildByPos({ x = x, y = y }, false)

                g_logger.error(('probe-hit: ponto %d,%d'):format(x, y))

                while w do
                    g_logger.error(('probe-hit: id=%s class=%s phantom=%s enabled=%s onClick=%s onMouseRelease=%s'):format(
                        tostring(w:getId()), w:getClassName(), tostring(w:isPhantom()), tostring(w:isEnabled()),
                        type(w.onClick), type(w.onMouseRelease)))
                    w = w:getParent()
                end
            end, 8000)
            return
        end

        -- ELYSERA_PROBE_LOGIN=locktrace: loga toda chamada de setInputLockWidget
        if probe == 'locktrace' then
            local nativeSetLock = g_ui.setInputLockWidget

            g_ui.setInputLockWidget = function(widget)
                local id = widget and (widget.getId and widget:getId() or '?') or 'nil'
                g_logger.error(('locktrace: setInputLockWidget(%s) de %s'):format(
                    tostring(id), debug.traceback('', 2):gsub('\n', ' | '):sub(1, 300)))

                return nativeSetLock(widget)
            end
            return
        end

        -- ELYSERA_PROBE_LOGIN=unlock: solta o input lock e instala o trace do
        -- botao (diagnostico: lock preso engolindo cliques)
        if probe == 'unlock' then
            scheduleEvent(function()
                g_ui.setInputLockWidget(nil)
                g_logger.error('probe-unlock: lock solto')

                local btn = g_ui.getRootWidget():recursiveGetChildById('loginButton')

                if btn then
                    local oldClick = btn.onClick
                    btn.onClick = function(...)
                        g_logger.error('probe-unlock: onClick!')
                        return oldClick and oldClick(...)
                    end
                end
            end, 8000)
            return
        end

        -- ELYSERA_PROBE_LOGIN=trace: embrulha os eventos do loginButton com log
        -- para ver o que um clique REAL entrega
        if probe == 'trace' then
            scheduleEvent(function()
                local root = g_ui.getRootWidget()
                local btn = root:recursiveGetChildById('loginButton')

                if not btn then
                    g_logger.error('probe-trace: loginButton nao achado')
                    return
                end

                local oldClick = btn.onClick
                btn.onClick = function(...)
                    g_logger.error('probe-trace: onClick!')
                    return oldClick and oldClick(...)
                end

                local oldPress = btn.onMousePress
                btn.onMousePress = function(...)
                    g_logger.error('probe-trace: onMousePress')
                    if oldPress then
                        return oldPress(...)
                    end
                end

                local oldRelease = btn.onMouseRelease
                btn.onMouseRelease = function(...)
                    g_logger.error('probe-trace: onMouseRelease')
                    if oldRelease then
                        return oldRelease(...)
                    end
                end

                g_logger.error('probe-trace: instalado')
            end, 8000)
            return
        end

        -- ELYSERA_PROBE_LOGIN=ui: chama doLogin() SEM argumentos, exercitando o
        -- caminho do clique no botao (le e-mail/senha dos campos lembrados)
        if probe == 'ui' then
            scheduleEvent(function()
                local login = modules.client_login

                if login and login.EnterGame then
                    g_logger.error('probe-ui: doLogin() sem args')
                    login.EnterGame.doLogin()
                    g_logger.error('probe-ui: doLogin() retornou')
                end
            end, 6000)
            return
        end

        local email, password = probe:match('^([^:]+):(.+)$')

        if email then
            scheduleEvent(function()
                local login = modules.client_login

                if login and login.EnterGame then
                    g_logger.info('probe: doLogin ' .. email)
                    login.EnterGame.doLogin(email, password)
                else
                    g_logger.error('probe: client_login indisponivel')
                end
            end, 6000)

            -- segundo estagio: entrar no mundo com o personagem selecionado da
            -- character list (ELYSERA_PROBE_ENTER=1)
            if os.getenv('ELYSERA_PROBE_ENTER') == '1' then
                scheduleEvent(function()
                    local login = modules.client_login

                    if login and login.CharacterList and login.CharacterList.isVisible() then
                        g_logger.info('probe: CharacterList.doLogin')
                        login.CharacterList.doLogin()
                    else
                        g_logger.error('probe: character list nao visivel')
                    end
                end, 14000)
            end
        end
    end
end

-- ===== UISpellPreview =====
--
-- Widget C++ deles que renderiza o preview animado de magia no tooltip. Deixou de
-- ser stub: implementado em Lua sobre UICreature/UIEffect/UIMissile/UIItem.

dofile('/uispellpreview')

-- ===== UICreatureButtonList / UIRealCreatureButton =====
--
-- Classes C++ deles (a lista de criaturas e a linha de cada criatura). Deixaram de
-- ser stub: implementadas em Lua em gamelib/ui/uicreaturebuttonlist.lua e
-- gamelib/ui/uirealcreaturebutton.lua, que carregam junto com o resto do gamelib.

-- ===== g_settings: acessores extras (tabela Lua criada pelo settings.lua deles) =====

if not g_settings.setDefault then
    function g_settings.setDefault(key, value)
        if not g_settings.exists(key) then
            g_settings.set(key, value)
            return true
        end

        return false
    end
end

if not g_settings.getPoint then
    function g_settings.getPoint(key, default)
        local v = g_settings.getString(key)

        if not v or v == '' then
            return default
        end

        local x, y = v:match('^(-?%d+)%s+(-?%d+)$')

        if x then
            return { x = tonumber(x), y = tonumber(y) }
        end

        return default
    end
end

if not g_settings.getList then
    function g_settings.getList(key)
        return g_settings.getNode(key) or {}
    end

    function g_settings.setList(key, list)
        g_settings.setNode(key, list)
    end
end

if not g_settings.mergeNode then
    function g_settings.mergeNode(key, node)
        local current = g_settings.getNode(key) or {}

        for k, v in pairs(node) do
            current[k] = v
        end

        g_settings.setNode(key, current)
    end
end

-- ===== UIStatsBar =====
--
-- Widget C++ deles usado pelos estilos da topbar (data/styles/30-statsbar.otui).
-- Sem a classe, o loadUI('layouts/...') do game_topbar falha inteiro e a barra
-- de vida/mana do topo some. Emular sobre o UIProgressBar do corelib cobre o
-- contrato usado (setValue(value, min, max), setText, imagem). Este arquivo
-- roda depois do corelib, entao UIProgressBar ja existe aqui.

if not UIStatsBar and UIProgressBar then
    UIStatsBar = extends(UIProgressBar, 'UIStatsBar')

    -- O updateBackground herdado do UIProgressBar pinta com setBackgroundRect (cor
    -- de fundo), e essas barras nao usam cor: ou tem imagem propria (a de mana da
    -- topbar, que o topbar.lua troca por faixa de vida/mana) ou desenham o
    -- preenchimento num filho `bar` que o C++ deles redimensiona (StatsBarUp).
    -- Sem isso o unico retangulo que sobrava na barra de mana era o do
    -- onManaChange, em cima da LARGURA DO RECORTE (400 no layout default, 827 no
    -- large) -- e a barra ficava sempre nessa fracao do widget, cheia ou nao:
    -- 400/695 = 57% com a mana no maximo.
    function UIStatsBar.updateBackground(self)
        if not self:isOn() then
            return
        end

        local width = self:getWidth() - self.bgBorderLeft - self.bgBorderRight
        local height = self:getHeight() - self.bgBorderTop - self.bgBorderBottom
        -- nunca zero: retangulo invalido faz o UIWidget desenhar a imagem INTEIRA
        -- (uiwidgetimage.cpp so redimensiona quando m_imageRect e' valido)
        local filled = math.max(math.round(self:getProgress() * width), 1)

        local bar = self:getChildById('bar')

        if bar then
            bar:setWidth(filled)
        end

        self:setImageRect({
            x = self.bgBorderLeft,
            y = self.bgBorderTop,
            width = filled,
            height = height
        })
    end
end

-- ===== KeyboardPrimaryModifier (bit 16) =====
--
-- O engine mehah liga o bit 16 (Primary = Ctrl no Windows) junto com o Ctrl
-- em getKeyboardModifiers. O engine do RubinOT nao tem esse bit, e os modulos
-- deles comparam por IGUALDADE (== KeyboardCtrlModifier): com Ctrl vinha 17,
-- nada casava e, por exemplo, Ctrl+clique nunca abria o menu de contexto.
-- Mascarar aqui conserta todos os call sites de uma vez.

do
    local nativeGetModifiers = g_keyboard.getModifiers

    function g_keyboard.getModifiers()
        return bit32.band(nativeGetModifiers(), 15)
    end
end

-- ===== Moldura do alvo (atacar / seguir) =====
--
-- O nosso C++ ja' desenha a moldura em volta da criatura
-- (Creature::showStaticSquare -> creature.cpp, addBoundingRect de 2 px) e os dois
-- metodos estao bindados no Lua. So' que NINGUEM chamava: no engine deles quem
-- marca o alvo e' C++, entao os modulos portados nao tem esse handler e o
-- game_interface do mehah, que tinha, foi substituido. Resultado: clicar em
-- atacar nao desenhava nada em volta do monstro.
--
-- Vermelho para o alvo de ataque e verde para o de seguir, como no Tibia.

do
    local ATTACK_COLOR = '#ff0000'
    local FOLLOW_COLOR = '#00ff00'

    local function markTarget(creature, oldCreature, color)
        if oldCreature then
            pcall(function() oldCreature:hideStaticSquare() end)
        end

        if creature then
            pcall(function() creature:showStaticSquare(color) end)
        end
    end

    connect(g_game, {
        onAttackingCreatureChange = function(creature, oldCreature)
            markTarget(creature, oldCreature, ATTACK_COLOR)
        end,

        onFollowingCreatureChange = function(creature, oldCreature)
            markTarget(creature, oldCreature, FOLLOW_COLOR)
        end
    })
end

-- ===== Quest log: tick fantasma em quest line sem missao =====
--
-- O mods/game_questlog (bytecode do RubinOT) so sincroniza o checkbox
-- "Show in quest tracker" quando uma MISSAO ganha foco (onMissionListFocus);
-- quest line sem missao iniciada nao foca nada e o checkbox fica exibindo o
-- estado da quest ANTERIOR — o tick "anda" com a navegacao (visto no Agoravai,
-- 2026-08-26: Newhaven tickada contaminava Forgotten Knowledge/Dangerous
-- Depths, e Cults of Tibia destickava os tres). Quando o quest line chega com
-- a lista vazia, limpa e desabilita o checkbox em silencio — o proprio mod
-- reabilita no proximo foco de quest line com missao (onQuestListFocus).
--
-- A conexao e adiada para o primeiro onGameStart de proposito: o handler do
-- mod (que reconstroi a lista de missoes) precisa rodar ANTES deste, e o mod
-- ainda nem carregou quando este arquivo executa.

do
    local hooked = false
    connect(g_game, {
        onGameStart = function()
            if hooked then
                return
            end
            hooked = true
            connect(g_game, {
                onQuestLine = function(questId, missions)
                    if missions and #missions > 0 then
                        return
                    end
                    local win = rootWidget and rootWidget:recursiveGetChildById("questLogWindow")
                    local checkbox = win and win:recursiveGetChildById("showInTracker")
                    if not checkbox then
                        return
                    end
                    checkbox:setChecked(false, true)
                    checkbox:setEnabled(false)
                end
            })
        end
    })
end
