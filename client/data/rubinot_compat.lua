-- Lacunas de ENGINE para a arvore de modulos do RubinOT rodar no nosso C++ (mehah).
--
-- Carregado pelo init.lua ANTES de qualquer modulo: o proprio corelib deles ja chama
-- insertLuaCall e g_resources.getLayout no load. So entra aqui o que no client deles
-- e' bind C++; o que o corelib/gamelib deles define em Lua (LoadedPlayer,
-- loadJsonStruct, comma_value, useSymbolFont...) fica com eles.
--
-- Tudo guardado por 'if not': quando um bind de verdade nascer no C++, ele ganha.

-- ===== UIWidget:insertLuaCall / removeLuaCall =====
--
-- No engine deles registra callback para o C++ disparar no widget; aqui nao existe.
-- O corelib deles chama em quase todo widget de ui/.

if UIWidget and not UIWidget.insertLuaCall then
    function UIWidget:insertLuaCall()
    end

    function UIWidget:removeLuaCall()
    end
end

-- ===== UIWidget: sons e camadas de imagem =====
--
-- Som de clique por id dos assets deles (UIButton.create chama para TODO botao;
-- sem stub nenhum botao nasce), sons avulsos de janela, shader por widget e
-- visibilidade de camada de imagem (uiprogressbarsd). Som/shader de UI e' C++ futuro.

if UIWidget and not UIWidget.setClickSound then
    function UIWidget:setClickSound()
    end

    function UIWidget:addSound()
    end

    function UIWidget:setImageShader()
    end

    function UIWidget:setImageVisible()
    end
end

-- ===== UIItem:setPriceable =====
--
-- Marca o item como "mostravel com preco" no tooltip deles.

if UIItem and not UIItem.setPriceable then
    function UIItem:setPriceable()
    end
end

-- ===== tovar =====
--
-- Bind deles que converte string para "var" de estilo (fonte, cor). Os usos que
-- importam passam o valor ja pronto; identidade cobre.

if not tovar then
    function tovar(v)
        return v
    end
end

-- ===== g_extras =====
--
-- Flags de desenvolvimento do engine deles. API real (do bytecode do settings):
-- getAll() -> lista de defs, get(nome) -> valor, set(nome, valor). Guardado em
-- memoria; sem persistencia (sao toggles de debug).

if not g_extras then
    local extrasValues = {}

    g_extras = {
        getAll = function()
            return {}
        end,
        get = function(name)
            return extrasValues[name] or false
        end,
        set = function(name, value)
            extrasValues[name] = value
        end
    }
end

-- ===== GameInfo =====
--
-- Info do jogo que o engine deles injeta (versao do client, nome da moeda).
-- Valores da Elysera: protocolo 15.25 do Canary 3.6.1.

if not GameInfo then
    GameInfo = {
        version = 1525,
        strVersion = '15.25',
        CoinName = 'Tibia Coins'
    }
end

-- ===== g_game.loginWorld devolve sucesso =====
--
-- O nosso C++ e' void; o login.lua deles testa o retorno e, com nil, mostra
-- "Couldn't authenticate" e CANCELA a conexao que tinha acabado de abrir.

if g_game and g_game.loginWorld then
    local nativeLoginWorld = g_game.loginWorld

    g_game.loginWorld = function(...)
        local ok, err = pcall(nativeLoginWorld, ...)

        if not ok then
            g_logger.error('loginWorld: ' .. tostring(err))
            return nil
        end

        return true
    end
end

-- ===== g_game: a superficie de protocolo deles (159 funcoes a mais) =====
--
-- O protocolo do RubinOT tem ~159 g_game.* que o nosso C++ nao tem (request*,
-- send*, doThing...). As que devolvem valor ganham implementacao honesta aqui;
-- TODAS as outras caem num auto-stub por metatable que loga uma vez por nome
-- (g_logger.debug) e nao faz nada -- a lista real de pendencia sai do log.

