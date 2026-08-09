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

-- ===== g_resources.getLayout =====
--
-- O client deles tem "layouts" (skins inteiras em /layouts/<nome>/, com styles e
-- imagens proprios, escolhidas nas opcoes). O client_styles deles consulta isso para
-- decidir de onde importar os .otui. Nao temos o sistema: string vazia = sem layout,
-- que e exatamente o caminho "usa /data/styles" do proprio codigo deles.

if not g_resources.getLayout then
    function g_resources.getLayout()
        return ''
    end
end

-- ===== g_shaders.isXbrSupported =====
--
-- xBR e o filtro de upscale dos sprites (opcao "Smart Zoom" deles). O shaders.lua ja
-- carrega um header GLSL alternativo quando nao ha suporte; false usa esse caminho.

if g_shaders and not g_shaders.isXbrSupported then
    function g_shaders.isXbrSupported()
        return false
    end
end

-- ===== m_interface / m_settings globais =====
--
-- O engine deles injeta os dois no sandbox de TODO modulo. O corelib nao e'
-- sandboxed, entao definir aqui poe no _G e todo modulo enxerga pelo fallback do
-- sandbox. Os compat.lua por modulo (console/actionbar) continuam validos -- apenas
-- sombreiam com a mesma semantica.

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

-- ===== globais do corelib deles =====

-- LoadedPlayer: cache do player logado com isLoaded/getId; espelha g_game
if not LoadedPlayer then
    LoadedPlayer = {}

    function LoadedPlayer:isLoaded()
        return g_game.isOnline() and g_game.getLocalPlayer() ~= nil
    end

    function LoadedPlayer:getId()
        local player = g_game.getLocalPlayer()

        return player and player:getId() or 0
    end

    function LoadedPlayer:getPlayer()
        return g_game.getLocalPlayer()
    end
end

-- load/saveJsonStruct: estado por personagem em arquivos json no write dir
if not loadJsonStruct then
    function loadJsonStruct(path)
        if not g_resources.fileExists(path) then
            return {}
        end

        local ok, result = pcall(function()
            return json.decode(g_resources.readFileContents(path))
        end)

        if not ok or type(result) ~= 'table' then
            return {}
        end

        return result
    end

    function saveJsonStruct(path, data)
        local dir = path:match('^(.*)/[^/]+$')

        if dir and not g_resources.directoryExists(dir) then
            g_resources.makeDir(dir)
        end

        local ok, encoded = pcall(json.encode, data, 2)

        if ok then
            g_resources.writeFileContents(path, encoded)
        end
    end
end

-- tosize: converte "L A" para o formato de setSize
if not tosize then
    function tosize(str)
        local w, h = str:match('^%s*(-?%d+)%s+(-?%d+)%s*$')

        return { width = tonumber(w) or 0, height = tonumber(h) or 0 }
    end
end

-- convertSkillPercent: os tooltips de skill deles passam centesimos de porcento
if not convertSkillPercent then
    function convertSkillPercent(value)
        return string.format('%.2f', (tonumber(value) or 0) / 100)
    end
end

-- ===== Lote de engine: singletons que o client deles tem e o nosso nao =====
--
-- Levantado por diff: todo g_X.f() chamado nos modulos/mods do RubinOT que nao existe
-- nem nos binds C++ nem no Lua do corelib. Semantica de cada stub anotada; o que
-- ganhar bind de verdade passa na frente pelo guard 'if not'.

-- g_app: isMobile mora no g_platform aqui; quit e' exit; DevMode nao existe (o fluxo
-- dev nosso e' TIBIASERVER_DEV); smooth/upscaling sao filtros de video deles.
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

-- g_crypt: md5 do bug report deles
if not g_crypt.md5Encode then
    function g_crypt.md5Encode(s)
        return ''
    end
end

-- g_keyboard: combo "reservado" e' conceito do engine deles (teclas que a UI nao
-- pode roubar); aqui nenhum combo e' reservado
if not g_keyboard.unreservedCombo then
    function g_keyboard.unreservedCombo()
        return true
    end
end

-- g_logger: anexo de log do bug report
if not g_logger.getLastLog then
    function g_logger.getLastLog()
        return ''
    end
end

-- g_map: arcos de vida/mana desenhados pelo engine (o nosso game_healthcircle antigo
-- desenhava por UI; portar isso e' trabalho de C++ futuro) e limites de efeito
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

-- g_platform: identificacao de maquina do bug report / anti-mule deles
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

-- g_settings: acessores que o corelib deles tem a mais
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

-- g_things: catalogos que o servidor/assets deles expoe (bestiario, mercado, casas,
-- precos). Vazio = as janelas abrem sem dados; cada uma ganha vida quando o dado
-- correspondente existir do nosso lado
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

-- g_ui: teclas diagonais (andar em diagonal segurando duas setas) e utilidades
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

-- g_window: janela/atencao do SO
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

-- ===== API de shader do RubinOT =====
--
-- La: createShader(nome, vertex, fragment) / createShaderWithHeader(nome, vertex,
-- fragment, headerGLSL) / createOutfitShader(nome, vertex, fragment) /
-- addTexture(nome, arquivo).
--
-- Aqui: createFragmentShader(nome, arquivoFrag) com vertex FIXO do engine, e
-- createFragmentShaderFromCode para fonte ja montada. O vertex customizado deles e
-- ignorado -- os que importam sao passthrough; se algum efeito depender de vertex
-- proprio, e ai que se mexe no C++.

if g_shaders and not g_shaders.createShaderWithHeader then
    local nativeCreateShader = g_shaders.createShader

    -- (nome, vertex, fragment) deles; (nome, useFramebuffer) nosso -- o tipo do 2o
    -- argumento desambigua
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

        -- caminho relativo resolveria para dentro DESTE modulo (/corelib/...); e nem
        -- todo shader que o shaders.lua deles cita veio no acervo (ex.
        -- shaders/map/heat_distortion) -- faltar nao pode derrubar o modulo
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