if g_game and not g_game.doThing then
    -- curadas: chamadores usam o retorno
    function g_game.getClientProtocolVersion(version)
        return version
    end

    function g_game.getSupportedClients()
        return { 1525 }
    end

    function g_game.isOfficialTibia()
        return false
    end

    function g_game.isRecord()
        return false
    end

    function g_game.getLocalPlayerName()
        local player = g_game.getLocalPlayer()

        return player and player:getName() or ''
    end

    function g_game.getVocationName()
        return ''
    end

    function g_game.getVocationNameBase()
        return ''
    end

    local worldId = 0

    function g_game.getWorldId()
        return worldId
    end

    function g_game.setWorldId(id)
        worldId = id or 0
    end

    function g_game.setStringVersion()
    end

    function g_game.isInBlacklist()
        return false
    end

    function g_game.isInCinematicView()
        return false
    end

    function g_game.isNpcOrSafeFight()
        return false
    end

    function g_game.isFlaskRemoveEnabled()
        return false
    end

    function g_game.canUseExivaRestrictions()
        return false
    end

    function g_game.getUnsortedCyclopediaItems()
        return {}
    end

    function g_game.getBoostedAreas()
        return {}
    end

    function g_game.getTransferableTibiaCoins()
        return 0
    end

    -- todo o resto: no-op logado uma vez
    local warned = {}
    local mt = getmetatable(g_game)

    if not mt then
        mt = {}
        setmetatable(g_game, mt)
    end

    local oldIndex = mt.__index

    mt.__index = function(t, key)
        if oldIndex then
            local v
            if type(oldIndex) == 'function' then
                v = oldIndex(t, key)
            else
                v = oldIndex[key]
            end
            if v ~= nil then
                return v
            end
        end

        if not warned[key] then
            warned[key] = true
            g_logger.debug('rubinot_compat: stub g_game.' .. tostring(key))
        end

        return function()
        end
    end
end

-- ===== auto-stub de singleton =====
--
-- Poe uma metatable que devolve funcao no-op para QUALQUER metodo ausente,
-- logando uma vez por nome -- a lista de pendencia real sai do log (debug).
-- Metodos que existem de verdade nao sao tocados.

local function autoStubSingleton(target, label)
    local warned = {}
    local mt = getmetatable(target)

    if not mt then
        mt = {}
        setmetatable(target, mt)
    end

    local oldIndex = mt.__index

    mt.__index = function(t, key)
        if oldIndex then
            local v
            if type(oldIndex) == 'function' then
                v = oldIndex(t, key)
            else
                v = oldIndex[key]
            end
            if v ~= nil then
                return v
            end
        end

        if not warned[key] then
            warned[key] = true
            g_logger.debug('rubinot_compat: stub ' .. label .. '.' .. tostring(key))
        end

        return function()
        end
    end
end

-- ===== g_client / g_exitlag =====
--
-- g_client EXISTE aqui (singleton do app do mehah) mas nao tem os metodos de HUD
-- por criatura deles (clearHudConfigs etc.) -- auto-stub cobre os ausentes.
-- g_exitlag e' a integracao com o servico ExitLag; tabela vazia basta (connect()).

if g_client then
    autoStubSingleton(g_client, 'g_client')
else
    g_client = {}
    autoStubSingleton(g_client, 'g_client')
end

if not g_exitlag then
    g_exitlag = {}
end

-- ===== versao suportada =====
--
-- O gamelib do mehah subia o teto de versao (setLastSupportedVersion) a partir da
-- lista de clients; o do RubinOT nao faz isso e o default do engine e' 740 -- o
-- setClientVersion(1525) do login deles estourava "not supported".

if g_gameConfig and g_gameConfig.setLastSupportedVersion then
    g_gameConfig.setLastSupportedVersion(1525)
end

-- ===== trackers: setters globais do engine deles =====

if not setBattlePassTrackerSortType then
    function setBattlePassTrackerSortType()
    end

    function setBattlePassTrackerMissionLimit()
    end

    function setBattlePassTrackerShowCompleted()
    end
end

-- ===== UIMinimap: modo de cor de party =====

if UIMinimap and not UIMinimap.setPartyColorMode then
    function UIMinimap:setPartyColorMode()
    end
end

-- ===== UIMap: toggles de desenho deles =====
--
-- O dataset do client_settings deles alterna ~19 camadas de desenho direto no map
-- panel. As que o nosso UIMap ja tem ficam; as ausentes viram no-op ate' ganharem
-- C++ (cada uma e' um recurso visual a portar).

if UIMap then
    local mapToggles = {
        'setDrawOwnHealth', 'setDrawTexts', 'setDrawNpcIcon', 'setDrawHarmonyBar',
        'setDrawHealthBars', 'setDrawHealthBarsOnTop', 'setDrawHUDStatus',
        'setDrawLights', 'setDrawManaBar', 'setDrawMarks', 'setDrawNames',
        'setDrawOtherHUD', 'setDrawOwnBars', 'setDrawOwnHUD', 'setDrawOwnManaBar',
        'setDrawOwnManaShieldBar', 'setDrawOwnName', 'setDrawPlayerBars',
        'setFloorFading', 'setHarmonyLeftDraw', 'setCinematicView'
    }

    for _, name in ipairs(mapToggles) do
        if not UIMap[name] then
            UIMap[name] = function()
            end
        end
    end
end

-- ===== UIWidget:setActionId / getActionId =====
--
-- Identificador de acao que o engine deles guarda no widget (cyclopedia, icones
-- de condicao). Guardado em campo Lua.

if UIWidget and not UIWidget.setActionId then
    function UIWidget:setActionId(id)
        self._rubinotActionId = id
    end

    function UIWidget:getActionId()
        return self._rubinotActionId or 0
    end
end

-- ===== UIWidget:setRichText / setShadow =====
--
-- Rich text (markup de cor/imagem inline) e' C++ deles; cair para texto puro
-- mantem o conteudo legivel ate' portarmos. setShadow e' sombra de texto.

if UIWidget and not UIWidget.setRichText then
    function UIWidget:setRichText(text)
        self:setText(text or '')
    end

    function UIWidget:setShadow()
    end
end

-- Sombra de texto (tooltip.lua), marcas e arcos de vida/mana no mapa
-- (dataset.lua do client_settings) sao binds C++ deles sem equivalente aqui.
-- Sem o stub, o erro de Lua estoura dentro de callback C++ (tooltip no hover,
-- gamemap ao aplicar opcoes) e o unwind do LuaJIT chega a derrubar o client.

if UIWidget and not UIWidget.setShadowColor then
    function UIWidget:setShadowColor()
    end

    function UIWidget:setShadowOffset()
    end

    function UIWidget:setShadowOpacity()
    end
end

-- Toggles de HUD que o client_settings deles aplica no painel do mapa. Os que
-- existem nativos ficam na classe UIMap, que vem antes de UIWidget no lookup —
-- o stub em UIWidget so' e' alcancado quando o bind nao existe mesmo.
if UIWidget then
    local mapPanelToggles = {
        'setCanDrawMarks', 'setShowArcs', 'setCrosshairVisible',
        'setDrawHUDStatus', 'setDrawHarmonyBar', 'setDrawHealthBarsOnTop',
        'setDrawNpcIcon', 'setDrawOtherHUD', 'setDrawOwnBars', 'setDrawOwnHUD',
        'setDrawOwnHealth', 'setDrawOwnName', 'setDrawPlayerBars',
        'setDrawMarks', 'setHarmonyLeftDraw'
    }

    for _, name in ipairs(mapPanelToggles) do
        if not UIWidget[name] then
            UIWidget[name] = function()
            end
        end
    end
end

-- ===== UIItem:setItemShader =====

if UIItem and not UIItem.setItemShader then
    function UIItem:setItemShader()
    end
end

-- ===== UIWidget:recursiveFocus =====

if UIWidget and not UIWidget.recursiveFocus then
    function UIWidget:recursiveFocus(reason)
        self:focus()
    end
end

-- ===== UIItem:setPriceOffset =====

if UIItem and not UIItem.setPriceOffset then
    function UIItem:setPriceOffset()
    end
end

-- ===== UIItem / Item: tier e hash =====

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

-- ===== g_dispatcher com descricao =====
--
-- No engine deles addEvent/scheduleEvent/cycleEvent recebem uma DESCRICAO como 1o
-- argumento (o globals.lua deles monta "arquivo:linha" para profiling). No nosso
-- essas sao as variantes *Ex; o wrapper roteia pelo tipo do 1o argumento.

do
    local nativeAddEvent = g_dispatcher.addEvent
    local nativeScheduleEvent = g_dispatcher.scheduleEvent
    local nativeCycleEvent = g_dispatcher.cycleEvent

    function g_dispatcher.addEvent(a, b, c)
        if type(a) == 'string' then
            return g_dispatcher.addEventEx(a, b)
        end

        return nativeAddEvent(a, b)
    end

    function g_dispatcher.scheduleEvent(a, b, c)
        if type(a) == 'string' then
            return g_dispatcher.scheduleEventEx(a, b, c or 0)
        end

        return nativeScheduleEvent(a, b)
    end

    function g_dispatcher.cycleEvent(a, b, c)
        if type(a) == 'string' then
            return g_dispatcher.cycleEventEx(a, b, c or 0)
        end

        return nativeCycleEvent(a, b)
    end
end

-- ===== bit32 =====
--
-- O engine deles expoe a API bit32 (Lua 5.2); o LuaJIT traz a biblioteca 'bit'.
-- O keyboard.lua deles usa no combo de teclas.

if not bit32 then
    local ok, bitlib = pcall(require, 'bit')

    if ok and bitlib then
        bit32 = {
            band = bitlib.band,
            bor = bitlib.bor,
            bxor = bitlib.bxor,
            bnot = bitlib.bnot,
            lshift = bitlib.lshift,
            rshift = bitlib.rshift,
            arshift = bitlib.arshift
        }
    end
end

-- ===== modules =====
--
-- No nosso corelib antigo era `modules = package.loaded`; o corelib deles nao
-- define porque no engine deles vem do C++. O fallback por g_modules resolve o
-- modulo DURANTE o proprio load (o background.lua deles referencia
-- modules.client_login de dentro do client_login).

if not modules then
    modules = setmetatable(package.loaded, {
        __index = function(_, name)
            local module = g_modules.getModule(name)

            -- so' devolve o sandbox de modulo CARREGADO: os guards `if modules.x`
            -- do codigo deles dependem de nil para modulo ausente/ainda nao pronto
            if module and module.isLoaded and module:isLoaded() then
                return module:getSandbox()
            end

            return nil
        end
    })
end

-- ===== m_interface / m_settings =====
--
-- O engine deles injeta os dois no sandbox de todo modulo. Aqui viram globais com
-- resolucao preguicosa (client_settings e' mod, carrega tarde).

if not m_interface then
    m_interface = setmetatable({}, {
        __index = function(_, key)
            local interface = modules.game_interface

            return interface and interface[key]
        end
    })
end

if not m_settings then
    m_settings = setmetatable({}, {
        __index = function(_, key)
            local settings = modules.client_settings

            return settings and settings[key]
        end
    })
end

-- ===== tosize =====
--
-- Bind C++ deles: "L A" -> tabela de tamanho.

if not tosize then
    function tosize(str)
        local w, h = tostring(str):match('^%s*(-?%d+)%s+(-?%d+)%s*$')

        return { width = tonumber(w) or 0, height = tonumber(h) or 0 }
    end
end

-- ===== g_resources =====
--
-- "layouts" sao skins inteiras (/layouts/<nome>/); sem o sistema, string vazia = o
-- caminho "usa /data/styles" do proprio client_styles deles.

if not g_resources.getLayout then
    function g_resources.getLayout()
        return ''
    end
end

-- ===== g_ui =====

if not g_ui.getCustomInputWidget then
    function g_ui.getCustomInputWidget()
        return nil
    end
end

-- marca "tecla consumida" do engine deles; o UIWindow.onKeyDown chama para TODO
-- Enter/Escape em janela -- sem o stub a excecao mata o resto do handler
if not g_ui.setCallEnterKey then
    function g_ui.setCallEnterKey()
    end

    function g_ui.setCallEscapeKey()
    end
end

if not g_ui.addDiagonalKey then
    function g_ui.addDiagonalKey()
    end

    function g_ui.removeDiagonalKey()
    end

    function g_ui.isDiagonalKey()
        return false
    end
end

if not g_ui.getActionTimer then
    function g_ui.getActionTimer()
        return 0
    end
end

if not g_ui.setDebugThingDrawing then
    function g_ui.setDebugThingDrawing()
    end
end

if not g_ui.getFocusedWidget then
    function g_ui.getFocusedWidget()
        local root = g_ui.getRootWidget()

        return root and root:getFocusedChild() or nil
    end
end

-- ===== g_mouse =====

if not g_mouse.updateGrabber then
    function g_mouse.updateGrabber()
    end
end

-- ===== g_app =====

if not g_app.isMobile then
    function g_app.isMobile()
        return g_platform.isMobile()
    end
end

if not g_app.isDevMode then
    function g_app.isDevMode()
        return false
    end
end

if not g_app.getAuthor then
    function g_app.getAuthor()
        return 'OTClient'
    end
end

if not g_app.quit then
    function g_app.quit()
        g_app.exit()
    end
end

if not g_app.onUpdateFinished then
    function g_app.onUpdateFinished()
    end
end

if not g_app.setSmooth then
    function g_app.setSmooth()
    end

    function g_app.setUpscaling()
    end
end

-- ===== g_crypt =====

if not g_crypt.md5Encode then
    function g_crypt.md5Encode(s)
        return ''
    end
end

-- (g_keyboard fica no rubinot_compat_post.lua: o keyboard.lua deles faz
-- `g_keyboard = {}` no load do corelib e apagaria qualquer stub daqui)

-- ===== g_logger =====

if not g_logger.getLastLog then
    function g_logger.getLastLog()
        return ''
    end
end

-- ===== g_adaptiveRenderer =====
--
-- Otimizador de render deles (nivel de qualidade adaptativo). Sem equivalente
-- aqui; o stub aceita o nivel e responde neutro para o painel de stats.

if not g_adaptiveRenderer then
    g_adaptiveRenderer = {
        setLevel = function() end,
        getLevel = function() return 0 end,
        getDebugInfo = function() return '' end
    }
end

-- ===== g_map: arcos de vida/mana e limites de efeito (C++ futuro) =====

if not g_map.setArcDistance then
    function g_map.setArcDistance()
    end

    function g_map.setArcOpacity()
    end

    function g_map.setArcStyle()
    end
end

if not g_map.setLimitEffects then
    function g_map.setLimitEffects()
    end

    function g_map.setUnlimitEffects()
    end

    function g_map.enableStackEffects()
    end

    function g_map.setShowMessageEnabled()
    end

    function g_map.setTextureTextEnabled()
    end
end

if not g_map.getAwareRange then
    function g_map.getAwareRange()
        -- range classico do protocolo: 15x11 tiles visiveis
        return { left = 8, right = 9, top = 6, bottom = 7, width = 18, height = 14 }
    end
end

if not g_map.getLimitEffects then
    function g_map.getLimitEffects()
        return 0
    end
end

-- ===== g_platform =====

if not g_platform.getMacAddresses then
    function g_platform.getMacAddresses()
        return {}
    end
end

if not g_platform.getUserName then
    function g_platform.getUserName()
        return 'player'
    end
end

-- (g_settings fica no rubinot_compat_post.lua: e' tabela Lua criada pelo corelib)

-- ===== g_things: catalogos dos assets deles (vazio = janela abre sem dados) =====

if not g_things.getMonsterList then
    function g_things.getMonsterList()
        return {}
    end

    function g_things.getMonsterByID()
        return nil
    end

    function g_things.getMonsterByName()
        return nil
    end

    function g_things.getHouseList()
        return {}
    end

    function g_things.getAreaById()
        return nil
    end

    function g_things.getAchievementList()
        return {}
    end

    function g_things.getItemByName()
        return nil
    end

    function g_things.getItemsPrice()
        return {}
    end

    function g_things.getMarketCategories()
        return {}
    end

    function g_things.getMarketCustomCategories()
        return {}
    end

    function g_things.getOutfitsEffectsOffsets()
        return {}
    end

    function g_things.setOutfitEffectOffset()
    end
end

-- ===== g_window =====

if not g_window.flash then
    function g_window.flash()
    end

    function g_window.restore()
    end

    function g_window.setBorderless()
    end

    function g_window.setUseNativeCursor()
    end

    function g_window.showNotification()
    end

    function g_window.releaseKey()
    end

    function g_window.showTextEditor()
    end
end

-- ===== g_shaders =====
--
-- xBR e' o upscale de sprite deles; false usa o header GLSL alternativo que o
-- proprio shaders.lua deles carrega. A API de criacao deles (nome, vertex,
-- fragment) vira a nossa (vertex fixo do engine).

if g_shaders and not g_shaders.isXbrSupported then
    function g_shaders.isXbrSupported()
        return false
    end
end

if g_shaders and not g_shaders.createShaderWithHeader then
    local nativeCreateShader = g_shaders.createShader

    function g_shaders.createShader(name, vertex, fragment)
        if type(vertex) == 'string' and fragment then
            g_shaders.createFragmentShader(name, fragment)
            return
        end

        nativeCreateShader(name, vertex)
    end

    function g_shaders.createShaderWithHeader(name, vertex, fragment, header)
        local path = fragment
        if not path:find('%.frag$') then
            path = path .. '.frag'
        end

        if not path:find('^/') then
            path = '/' .. path
        end

        local ok, code = pcall(g_resources.readFileContents, path)

        if not ok or not code or code == '' then
            g_logger.warning(('createShaderWithHeader: fragment "%s" nao encontrado, shader "%s" pulado'):format(fragment, name))
            return
        end

        g_shaders.createFragmentShaderFromCode(name, (header or '') .. code)
    end

    function g_shaders.createOutfitShader(name, vertex, fragment)
        g_shaders.createFragmentShader(name, fragment)
    end

    function g_shaders.addTexture(name, file)
        g_shaders.addMultiTexture(name, file)
    end
end
