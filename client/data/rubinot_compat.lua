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

-- ===== UIWidget: sons e shader de imagem =====
--
-- Som de clique por id dos assets deles (UIButton.create chama para TODO botao;
-- sem stub nenhum botao nasce), sons avulsos de janela e shader por widget.
-- Som/shader de UI e' C++ futuro.

if UIWidget and not UIWidget.setClickSound then
    function UIWidget:setClickSound()
    end

    function UIWidget:addSound()
    end

    function UIWidget:setImageShader()
    end
end

-- No engine deles setChangeCursorImage e' de UIWidget; aqui so' UITextEdit tem
-- (que continua ganhando pela ordem de lookup). O initSortFields da Bosstiary
-- chama num checkbox -- sem o shim o handler do 0x73 morria no primeiro filtro
-- e a aba ficava vazia.
if UIWidget and not UIWidget.setChangeCursorImage then
    function UIWidget:setChangeCursorImage()
    end
end

-- O UICreature deles carrega o raceId da criatura mostrada (a Bosstiary grava no
-- widget e o checkbox de tracker/select de boss slot le de volta). Aqui e' so'
-- um campo no objeto -- LuaObject aceita campo arbitrario por instancia.
if UICreature and not UICreature.setRaceID then
    function UICreature:setRaceID(raceId)
        self._rubinotRaceId = raceId
    end

    function UICreature:getRaceID()
        return self._rubinotRaceId or 0
    end
end

-- ===== UIWidget:setImageVisible =====
--
-- AGORA E' BIND DE VERDADE no C++ (PropImageHidden; drawImage retorna cedo). O
-- fallback abaixo so' existe para binario antigo e nunca roda com o build atual.
--
-- NAO PODE SER NO-OP, que era como estava: o updateBackground das ProgressBarSD
-- tem piso de 1 px na largura do preenchimento e conta com setImageVisible(false)
-- para sumir com esse resto quando a barra esta em 0%. Sem esconder, o resto
-- continuava desenhado -- e como o preenchimento do cooldown de grupo e' branco
-- (/images/game/spells/progress.png, #F4F4F4), sobrava uma bolinha branca de 1x2
-- no rodape de cada um dos 10 icones da barra de cooldown, bem na divisa com o
-- topo do console.

if UIWidget and not UIWidget.setImageVisible then
    function UIWidget:setImageVisible(visible)
        if visible == false then
            if not self._rubinotHiddenImage then
                local source = self:getImageSource()

                if source and source ~= '' then
                    self._rubinotHiddenImage = source
                    self:setImageSource('')
                end
            end
        elseif self._rubinotHiddenImage then
            -- so' repoe se ninguem trocou a fonte enquanto estava escondida
            if self:getImageSource() == '' then
                self:setImageSource(self._rubinotHiddenImage)
            end

            self._rubinotHiddenImage = nil
        end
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

-- ===== tokformat =====
--
-- Bind deles registrado junto de torect/topoint (framework): formata numero
-- grande em milhares. Implementacao lida do rubinot_dx.exe (0x140d29de0):
-- divide por 1000.0 e formata "%.0fk" (arredonda, nao trunca). Usado pelo
-- capLabel do inventario (cap > 100000 -- GM tem cap infinita e caia aqui
-- toda sessao) e pelo HuntingAnalyser (formatMoney(tokformat(x), ",") --
-- o formatMoney do gamelib aceita string e poe separador so nos digitos).

if not tokformat then
    function tokformat(v)
        return string.format("%.0fk", v / 1000)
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
        CoinName = 'Elysera Coins'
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

-- id -> nome oficial das categorias do market (usado pelo getMarketCategories
-- e pela ponte do Supply Stash; declarado aqui em cima porque os dois blocos
-- que o usam ficam distantes)
local marketCategoryNames = {
    [1] = "Armors",
    [2] = "Amulets",
    [3] = "Boots",
    [4] = "Containers",
    [5] = "Decoration",
    [6] = "Food",
    [7] = "Helmets and Hats",
    [8] = "Legs",
    [9] = "Others",
    [10] = "Potions",
    [11] = "Rings",
    [12] = "Runes",
    [13] = "Shields",
    [14] = "Tools",
    [15] = "Valuables",
    [16] = "Ammunition",
    [17] = "Axes",
    [18] = "Clubs",
    [19] = "Distance Weapons",
    [20] = "Swords",
    [21] = "Wands and Rods",
    [22] = "Premium Scrolls",
    [23] = "Tibia Coins",
    [24] = "Creature Products",
    [25] = "Quivers",
    [26] = "Soul Cores",
    [27] = "Fist Weapons",
    [30] = "Gold",
    [31] = "Unassigned"
}

-- ===== g_app.isMobile: o modo mobile do RubinOT (app Android deles) =====
--
-- gameinterface/console/healthinfo/walking/... testam g_app.isMobile() em ~30
-- pontos (processMobileMapClick, gameLeftActions, zoom 9 + aware range 22x18,
-- console em modo mobile, scrollbars de 24px...). No engine deles e' C++; aqui
-- caia no auto-stub (nil = desktop sempre). Segue o g_platform (no browser: UA
-- do telefone, ou TIBIASERVER_MOBILE=1 via ?mobile na URL para testar no PC).
if g_app and not rawget(g_app, "isMobile") then
    local function isMobile()
        return g_platform.isMobile()
    end
    g_app.isMobile = isMobile
end

-- ===== g_game: a superficie de protocolo deles (159 funcoes a mais) =====
--
-- O protocolo do RubinOT tem ~159 g_game.* que o nosso C++ nao tem (request*,
-- send*, doThing...). As que devolvem valor ganham implementacao honesta aqui;
-- TODAS as outras caem num auto-stub por metatable que loga uma vez por nome
-- (g_logger.debug) e nao faz nada -- a lista real de pendencia sai do log.

if g_game and not g_game.doThing then
    -- ATENCAO: o auto-stub la' embaixo engole em SILENCIO tudo que nao estiver
    -- listado aqui (log so' em debug, que nao vai para o arquivo). Toda funcao
    -- que MANDA pacote precisa de shim explicito -- senao o recurso simplesmente
    -- nao acontece e nao ha' erro para investigar. Foi o caso do chat inteiro.

    -- Falar: o `sendTalkChannel` deles leva um 4o campo (`statement`, id da linha
    -- a que se responde) que o Canary nao tem. Sem este shim o ENTER do chat caia
    -- no no-op e nada era enviado -- nem balao sobre a cabeca, nem Nearby Chat.
    function g_game.sendTalkChannel(mode, channelId, message)
        g_game.talkChannel(mode, channelId, message)
    end

    -- Magia de hotkey/action bar: la' o texto vai junto da posicao alvo; aqui
    -- feitico e' fala comum e o servidor resolve o alvo.
    function g_game.talkOnPosition(message)
        g_game.talk(message)
    end

    -- Abrir container SEM parent (bp no slot do inventario, bau de depot no chao):
    -- todos os esquemas de controle do gameinterface chamam openContainer quando o
    -- item nao tem getParentContainer(). Sem este shim a chamada caia no auto-stub
    -- e o clique direito na bp/depot simplesmente nao fazia nada.
    function g_game.openContainer(item)
        g_game.open(item)
    end

    -- Stow no Supply Stash: o bind nosso e' stashStowItem(pos, itemId, count,
    -- stackpos, action) — e o count so entra no pacote quando action e' STOW_ITEM.
    function g_game.stowItem(position, itemId, stackpos, count)
        g_game.stashStowItem(position, itemId, count, stackpos, 0) -- SUPPLY_STASH_ACTION_STOW_ITEM
    end

    function g_game.stowItemContainerStack(action, position, itemId, stackpos)
        g_game.stashStowItem(position, itemId, 0, stackpos, action)
    end

    -- Supply Stash: o nosso parseSupplyStash dispara g_game.onSupplyStashEnter
    -- ({{itemId, amount}, ...}); o modulo deles (mods/game_stash) escuta
    -- onParseSupplyStash e espera objetos ricos. Sem esta ponte o clique no
    -- STASH do depot nao abria NADA: o pacote chegava e ninguem ouvia.
    -- ATENCAO: tem que ficar AQUI DENTRO (antes da metatable) — la fora o guard
    -- "not g_game.onSupplyStashEnter" e' sempre falso, o auto-stub responde por
    -- qualquer chave. marketValue (media do market, so ordenacao) nao existe
    -- aqui — 0; defaultValue e' o melhor preco de venda a NPC.
    function g_game.onSupplyStashEnter(stashItems)
        local entries = {}

        for _, stashItem in ipairs(stashItems or {}) do
            local itemId, amount = stashItem[1], stashItem[2]
            local thingType = g_things.getThingType(itemId, ThingCategoryItem)
            local marketData = thingType and thingType:getMarketData() or {}

            if not marketData.name or marketData.name == "" then
                -- sem nome de market (ex.: gold coin) cai no nome do appearances
                local thingName = thingType and thingType:getName() or ""

                marketData.name = thingName ~= "" and thingName or ("item " .. itemId)
            end

            marketData.categoryName = marketCategoryNames[marketData.category] or "Others"

            local npcSaleData = thingType and thingType:getNpcSaleData() or {}
            local defaultValue = 0

            for _, npc in ipairs(npcSaleData) do
                defaultValue = math.max(defaultValue, npc.buyPrice or 0)
            end

            table.insert(entries, {
                itemId = itemId,
                itemCount = amount,
                marketData = marketData,
                npcSaleData = npcSaleData,
                marketValue = 0,
                defaultValue = defaultValue
            })
        end

        signalcall(g_game.onParseSupplyStash, entries)
    end

    -- Market: lado de ENVIO inteiro. Os binds nossos sao leaveMarket/browseMarket/
    -- create/cancel/acceptMarketOffer; sem os shims todo o protocolo de envio do
    -- market caia no auto-stub — browse nunca ia ao servidor (offers eternamente
    -- vazias), criar/aceitar/cancelar oferta nao fazia nada.
    -- sendMarketAction(browseId, ...) deles = browseMarket: 1 = historico,
    -- 2 = minhas ofertas, 3 = item (com tier), iguais ao MARKETREQUEST_* do
    -- Canary. Tipo de oferta ja e' 0/1 (buy/sell) igual ao Canary.
    -- CUIDADO: o nosso Game::leaveMarket dispara onMarketLeave SINCRONO (no
    -- engine deles o evento viria do servidor) — e o t_market conecta
    -- onMarketLeave = hide, sendo que hide() chama sendMarketLeave: sem a guarda
    -- de reentrancia isso vira recursao infinita C++/Lua no login (onGameStart
    -- tambem e' hide) e o client morre de stack overflow, sem crash report.
    local inMarketLeave = false

    function g_game.sendMarketLeave()
        if inMarketLeave then
            return
        end

        inMarketLeave = true

        local ok, err = pcall(g_game.leaveMarket)

        inMarketLeave = false

        if not ok then
            g_logger.error("sendMarketLeave: " .. tostring(err))
        end
    end

    function g_game.sendMarketAction(action, browseType, tier)
        g_game.browseMarket(action, browseType or 0, tier or 0)
    end

    function g_game.sendMarketCreateOffer(offerType, itemId, tier, amount, price, anonymous)
        g_game.createMarketOffer(offerType, itemId, tier, amount, price, anonymous and 1 or 0)
    end

    function g_game.sendMarketCancelOffer(timestamp, counter)
        g_game.cancelMarketOffer(timestamp, counter)
    end

    function g_game.sendMarketAcceptOffer(timestamp, counter, amount)
        g_game.acceptMarketOffer(timestamp, counter, amount)
    end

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

    -- getWorldId/setWorldId saiu daqui: agora sao bind de verdade no C++ (Game::m_worldId)

    function g_game.setStringVersion()
    end

    -- fallback pre-load: o game_npctrade sobrescreve os tres da blacklist do
    -- quick sell (isInBlacklist/addToBlacklist/removeFromBlacklist) com a
    -- implementacao real, persistida por personagem em /characterdata/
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

    -- Precos de loot do lider para a party (aba Items da cyclopedia e
    -- PartyHuntAnalyser). O pacote nao existe no Canary; no-op explicito para a
    -- pendencia ser grepavel -- os precos custom continuam valendo localmente.
    function g_game.sendPartyLootPrice()
    end

    -- Inspecao de item por id (aba Items da cyclopedia manda tipo 3 =
    -- INSPECT_CYCLOPEDIA; o game_proficiency manda 4). O nosso bind chama
    -- inspectionObject -- sem o shim o pedido caia no auto-stub e o 0x76 com o
    -- "Basic Item Details" nunca era pedido ao servidor.
    function g_game.sendInspectionObject(inspectionType, itemId, itemCount)
        g_game.inspectionObject(inspectionType, itemId, itemCount or 0)
    end

    -- ===== Doacao de mapa / Improved Respawn Rate (aba Map da cyclopedia) =====
    --
    -- No engine deles isto e C++: o server empurra os totais por area e o preco, e
    -- doDonateMap manda a doacao. Aqui o transporte e extended opcode 113 (string,
    -- padrao huntfinder) tratado no MapDonate; estes getters so leem o cache
    -- que o opcode atualiza. `ElyseraMapBoost.areas[areaId] = {second = total}` para
    -- casar o acesso `.second` que o setImprovevedValue da cyclopedia faz.
    _G.ElyseraMapBoost = _G.ElyseraMapBoost or { price = 0, areas = {} }

    function g_game.getBoostedAreas()
        return _G.ElyseraMapBoost.areas
    end

    function g_game.getMapBoostPrice()
        return _G.ElyseraMapBoost.price or 0
    end

    -- doDonateMap: enviado ao server pelo game_mapdonate (registra o opcode 112).
    -- Fallback no-op aqui para o caso do modulo nao ter carregado ainda.
    function g_game.doDonateMap(areaId, amount)
        if _G.ElyseraDonateMap then
            _G.ElyseraDonateMap(areaId, amount)
        end
    end

    function g_game.getTransferableTibiaCoins()
        return 0
    end

    -- Experiencia por hora: no engine deles e' C++, e o auto-stub abaixo devolveria
    -- nil -- que estoura no `xpHour > 10000000` do HuntingAnalyser e, por tabela,
    -- derruba a fila inteira do onGameStart. A conta aqui e a definicao mesma:
    -- experiencia ganha desde o inicio da sessao dividida pelas horas corridas.
    -- Nao da para separar "raw" (sem bonus) sem dado do servidor, entao os dois
    -- devolvem o mesmo valor.
    local xpSession = { since = nil, experience = 0 }

    local function experiencePerHour()
        local player = g_game.getLocalPlayer()

        if not player then
            return 0
        end

        local experience = player:getExperience() or 0
        local now = g_clock.millis()

        -- primeira medida da sessao, ou personagem trocado (experiencia menor)
        if not xpSession.since or experience < xpSession.experience then
            xpSession.since = now
            xpSession.experience = experience

            return 0
        end

        local hours = (now - xpSession.since) / 3600000

        if hours <= 0 then
            return 0
        end

        return math.floor((experience - xpSession.experience) / hours)
    end

    function g_game.getHuntingHourExperience()
        return experiencePerHour()
    end

    function g_game.getHuntingHourRawExperience()
        return experiencePerHour()
    end

    -- Clicar/Alt-clicar em NPC (e a opcao "Talk" do menu de contexto) manda o
    -- ClientNPCTalk deles -- que e' o MESMO 0xEE do Canary (`parseGreet` ->
    -- `playerNpcGreet`, que faz o personagem dizer "hi" e ainda "trade"/"sail"
    -- conforme o balao do NPC). Nele isso e' bind de C++; aqui nao existia, e o
    -- auto-stub logo abaixo devolvia no-op: o clique nao dava erro nenhum, so'
    -- nao acontecia nada. Monta o pacote na mao (Protocol:send esta bindado).
    function g_game.sendNPCTalk(creatureId)
        if not creatureId then
            return
        end

        -- ATENCAO: NAO usar o `ClientNPCTalk` (0xEE) aqui, mesmo ele existindo dos dois
        -- lados. O `playerNpcGreet` do Canary nao manda so' "hi": para NPC com balao de
        -- troca ele emenda um "trade" no mesmo instante. O resultado e' que a saudacao
        -- do NPC -- a fala que traz as {palavras-chave} -- nunca aparece: vem direto a
        -- mensagem de venda, sem nada clicavel e sem acender os icones.
        -- Um "hi" falado da' exatamente o mesmo efeito (o proprio playerNpcGreet faz
        -- `internalCreatureSay(player, TALKTYPE_SAY, "hi")`) e deixa o NPC responder a
        -- saudacao dele.
        g_game.talk('hi')
    end

    function g_game.getAnalyserHourExperience()
        return experiencePerHour()
    end

    function g_game.getAnalyserHourRawExperience()
        return experiencePerHour()
    end

    -- Wheel of Destiny: os binds deles tem outro nome. `sendOpenDestinyWheel`
    -- caia no auto-stub abaixo e o pedido nunca chegava ao servidor -- o botao
    -- "Open Wheel of Destiny" nao fazia nada (mesmo caso do reward wall, ver
    -- game_sidebuttons). O nosso bind e' g_game.openWheel (ClientOpenWheel 0x61);
    -- a janela so' aparece quando o 0x5F volta com canView=1 (nivel 51+,
    -- promovido e premium -- canOpenWheel do Canary).
    function g_game.sendOpenDestinyWheel(playerId)
        g_game.openWheel(playerId or g_game.getLocalPlayer():getId())
    end

    -- Gem Atelier: o bind deles e' sendGemAtelierAction(action, a, b, c); o
    -- nosso e' g_game.gemAction(action, param, pos) (ClientWheelGemAction 0xE7).
    -- Nos usos do mod, a gema vem no 3o arg em Destroy(0)/SwitchDomain(2)/
    -- ToggleLock(3), no 2o em Reveal(1); ImproveGrade(4) manda
    -- (posicao, 0, usaFragmentoMenor). ATENCAO: no Canary o enum e'
    -- WheelFragmentType_t { Greater = 0, Lesser = 1 } -- validado em jogo
    -- 2026-08-15 (improve com byte 0 subiu o grade SUPREMO e cobrou o custo
    -- de greater fragment), entao "usaFragmentoMenor" vira 1, nao 0.
    function g_game.sendGemAtelierAction(action, a, b, c)
        if action == 1 then
            g_game.gemAction(1, a or 0, 0)
        elseif action == 4 then
            g_game.gemAction(4, c and 1 or 0, a or 0)
        else
            g_game.gemAction(action, b or 0, 0)
        end
    end

    -- ===== Highscores (mods/game_highscores) =====
    --
    -- No engine deles o pedido e' g_game.highscore(action, category, vocation,
    -- world, page, entriesPerPage[, worldTypes]) e a resposta dispara
    -- onHighscores ja mastigado: vocations/categories como mapa id->nome,
    -- entries SEM o loyalty title e selecao corrente junto. O nosso bind e'
    -- requestHighscore (com worldType/battlEye, que o Canary pula) e o parse
    -- do 0xB1 dispara onProcessHighscores com o layout cru -- e DESCARTA a
    -- selecao que o servidor ecoa, entao a ponte lembra o ultimo pedido para
    -- devolver categoria/vocacao selecionadas. Sem a ponte o botao abria a
    -- janela e o g_game.highscore caia no auto-stub: vazia, sem erro nenhum.
    local lastHighscoreRequest = { category = 0, vocation = 0xFFFFFFFF }

    function g_game.highscore(action, category, vocation, world, page, entriesPerPage)
        lastHighscoreRequest.category = tonumber(category) or 0
        lastHighscoreRequest.vocation = tonumber(vocation) or 0xFFFFFFFF

        g_game.requestHighscore(tonumber(action) or 0, lastHighscoreRequest.category,
                                lastHighscoreRequest.vocation, world or '', 0, 0,
                                tonumber(page) or 1, tonumber(entriesPerPage) or 20)
    end

    -- Direto no campo (connect ainda nao existe aqui -- e' do corelib): o
    -- callGlobalField do engine chama o campo, e um connect posterior encadeia
    -- por cima sem perder este handler. Precisa ficar ANTES da metatable pelo
    -- mesmo motivo do onSupplyStashEnter acima.
    function g_game.onProcessHighscores(serverName, world, worldType, battlEye, vocations, categories, page, totalPages, highscores, entriesTs)
        local vocationMap = { [0xFFFFFFFF] = '(all)' }

        for _, vocation in ipairs(vocations or {}) do
            vocationMap[vocation[1]] = vocation[2]
        end

        local categoryMap = {}

        for _, category in ipairs(categories or {}) do
            categoryMap[category[1]] = category[2]
        end

        -- tupla crua do parse: rank, name, loyaltyTitle, vocation, world, level,
        -- isPlayer, points -- o mod indexa sem o loyaltyTitle e testa o proprio
        -- [6] como booleano (0 e' truthy em Lua, tem que converter)
        local entries = {}

        for index, entry in ipairs(highscores or {}) do
            entries[index] = { entry[1], entry[2], entry[4], entry[5], entry[6], entry[7] == 1, entry[8] }
        end

        signalcall(g_game.onHighscores, { world }, world, vocationMap, lastHighscoreRequest.vocation,
                   categoryMap, lastHighscoreRequest.category, page, totalPages, entries, entriesTs)
    end

    -- ===== Exaltation Forge (mods/game_forge) =====
    --
    -- O engine parseia 0x86/0x87/0x8A/historia e dispara forgeData/onOpenForge/
    -- forgeResultData/onBrowseForgeHistory com TABELAS; o mod deles escuta
    -- onForgeInit/onForgeData/onForgeFusion/onForgeTransfer/onForgeHistory com
    -- args POSICIONAIS. Sem a ponte a janela abria so' pelo side button, vazia,
    -- e todo clique caia no auto-stub em silencio. Precisa ficar ANTES da
    -- metatable, como o onSupplyStashEnter acima.

    -- pedidos (mod -> engine): forgeRequest e' o bind C++ do 0xBF.
    -- 2 = dust->slivers, 3 = slivers->core, 4 = aumentar o limite de dust
    function g_game.sendForgeConverter(action)
        g_game.forgeRequest(action, false, 0, 0, 0, false, false)
    end

    function g_game.sendForgeFusion(convergence, itemId, tier, secondItemId, improveChance, tierLoss)
        g_game.forgeRequest(0, convergence and true or false, itemId, tier, secondItemId,
                            improveChance and true or false, tierLoss and true or false)
    end

    function g_game.sendForgeTransfer(convergence, itemId, tier, secondItemId)
        g_game.forgeRequest(1, convergence and true or false, itemId, tier, secondItemId, false, false)
    end

    function g_game.requestForgeHistory()
        g_game.sendForgeBrowseHistoryRequest(0)
    end

    -- 0x86 (config): classPrice[classe][2][tier] = preco de fusao em gold -- o
    -- server ja desloca o byte do tier em -1, que e' exatamente o indice que o
    -- mod usa (tier ATUAL do item). transferMap[tier] = exalted cores por tier.
    function g_game.forgeData(cfg)
        local classPrice = {}

        for _, class in ipairs(cfg.classPrices or {}) do
            local priceMap = {}

            for _, tierEntry in ipairs(class.tiers or {}) do
                priceMap[tierEntry.tier] = tierEntry.price
            end

            classPrice[class.classId] = { class.classId, priceMap }
        end

        local transferMap = {}

        for _, grade in ipairs(cfg.fusionGrades or {}) do
            transferMap[grade.tier] = grade.exaltedCores
        end

        local fusionPrices = {}

        for _, entry in ipairs(cfg.convergenceFusionPrices or {}) do
            fusionPrices[entry.tier] = entry.price
        end

        local transferPrices = {}

        for _, entry in ipairs(cfg.convergenceTransferPrices or {}) do
            transferPrices[entry.tier] = entry.price
        end

        signalcall(g_game.onForgeInit, classPrice, transferMap, fusionPrices, transferPrices,
                   cfg.dustPercent, cfg.dustToSliver, cfg.sliverToCore, cfg.dustPercentUpgrade,
                   cfg.maxDustLevel, cfg.maxDustCap, cfg.normalDustFusion,
                   cfg.convergenceDustFusion or 0, cfg.normalDustTransfer,
                   cfg.convergenceDustTransfer or 0, cfg.fusionChanceBase,
                   cfg.fusionChanceImproved, cfg.fusionReduceTierLoss)
    end

    -- 0x87 (abrir a forja): o mod quer listas planas {id, tier, count} e, nos
    -- transfers, o 4o campo como mapa id->count dos receptores daquele doador
    function g_game.onOpenForge(data)
        local fusion = {}

        for _, item in ipairs(data.fusionItems or {}) do
            fusion[#fusion + 1] = { item.id, item.tier, item.count }
        end

        local convergenceFusion = {}

        for _, slotItems in ipairs(data.convergenceFusion or {}) do
            for _, item in ipairs(slotItems) do
                convergenceFusion[#convergenceFusion + 1] = { item.id, item.tier, item.count }
            end
        end

        local function flattenTransfers(transfers)
            local list = {}

            for _, transfer in ipairs(transfers or {}) do
                local receivers = {}

                for _, receiver in ipairs(transfer.receivers or {}) do
                    receivers[receiver.id] = (receivers[receiver.id] or 0) + receiver.count
                end

                for _, donor in ipairs(transfer.donors or {}) do
                    list[#list + 1] = { donor.id, donor.tier, donor.count, receivers }
                end
            end

            return list
        end

        signalcall(g_game.onForgeData, fusion, convergenceFusion,
                   flattenTransfers(data.transfers), flattenTransfers(data.convergenceTransfers),
                   data.dustLevel)
    end

    -- 0x8A (resultado): fusion e transfer têm janelas separadas no mod. Para
    -- bonus 4..8 o parse C++ ja poe o item bonus em leftItemId/leftTier.
    function g_game.forgeResultData(result)
        if result.actionType == 1 then
            signalcall(g_game.onForgeTransfer, result.convergence, result.success,
                       result.leftItemId, result.leftTier, result.rightItemId, result.rightTier)
        else
            signalcall(g_game.onForgeFusion, result.convergence, result.success,
                       result.leftItemId, result.leftTier, result.rightItemId, result.rightTier,
                       result.bonus, result.leftItemId, result.leftTier, result.coreCount)
        end
    end

    -- historia: o mod so' quer a lista, como tuplas {timestamp, acao, texto}.
    -- O Canary stock manda o createdAt como getTimeMsNow() truncado em u32
    -- (data vira 1978); o fork ja manda segundos, mas a imagem do docker/VPS
    -- ainda e' stock — escolhe a leitura (segundos vs ms enrolado) que cai
    -- mais perto de agora. E a descricao vem com markup do client oficial
    -- (<ul><li><br>), que o mod nao renderiza — vira texto plano.
    local function forgeHistoryTimestamp(raw)
        local now = os.time()
        local wrap = 4294967296
        local k = math.floor((now * 1000 - raw) / wrap + 0.5)
        local fromMs = math.floor((k * wrap + raw) / 1000)

        if math.abs(raw - now) <= math.abs(fromMs - now) then
            return raw
        end

        return fromMs
    end

    function g_game.onBrowseForgeHistory(page, lastPage, historyCount, historyList)
        local entries = {}

        for index, entry in ipairs(historyList or {}) do
            local text = (entry.description or ""):gsub("<[^>]*>", " "):gsub("%s+", " ")

            text = text:match("^%s*(.-)%s*$") or text
            entries[index] = { forgeHistoryTimestamp(entry.createdAt), entry.actionType, text, entry.bonus }
        end

        signalcall(g_game.onForgeHistory, entries)
    end

    -- ===== Imbuement (mods/game_tibia_imbui + game_trackers) =====
    --
    -- O tracker de imbuement deles pede por requestImbuementTracker; o nosso
    -- bind e' imbuementDurations (mesmo pacote, 0xCD). Sem o shim o pedido
    -- caia no auto-stub e o painel do item imbuido nunca atualizava.
    function g_game.requestImbuementTracker(isOpen)
        g_game.imbuementDurations(isOpen and true or false)
    end

    function g_game.onCloseForgeCloseWindows()
        local forge = modules.game_forge

        if forge and forge.offlineForge then
            forge.offlineForge()
        end
    end

    -- ===== questTrackerFlags (Quest Tracker) =====
    --
    -- O "Show in quest tracker" do quest log, o menu de contexto do widget e o
    -- sync inicial do tracker falam por questTrackerFlags (bind C++ deles). Sem
    -- o shim TUDO caia no auto-stub: o clique no checkbox nao mandava pacote
    -- nenhum -- sem erro, sem log. O bind nosso e' o 0xD0 oficial; o 4o arg e' o
    -- byte extra do protocolo >=14.10 (o server consome e ignora).
    function g_game.questTrackerFlags(missionIds, autoTrackNewQuests, autoUntrackCompletedQuests)
        g_game.sendRequestTrackerQuestLog(missionIds or {},
            autoTrackNewQuests and true or false,
            autoUntrackCompletedQuests and true or false, 0x2A)
    end

    -- ===== updateLootContainer / removeLootContainer =====
    --
    -- A grafia deles para o pacote 0x90 (ClientLootContainer). Sem o shim os
    -- DOIS caminhos de quick loot caiam no auto-stub e nao mandavam nada:
    -- "Manage Loot containers" (mods/game_quickloot/quickloot.lua:249) e o
    -- "Enable/Disable auto loot" da pouch (game_interface ~1334).
    --
    -- Acoes 0-5 sao as do Canary e vao direto no bind nosso
    -- (openContainerQuickLoot). A 6 e' o ponto onde o server deles diverge: la'
    -- ela liga/desliga a auto loot da pouch, mas no Canary a 6 JA E'
    -- playerOpenManagedContainer (abrir o container de obtain). Tomar o numero
    -- quebraria um recurso oficial que funciona, entao a pouch fala por extended
    -- opcode 116 -- e assim tambem nao precisa de C++ novo.
    function g_game.updateLootContainer(action, category, pos, itemId, stackPos)
        if action == 6 then
            local protocol = g_game.getProtocolGame()

            if protocol then
                protocol:sendExtendedOpcode(116,
                    'set:' .. ((category or 0) > 0 and 1 or 0))
            end

            return
        end

        g_game.openContainerQuickLoot(action, category or 0, pos,
            itemId or 0, stackPos or 0, false)
    end

    -- limpar o container de uma categoria: acao 1 (loot) e 5 (obtain) do mesmo
    -- pacote. O `removeObtainContainer` era chamado pela janela
    -- (quickloot.lua:140) e nao existia em lugar nenhum: caia no auto-stub, e o
    -- X da coluna Obtain nao fazia nada -- sem erro, sem pacote.
    function g_game.removeLootContainer(category)
        g_game.openContainerQuickLoot(1, category or 0, { x = 65535, y = 0, z = 0 },
            0, 0, false)
    end

    function g_game.removeObtainContainer(category)
        g_game.openContainerQuickLoot(5, category or 0, { x = 65535, y = 0, z = 0 },
            0, 0, false)
    end

    -- ===== updateLootWhiteList (a lista de itens do quick loot) =====
    --
    -- A grafia deles para o 0x91 (ClientQuickLootBlackWhitelist). Sem o shim os
    -- CINCO pontos que mexem na lista caiam no auto-stub: onGameStart
    -- (quickloot.lua start/reloadLootWhiteList), troca de aba
    -- (onSelectionChange), "Add to Loot List" (addToQuickLoot) e a remocao
    -- (removeItemInList). A lista era gravada so' no
    -- /characterdata/<id>/lootBlackWhitelist.json e NUNCA chegava ao servidor,
    -- que seguia com `quickLootListItemIds` vazio -- e com a lista vazia o
    -- Canary nao filtra nada (game.cpp ~3919), entao a auto loot recolhia TUDO
    -- mesmo com o item na aba "skipped loot". Sem erro e sem pacote: o unico
    -- sintoma era o comportamento.
    --
    -- Filtro do Canary (game_definitions.hpp): 0 = QUICKLOOTFILTER_SKIPPEDLOOT
    -- (a "blacklist" da janela deles), 1 = QUICKLOOTFILTER_ACCEPTEDLOOT (a
    -- "whitelist"). O servidor le' o tamanho em u16 e os ids em u16.
    function g_game.updateLootWhiteList(isWhitelist, itemIds)
        local ids = {}
        for _, itemId in ipairs(itemIds or {}) do
            local id = tonumber(itemId)
            if id and id > 0 and id <= 65535 then
                table.insert(ids, id)
            end
        end

        g_game.requestQuickLootBlackWhiteList(isWhitelist and 1 or 0, #ids, ids)
    end

    -- ===== quickLoot / quickLootArea =====
    --
    -- O clique no corpo (game_interface ~1446), as opcoes "Loot Corpse"/"Loot"
    -- do menu de contexto e o atalho "Quick Loot Nearby Corpses"
    -- (corelib/keybinds.lua:542) chamam g_game.quickLoot(pos, itemId,
    -- stackPos, ...) e g_game.quickLootArea() -- binds C++ do engine deles.
    -- Aqui nao existiam e caiam no auto-stub: o clique no corpo nao fazia
    -- NADA (nem o "You looted none..." do servidor), sem erro nenhum -- o
    -- pacote 0x8F nunca saia. Foi o que sobrou depois da flag corpse: a
    -- guarda isCorpse passou a acender, mas o destino dela era um no-op.
    --
    -- O nosso bind e g_game.sendQuickLoot(variant, item) e deriva
    -- pos/id/stackpos do proprio Item, entao o shim recupera o Item: no chao
    -- via g_map.getThing; dentro de container aberto (pos.x == 0xffff) via
    -- g_game.getContainer -- y = containerId|0x40, z = slot, a mesma
    -- codificacao do Container::getSlotPosition que os itens ja carregam.
    -- Se o stackPos apontar para outra coisa (a grafia deles e
    -- getStackPos(true), que aqui ignora o argumento), varre o tile pelo id.
    function g_game.quickLoot(pos, itemId, stackPos)
        local thing
        if pos and pos.x == 0xffff then
            local container = g_game.getContainer(pos.y % 64)
            thing = container and container:getItem(pos.z)
        elseif pos then
            thing = g_map.getThing(pos, stackPos)
            if not thing or thing:getId() ~= itemId then
                local tile = g_map.getTile(pos)
                for _, item in ipairs((tile and tile:getItems()) or {}) do
                    if item:getId() == itemId then
                        thing = item
                        break
                    end
                end
            end
        end

        if thing then
            g_game.sendQuickLoot(0, thing)
        end
    end

    -- variante 2 = "loot nearby": o servidor nem le posicao/item
    -- (parseQuickLoot desvia para playerLootNearby antes de ler o resto).
    function g_game.quickLootArea()
        g_game.sendQuickLoot(2, nil)
    end

    -- ===== ponte onQuickLootContainers -> onParseLootContainers =====
    --
    -- O nosso C++ emite `onQuickLootContainers(fallback, lista)` com a lista de
    -- triplas {categoria, containerDeLoot, containerDeObtain}; o modulo deles
    -- escuta `onParseLootContainers(fallback, loot, obtain)` com DOIS MAPAS.
    -- Nome diferente e formato diferente: o handler nunca disparava, entao a
    -- janela Manage Loot Containers ficava CEGA -- voce marcava o container, o
    -- servidor aceitava e mandava a atualizacao, e a tela nao mostrava nada.
    -- Sintoma: "os botoes nao funcionam".
    -- Campo direto, nao `connect`: o compat carrega ANTES da corelib e ali o
    -- `connect` ainda nem existe (o client morria no boot). Ninguem mais escuta
    -- esse sinal, entao ocupar o campo e suficiente.
    function g_game.onQuickLootContainers(fallback, lista)
        local loot, obtain = {}, {}

        for _, entrada in ipairs(lista or {}) do
            loot[entrada[1]] = entrada[2]
            obtain[entrada[1]] = entrada[3]
        end

        signalcall(g_game.onParseLootContainers, fallback and 1 or 0, loot, obtain)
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

-- ===== icones de condicao ao lado dos arcos (capsula do HUD) =====
--
-- No engine deles o addHUDCondition e' desenho C++ por criatura; aqui quem
-- desenha a capsula e' o game_healthcircle, lendo este estado. O compat guarda
-- o estado (o ConditionsHUD do client_settings chama antes de o modulo
-- carregar) e avisa quem registrar onChange.

HudConditionsState = HudConditionsState or { actives = {}, onChange = nil }

local function hudConditionsChanged()
    if HudConditionsState.onChange then
        HudConditionsState.onChange()
    end
end

-- Os registros de config de HUD do ConditionsHUD viram so um gatilho de
-- re-render: a arte e a ordem saem do proprio ConditionsHUD na hora de
-- desenhar (getPath/specialConditionsOrder), entao guardar id->path aqui
-- seria copia morta. O pcall protege caso g_client um dia recuse atribuicao.
pcall(function()
    g_client.addHudConfig = hudConditionsChanged
    g_client.updateHudPath = hudConditionsChanged
    g_client.clearHudConfigs = hudConditionsChanged
end)

-- ===== g_realMinimap / g_minimap =====
--
-- g_realMinimap e' o mapa-mundi por imagem deles (regioes recortadas do mapa real,
-- usado pelo game_huntfinder e pela aba de casas do cyclopedia). Subsistema inteiro
-- de C++, aqui nao existe: fica a tabela vazia com auto-stub, e getRegions() TEM que
-- devolver tabela -- e' iterado com pairs() no RealMap.setRegion, e o nil do
-- auto-stub estourava logo no onGameStart do huntfinder.
--
-- g_minimap existe (mehah) mas sem os metodos deles (clearPrestigeOpponent do
-- pvp_queue, setHDMode...); auto-stub cobre o que faltar.

if not g_realMinimap then
    g_realMinimap = {}

    function g_realMinimap.getRegions()
        return {}
    end

    autoStubSingleton(g_realMinimap, 'g_realMinimap')
end

if g_minimap then
    autoStubSingleton(g_minimap, 'g_minimap')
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
    -- Destaque do tile sob o cursor. Recurso deles = `setCrosshairVisible(bool)`;
    -- aqui e' `setCrosshairTexture(caminho)` e a arte ja' esta' em
    -- /images/game/crosshair (o `animation.png` e' APNG de 8 quadros, que o nosso
    -- TextureManager vira AnimatedTexture sozinho). Sem este bind o toggle caia no
    -- no-op da lista abaixo e o quadrado azul nunca aparecia.
    if not UIMap.setCrosshairVisible then
        function UIMap:setCrosshairVisible(enable)
            self:setCrosshairTexture(enable and '/images/game/crosshair/animation' or '')
        end
    end

    -- Arcos de vida/mana (Show Arcs / At Health-Mana Arc da aba HUD): a
    -- implementacao e' o modulo game_healthcircle; definir na classe UIMap
    -- ganha do no-op generico em UIWidget no lookup.
    if not UIMap.setShowArcs then
        function UIMap:setShowArcs(enable)
            local hc = modules.game_healthcircle
            if hc then
                hc.setShowArcs(enable)
            end
        end

        function UIMap:setHarmonyLeftDraw(left)
            local hc = modules.game_healthcircle
            if hc then
                hc.setHarmonyLeftDraw(left)
            end
        end
    end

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

-- ===== UIWidget:setFont com $var-* =====
--
-- O parser OTML resolve $var-cip-font nos .otui, mas o engine deles tambem
-- resolve no setFont chamado de Lua -- aqui o literal chegava no FontManager e
-- dava "Font '$var-cip-font' not found" (topmenu, uimessagebox, store, helper,
-- huntfinder, castle...). O shim le o 0-vars.otui uma vez e traduz.

local styleVars

-- vale para fonte E cor: o /styles/0-vars.otui e' a tabela de $var-* deles
-- (o setRichText abaixo tambem resolve $var-* vindo de [color=$var-...]).
local function resolveStyleVar(name)
    if type(name) ~= 'string' or name:sub(1, 1) ~= '$' then
        return nil
    end

    if not styleVars then
        styleVars = {}
        local ok, contents = pcall(g_resources.readFileContents, '/styles/0-vars.otui')
        if ok and contents then
            for var, value in contents:gmatch('(%$[%w%-]+):%s*([^\r\n]+)') do
                styleVars[var] = value:match('^%s*(.-)%s*$')
            end
        end
    end

    return styleVars[name]
end

if UIWidget then
    local realSetFont = UIWidget.setFont

    function UIWidget:setFont(name)
        return realSetFont(self, resolveStyleVar(name) or name)
    end
end

-- ===== UIWidget:setRichText / setShadow =====
--
-- Rich text (markup de cor/imagem inline) e' C++ deles. O [color=#xxx]...[/color]
-- deles vira o formato {trecho, #xxx} do setColoredText nativo; o resto do
-- markup (imagem inline etc.) ainda cai para texto puro.

-- [color=...] ANINHADO e' o caso normal deles: o game_textmessage embrulha a
-- mensagem inteira na cor do modo e o texto ja pode trazer cor propria dentro
-- ("Level to share experience" do menu de contexto). O gsub de um nivel so
-- casava o par de dentro e o de fora aparecia CRU na tela
-- ("[color=#FFFFFF]The level 22 character...[/color]"). Aqui uma pilha de cores
-- vira os segmentos {trecho, cor} que o setColoredText nativo entende: a cor
-- mais interna vence e o que sobra fora de tag fica na cor base do widget.
local function richTextToColored(text)
    local out, stack, pos = {}, {}, 1

    local function push(chunk)
        if chunk == '' then
            return
        end

        local color = stack[#stack]

        if color then
            -- o regex do setColoredText ({texto, cor}) corta o segmento na
            -- primeira chave que aparecer dentro dele
            out[#out + 1] = '{' .. chunk:gsub('[{}]', '') .. ', ' .. color .. '}'
        else
            out[#out + 1] = chunk
        end
    end

    while true do
        local s, e, slash, attr = text:find('%[(/?)color([^%]]*)%]', pos)

        if not s then
            break
        end

        push(text:sub(pos, s - 1))

        if slash == '/' then
            if #stack > 0 then
                table.remove(stack)
            end
        else
            local value = attr:match('^=%s*["\']?%s*(.-)%s*["\']?$') or ''

            -- false = tag sem cor legivel; mantem a pilha balanceada com o
            -- [/color] correspondente sem tingir nada
            stack[#stack + 1] = value ~= '' and (resolveStyleVar(value) or value) or false
        end

        pos = e + 1
    end

    push(text:sub(pos))

    return table.concat(out)
end

if UIWidget and not UIWidget.setRichText then
    function UIWidget:setRichText(text)
        self._rubinotRichText = text
        text = text or ''

        -- [img src='...' offset='x y' width='W' height='H'] no INICIO vira o
        -- icone do widget. E' o que o menu de contexto deles usa (o check verde
        -- e o x vermelho do "Enable/Disable auto loot", gameinterface ~1334):
        -- sem tratar, a marcacao aparecia CRUA na opcao do menu.
        -- So o primeiro, e so no comeco: e o unico formato que os ports usam, e
        -- o icone do UIWidget e' um so.
        local tag = text:match('^%s*(%[img[^%]]*%])')

        if tag then
            local src = tag:match("src%s*=%s*['\"]([^'\"]+)['\"]")
            local w = tonumber(tag:match("width%s*=%s*['\"](%d+)['\"]"))
            local h = tonumber(tag:match("height%s*=%s*['\"](%d+)['\"]"))
            local ox, oy = tag:match("offset%s*=%s*['\"](%-?%d+)%s+(%-?%d+)['\"]")

            text = text:gsub('^%s*%[img[^%]]*%]%s*', '')

            if src then
                self:setIcon(src)
                -- setters ESCALARES: o setIconSize/setIconOffset com tabela
                -- {x=,y=} nao pega (o bind quer Point/Size de verdade) e falha
                -- calado -- o offset saia 0 e o icone ficava desalinhado
                if w and h then
                    self:setIconWidth(w)
                    self:setIconHeight(h)
                end
                if ox and oy then
                    self:setIconOffsetX(tonumber(ox))
                    self:setIconOffsetY(tonumber(oy))
                end
                self:setIconAlign(AlignLeftCenter)
                -- abre espaco para o icone, senao o texto passa por cima
                self:setTextOffset(topoint(((w or 12) + 6) .. ' 0'))
            end
        end

        if text:find('[color=', 1, true) or text:find('[/color]', 1, true) then
            self:setColoredText(richTextToColored(text))
        else
            self:setText(text)
        end
    end

    -- par do setRichText: o tooltip deles usa como cache ("se ja tem colored
    -- text, nao re-renderiza") — devolver o que o setRichText guardou
    function UIWidget:getColoredText()
        return self._rubinotRichText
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
        'setDrawMarks', 'setHarmonyLeftDraw', 'setDrawOwnManaBar',
        'setDrawOwnManaShieldBar', 'setDrawWaypoints', 'setCinematicView',
        'shakeScreen', 'updateIconEffectTexture'
    }

    for _, name in ipairs(mapPanelToggles) do
        if not UIWidget[name] then
            UIWidget[name] = function()
            end
        end
    end
end

-- ===== Selecao pixel-perfect do mapa (getPositionOffset / *Ex) =====
--
-- O engine deles devolve o offset em pixels DENTRO do tile sob o mouse e usa
-- as variantes *Ex para escolher criatura/coisa por pixel. Sem o bind, cair
-- para a selecao por tile inteiro: offset (0,0) e as variantes delegam nas
-- versoes normais. E o que quebrava o clique (andar/olhar/atacar): o erro
-- abortava o handler do mouse antes do g_game.walk.

if UIWidget and not UIWidget.getPositionOffset then
    function UIWidget:getPositionOffset()
        return { x = 0, y = 0 }
    end
end

if Tile and not Tile.getTopLookThingEx then
    function Tile:getTopLookThingEx()
        return self:getTopLookThing()
    end

    function Tile:getTopUseThingEx()
        return self:getTopUseThing()
    end

    function Tile:getTopCreatureEx()
        return self:getTopCreature()
    end
end

-- ===== ThingType: offsets por tipo (game_offset / game_offsets) =====
--
-- Os modulos de offset leem um json e reposicionam desenho, texto animado, moldura
-- de alvo e afins POR tipo de coisa. O unico que muda pixel de verdade e o
-- setDrawOffset -- esse virou bind C++ (ThingType::setDisplacement, o mesmo campo
-- que o .dat traz). O resto e' HUD proprio do engine deles e ainda nao existe aqui;
-- sem os stubs o applyAllOffsets estoura no onGameStart e cala a fila de conectados.

if ThingType and not ThingType.setAnimatedTextOffset then
    local noop = {
        'setAnimatedTextOffset', 'setDrawInformationOffset', 'setTargetFrameOffset',
        'setCustomTargetFrame', 'setCircleTargetFrame', 'setTargetFrameScale',
        'setServerCollisionSquare', 'setCanBeMarked', 'setDrawFading'
    }

    for _, name in ipairs(noop) do
        if not ThingType[name] then
            ThingType[name] = function() end
        end
    end

    -- tipado: o offsets.lua soma no retorno
    if not ThingType.getDrawInformationOffset then
        function ThingType:getDrawInformationOffset()
            return topoint('0 0')
        end
    end
end

-- ===== statesToList: mascara de condicoes -> lista =====
--
-- O engine deles entrega as condicoes como LISTA (e manda listas de entrou/saiu no
-- onStatesChange); o nosso da a mascara de bits crua. Global porque o
-- ConditionsHUD do client_settings tambem precisa dela para saber o que mudou.
-- PlayerStates so existe depois do gamelib, por isso a leitura e' em tempo de
-- chamada. Hungry e' -1 (nao e' bit) e None e' 0: ficam de fora.

function statesToList(states)
    local list = {}

    if not states or not PlayerStates then
        return list
    end

    for _, state in pairs(PlayerStates) do
        if state > 0 and bit32.band(states, state) == state then
            table.insert(list, state)
        end
    end

    return list
end

-- ===== Creature/LocalPlayer: getters que o server nosso nao alimenta =====
--
-- Loyalty (bonus de skill), grupo (1 = jogador comum; gating de staff nos
-- canais usa >= GameMaster), recursos (delega no getResourceBalance nativo),
-- blessings e cor do nameplate (so visual deles).

if Creature then
    if not Creature.getGroupType then
        function Creature:getGroupType()
            return 1
        end
    end

    if not Creature.setInformationColor then
        function Creature:setInformationColor()
        end
    end

    -- icones de condicao ao lado dos arcos (era stub ate 2026-08-27): so o
    -- local player tem capsula; guarda o estado e o game_healthcircle desenha
    function Creature:addHUDCondition(id)
        if not self:isLocalPlayer() then
            return
        end

        if not HudConditionsState.actives[id] then
            HudConditionsState.actives[id] = true
            hudConditionsChanged()
        end
    end

    function Creature:removeHUDCondition(id)
        if HudConditionsState.actives[id] then
            HudConditionsState.actives[id] = nil
            hudConditionsChanged()
        end
    end

    -- game_helper (RTCaster): o coletor de monstros filtra summon a cada tick
    -- (helper.lua var_0_45). Sem isto o checkMagicShooter/checkAutoTarget
    -- morriam TODO tick ("nenhuma funcionalidade do RTCaster funciona") --
    -- 5040 "Lua exception ... isSummon" num log de sessao. O engine ja parseia
    -- o tipo (protocolcodes.h: 3 = SummonOwn, 4 = SummonOther).
    if not Creature.isSummon then
        function Creature:isSummon()
            local creatureType = self.getType and self:getType()

            return creatureType == 3 or creatureType == 4
        end
    end

    -- "collision square" deles = quantos SQMs o monstro ocupa (custom do
    -- RubinOT; o helper so usa para corrigir o alvo de spell com range em
    -- monstro grande). Aqui toda criatura ocupa 1 tile.
    if not Creature.getCollisionSquare then
        function Creature:getCollisionSquare()
            return 1
        end
    end
end

if LocalPlayer then
    if not LocalPlayer.getSkillLoyalty then
        function LocalPlayer:getSkillLoyalty()
            return 0
        end

        function LocalPlayer:getMagicLoyalty()
            return 0
        end
    end

    if not LocalPlayer.getResourceValue then
        function LocalPlayer:getResourceValue(resType)
            if self.getResourceBalance then
                return self:getResourceBalance(resType) or 0
            end

            return 0
        end
    end

    if not LocalPlayer.getBlessingStatus then
        function LocalPlayer:getBlessingStatus()
            return 0
        end
    end

    -- Precos do cyclopedia: o C++ deles guarda a lista de mercado e os precos
    -- custom no proprio jogador (o tooltip de item consulta de la). Aqui nada le
    -- de volta em Lua, entao guardar no objeto ja mantem a API honesta -- o que
    -- nao pode e' faltar: o loadJson do cyclopedia roda no onGameStart e o erro
    -- calava a fila inteira dos conectados depois dele.
    if not LocalPlayer.setCyclopediaMarketList then
        function LocalPlayer:setCyclopediaMarketList(list)
            self.cyclopediaMarketList = list
        end

        function LocalPlayer:getCyclopediaMarketList()
            return self.cyclopediaMarketList or {}
        end

        function LocalPlayer:setCyclopediaCustomPrice(prices)
            self.cyclopediaCustomPrice = prices
        end

        function LocalPlayer:getCyclopediaCustomPrice()
            return self.cyclopediaCustomPrice or {}
        end

        -- (itemId, true) = fonte de loot voltou a ser o NPC (item sai da lista);
        -- (itemId, false) = fonte virou o market (entra). A lista e' o mesmo array
        -- de ids que o setCyclopediaMarketList recebe do loadJson.
        function LocalPlayer:updateCyclopediaMarketList(itemId, npcSource)
            local list = self.cyclopediaMarketList or {}
            local key = tostring(itemId)

            for i = #list, 1, -1 do
                if tostring(list[i]) == key then
                    table.remove(list, i)
                end
            end

            if not npcSource then
                table.insert(list, key)
            end

            self.cyclopediaMarketList = list
        end

        function LocalPlayer:updateCyclopediaCustomPrice(itemId, value)
            local prices = self.cyclopediaCustomPrice or {}

            prices[itemId] = value
            self.cyclopediaCustomPrice = prices
        end
    end

    -- game_walking: delay pos-teleporte (comparado com g_clock.millis(); 0 =
    -- sem trava) — era o que quebrava o andar por teclado
    if not LocalPlayer.getTeleportWalkDelay then
        function LocalPlayer:getTeleportWalkDelay()
            return 0
        end
    end

    -- game_walking: posicao predita do prewalk deles; nil faz o walking.lua
    -- cair no getPosition() (no nosso engine a posicao ja reflete o prewalk)
    if not LocalPlayer.getPrewalkingPosition then
        function LocalPlayer:getPrewalkingPosition()
            return nil
        end
    end

    -- game_walking: trava de prewalk (timestamp; 0 = nunca travado) e o
    -- encerramento do server walk deles
    if not LocalPlayer.getPreWalkLockedDelay then
        function LocalPlayer:getPreWalkLockedDelay()
            return 0
        end

        function LocalPlayer:setPreWalkLockedDelay()
        end

        function LocalPlayer:finishServerWalking()
        end
    end

    -- game_walking (New Walking OTCv8): setWalkProtection/cancelNextWalk são helpers do
    -- engine deles. Com o New Walking ligado (bit C++ 137) o dash e o smartWalk-protection
    -- viram bypass -- a fila de prewalk + walkId cuidam da suavidade. Stubs seguros para
    -- os caminhos de smartWalk/dash do walking.lua não estourarem. Ver tools/newwalk/PROTOCOL.md.
    if not g_game.setWalkProtection then
        function g_game.setWalkProtection(_) end
    end
    if not g_game.cancelNextWalk then
        function g_game.cancelNextWalk() end
    end

    -- taxas de exp / skill especial / loot pouch (so exibicao)
    if not LocalPlayer.getBaseExpRate then
        function LocalPlayer:getBaseExpRate()
            return 100
        end

        function LocalPlayer:getExpBoostRate()
            return 0
        end

        function LocalPlayer:getLowLevelRate()
            return 0
        end

        function LocalPlayer:getStaminaRate()
            return 100
        end
    end

    -- AGORA E' BIND DE VERDADE no C++ (LocalPlayer::getSpecialSkill, que roteia o id
    -- do `Skill` do Lua para os campos do 0xA1 e converte fracao -> porcentagem).
    -- Enquanto era este stub de zero, TODA linha do bloco de ataque/defesa/misc da
    -- janela de skills ficava escondida (`setVisible(valor > 0)`): critico, life e
    -- mana leech, onslaught, ruse, momentum, transcendence e amplification.
    if not LocalPlayer.getSpecialSkill then
        function LocalPlayer:getSpecialSkill()
            return 0
        end
    end

    -- Nao e' usado por nenhuma tela (quem consulta e' o Item, no menu de
    -- contexto), mas devolver `false` fixo aqui e' a semente de um bug futuro:
    -- fica na MESMA fonte que o Item, o estado que o extended opcode 116 traz.
    if not LocalPlayer.getLootPouchState then
        function LocalPlayer:getLootPouchState()
            return (_G.ElyseraLootPouch or {}).state or 255
        end
    end

    -- estado "serenity" (condicao deles) usado pelo topbar
    if not LocalPlayer.isSerenity then
        function LocalPlayer:isSerenity()
            return false
        end
    end

    -- menu de contexto: "esta com o market/stash aberto?" (gating de opcoes como
    -- "Show in Market" no stash e "Stow" nos itens). No engine deles e' estado do
    -- player; aqui as janelas visiveis sao o proxy. O stash CONTA como "in
    -- market": o browse de item do Canary entra no market sozinho
    -- (player->sendMarketEnter no parseMarketBrowse), entao o "Show in Market"
    -- do stash funciona sem a janela do market aberta — e o stash so abre no
    -- depot (e fecha ao andar), o gate nao vaza para longe dele. Os stubs
    -- `return false` antigos escondiam essas opcoes para sempre.
    if not LocalPlayer.isInMarket then
        local function isWindowVisible(module, windowField)
            local window = module and module[windowField]

            return window and window:isVisible() or false
        end

        function LocalPlayer:isInStash()
            return isWindowVisible(modules.game_stash, "gameStashWindown")
        end

        function LocalPlayer:isInMarket()
            return isWindowVisible(modules.game_tibia_market, "marketWindow") or self:isInStash()
        end
    end

    if not LocalPlayer.getMagicShield then
        function LocalPlayer:getMagicShield()
            return 0
        end

        function LocalPlayer:getMaxMagicShield()
            return 0
        end
    end

    -- actionbar: spell toggle ativa (utamo etc.); sem o estado, nunca ativa
    if not LocalPlayer.isInstanceActive then
        function LocalPlayer:isInstanceActive()
            return false
        end
    end

    -- topbar/skills/healthinfo/conditions: estados que o server nao manda
    if not LocalPlayer.useMagicShield then
        function LocalPlayer:useMagicShield()
            return false
        end
    end

    -- lista de boosts de magic level (skills fazem table.size nela)
    if not LocalPlayer.getMagicBoosts then
        function LocalPlayer:getMagicBoosts()
            return {}
        end
    end

    if not LocalPlayer.getTaints then
        function LocalPlayer:getTaints()
            return 0
        end
    end

    -- Lista das condicoes ativas (bind C++ deles). Devolver {} fazia o ConditionsHUD
    -- nunca acender icone nenhum -- entrar em PZ, ficar em combate, tomar veneno,
    -- nada aparecia na caixa da topbar. A mascara de bits do getStates() ja tem tudo.
    if not LocalPlayer.getStatesList then
        function LocalPlayer:getStatesList()
            return statesToList(self:getStates())
        end
    end
end

-- ===== Tile: criatura em colisao (empurrar/desviar) =====

if Tile and not Tile.getCollisionCreatureId then
    function Tile:getCollisionCreatureId()
        return 0
    end
end

-- game_walking: "tile bloqueia?" deles e' o inverso do nosso isWalkable
-- (ignorando criaturas — a checagem de criatura e' separada no walking.lua)

if Tile and not Tile.isBlocking then
    function Tile:isBlocking()
        return not self:isWalkable(true)
    end
end

-- game_walking: velocidade do chao do tile (deles); delegar no ThingType do
-- ground. ERA O RUBBER-BAND: o erro abortava a rotina de passo 3 linhas antes
-- do g_game.walk — a predicao andava, o pacote nunca saia, o server puxava de
-- volta. 150 e' a friccao media de chao quando nao da para resolver.

if Tile and not Tile.getGroundSpeed then
    function Tile:getGroundSpeed()
        local ground = self:getGround()

        if ground then
            local thingType = g_things.getThingType(ground:getId(), ThingCategoryItem)

            if thingType then
                return thingType:getGroundSpeed()
            end
        end

        return 150
    end
end

if Creature and not Creature.isPassable then
    function Creature:isPassable()
        return false
    end
end

-- ===== Thing: flags de corpo (loot por clique) =====
--
-- `isCorpse`/`isPlayerCorpse` AGORA SAO BIND DE VERDADE (Thing::isCorpse, das
-- flags `corpse`/`player_corpse` do appearances, campos 42 e 43). Enquanto eram
-- stub `false`, toda a logica de "clicar no corpo faz quick loot em vez de
-- abrir" ficava morta: ela ja estava portada no game_interface (~1446, opcao
-- `lootControl`), mas a guarda nunca passava.
--
-- `inCorpse` = o item esta DENTRO de um corpo aberto (clicar nele tambem deve
-- lootar). Nao ha flag para isso: sai do container pai.

if Item and not Item.inCorpse then
    function Item:inCorpse()
        local parent = self:getParentContainer()
        local containerItem = parent and parent:getContainerItem()

        return containerItem ~= nil and containerItem:isCorpse()
    end
end

if ThingType and not ThingType.isCorpse then
    function ThingType:isCorpse()
        return false
    end

    function ThingType:isPlayerCorpse()
        return false
    end
end

-- ===== Item: preco =====
--
-- O protocolo deles manda preco de item; o nosso MarketData (que vem do
-- appearances.dat) nao tem campo de preco nenhum. Sem estes dois o analyser
-- morre no primeiro item de suprimento consumido (uma pocao) e as paginas de
-- item da cyclopedia idem — o custo aparece zerado ate' termos uma fonte de preco.

if Item and not Item.getDefaultBuyPrice then
    function Item:getDefaultBuyPrice()
        return 0
    end

    -- Media das vendas concluidas no market, por item. A tabela e' alimentada
    -- pelo mods/game_marketavg (extended opcode 112, dado do market_history do
    -- servidor). Sem venda registrada, 0 -- e o showItemPrice cai no valor de NPC.
    _G.ElyseraMarketAvgPrices = _G.ElyseraMarketAvgPrices or {}

    function Item:getAverageMarketValue()
        return ElyseraMarketAvgPrices[self:getId()] or 0
    end

    -- A grafia deles e' getNPCSaleData; o nosso bind C++ (que le o npcsaledata do
    -- appearances oficial) chama getNpcSaleData. So' renomear -- os campos
    -- (name/location/salePrice/buyPrice/currencyQuestFlagDisplayName) ja batem.
    function Item:getNPCSaleData()
        return self:getNpcSaleData()
    end

    -- O "NPC Buy Value" da aba Items da cyclopedia: o maior preco que algum NPC
    -- paga pelo item. No engine deles e' C++; aqui sai do mesmo npcsaledata
    -- (buyPrice = NPC compra do jogador, e' o que a lista "Sell To" mostra).
    function Item:getDefaultValue()
        local best = 0

        for _, entry in ipairs(self:getNpcSaleData()) do
            if entry.buyPrice and entry.buyPrice > best then
                best = entry.buyPrice
            end
        end

        return best
    end
end

-- ===== marketData: restrictVocation em LISTA e requiredLevel de verdade =====
--
-- O engine deles entrega marketData.restrictVocation como LISTA de profissoes
-- (1=knight..5=monk, o formato do translateWheelVocation) -- e' o que os filtros
-- Voc./Level da cyclopedia, o t_market, o search locker e o equipment preset
-- consomem (`#lista` + table.contains). O nosso C++ poe ali uma MASCARA de bits
-- montada do restrict_to_profession do bloco de mercado, que no appearances
-- 15.25 vem zerado (a restricao real mora nas flags de TOPO da appearance --
-- mesma descoberta do game_proficiency). Duas consequencias sem este wrapper:
-- o botao Voc. estourava no `#` de um number, e o Level nao filtrava nada
-- (requiredLevel do bloco de mercado idem: zerado; o real e' getMinimumLevel).

if ThingType and not ThingType._rubinotMarketDataFix then
    ThingType._rubinotMarketDataFix = true

    local function fixMarketData(owner, data)
        if type(data) ~= 'table' then
            return data
        end

        local list = {}
        local raw = owner:getRestrictVocation()

        if type(raw) == 'table' then
            for _, voc in ipairs(raw) do
                -- so profissoes reais; ANY/PROMOTED do protobuf nao sao filtro
                if voc >= 1 and voc <= 5 then
                    table.insert(list, voc)
                end
            end
        end

        data.restrictVocation = list

        if (data.requiredLevel or 0) == 0 then
            data.requiredLevel = owner:getMinimumLevel() or 0
        end

        return data
    end

    local origThingTypeMarketData = ThingType.getMarketData

    function ThingType:getMarketData()
        return fixMarketData(self, origThingTypeMarketData(self))
    end

    local origItemMarketData = Item.getMarketData

    function Item:getMarketData()
        return fixMarketData(self, origItemMarketData(self))
    end
end

-- flags de item do engine deles (mercado, stash, pouch etc.) — neutras

if Item and not Item.isInStash then
    function Item:isInStash()
        return false
    end

    function Item:isInMarket()
        return false
    end

    -- ===== Loot Pouch =====
    --
    -- No RubinOT a pouch (23721) e' o interruptor da auto loot: o menu de
    -- contexto oferece "Enable/Disable auto loot" quando isLootPouch() e'
    -- verdadeiro E getLootPouchState() ~= 255 (gameinterface.lua ~1328, o
    -- codigo deles). Com os dois em stub a opcao NUNCA aparecia.
    --
    -- O estado vem do servidor pelo extended opcode 116
    -- (mods/game_lootpouch + scripts/creaturescripts/others/loot_pouch.lua):
    -- 0 desligada, 1 ligada, 255 indisponivel (sem pouch, autoLoot off no
    -- config, ou barrado pelo VIP). 255 e' o padrao ate' a resposta chegar,
    -- entao a opcao so' aparece quando o servidor confirma que faz sentido.
    _G.ElyseraLootPouch = _G.ElyseraLootPouch or { state = 255 }

    LOOT_POUCH_ID = 23721

    function Item:isLootPouch()
        return self:getId() == LOOT_POUCH_ID
    end

    function Item:getLootPouchState()
        return ElyseraLootPouch.state or 255
    end

    function Item:isStowable()
        return false
    end

    function Item:isSerenity()
        return false
    end

    function Item:isStatic()
        return false
    end

    function Item:hasCharges()
        return false
    end

    function Item:hasDoor()
        return false
    end

    -- Valor unitario do item: e' o que o getItemColor usa para pintar o nome
    -- de cada item na mensagem de loot ({id|texto} que o Canary manda desde o
    -- protocolo 1200) e o que o Loot/Drop Analyser soma. Mesma fonte das
    -- molduras (getItemPriceValue do gamelib); era stub 0, entao o loot saia
    -- todo branco.
    function Item:getPriceValue()
        return getItemPriceValue and getItemPriceValue(self) or 0
    end

    -- id de oferta da store (uiitem cai no getId quando 0)
    function Item:getStoreId()
        return 0
    end

    -- no engine deles isPodium existe no Item; aqui so no ThingType — delegar
    function Item:isPodium()
        local thingType = g_things.getThingType(self:getId(), ThingCategoryItem)

        return thingType and thingType:isPodium() or false
    end
end

if Tile and not Tile.getTopWrapableThing then
    function Tile:getTopWrapableThing()
        return nil
    end

    function Tile:getTopMultiUseThingEx()
        return self:getTopMultiUseThing()
    end
end

if UIWidget and not UIWidget.getMarkedColor then
    function UIWidget:getMarkedColor()
        return nil
    end
end

-- ===== setColoredText: a lista deles vs. a marcacao nossa =====
--
-- No engine do RubinOT `setColoredText` recebe a LISTA alternada
-- {trecho, cor, trecho, cor, ...} (e' o que o `setStringColor` da corelib deles
-- monta). O nosso `UIWidget::setColoredText` e' C++ e recebe UMA STRING com a
-- marcacao `{trecho, cor}`.
--
-- Passar a tabela nao dava erro nenhum: o `toVString` devolve "" para valor que
-- nao e' string, entao o widget so' ficava VAZIO -- fala de NPC no console,
-- janela de morte, tooltip, hotkeys da actionbar, todos em branco. Aqui a
-- tabela e' traduzida para a marcacao antes de descer para o C++ (string
-- continua passando direto).
if UIWidget and UIWidget.setColoredText then
    local setColoredTextNative = UIWidget.setColoredText

    function UIWidget:setColoredText(coloredText, ...)
        if type(coloredText) == 'table' then
            local parts = {}

            for i = 1, #coloredText, 2 do
                -- chave do formato nosso: `}` fecha o trecho, entao chave que
                -- venha no texto tem de sair (a do NPC ja' sai no split do Chat)
                local text = tostring(coloredText[i] or ''):gsub('[{}]', '')
                local color = coloredText[i + 1]

                if text ~= '' then
                    if color == nil or color == '' then
                        parts[#parts + 1] = text
                    else
                        parts[#parts + 1] = '{' .. text .. ', ' .. tostring(color) .. '}'
                    end
                end
            end

            coloredText = table.concat(parts)
        end

        return setColoredTextNative(self, coloredText, ...)
    end
end

-- console: mensagem colorida por trecho e' C++ deles; cai no addMessage puro

if UIWidget and not UIWidget.addColoredMessage then
    function UIWidget:addColoredMessage(text, ...)
        if self.addMessage then
            self:addMessage(text, ...)
        end
    end
end

-- O balao de fala do NPC (StaticText, sobre a cabeca) e' o unico chamador real:
-- `Chat.sendMapText` monta com `getNewHighlightedText` a lista alternada
-- {trecho, cor, trecho, cor, ...} -- os `{}` do texto ja' saem removidos ali --
-- e chama `addColoredMessage`. No engine deles o StaticText pinta cada trecho
-- com a sua cor; o nosso CachedText so' tem UMA cor, entao aqui os trechos sao
-- concatenados e o `setColor(lightblue)` que vem logo depois vale para o balao
-- inteiro (a palavra-chave em azul escuro so' com um StaticText colorido em C++).
--
-- Sem isto o metodo era nil e TODA fala de NPC estourava dentro do sinal onTalk.
if StaticText and not StaticText.addColoredMessage then
    function StaticText:addColoredMessage(name, mode, coloredText)
        if type(coloredText) ~= 'table' then
            return self:addMessage(name, mode, tostring(coloredText or ''))
        end

        local parts = {}

        -- indice impar = trecho de texto, par = cor daquele trecho
        for i = 1, #coloredText, 2 do
            parts[#parts + 1] = tostring(coloredText[i])
        end

        return self:addMessage(name, mode, table.concat(parts))
    end
end

-- ===== g_minimap.addWidget (marcadores custom no minimapa) =====

if g_minimap and not g_minimap.addWidget then
    function g_minimap.addWidget()
    end

    function g_minimap.removeWidget()
    end
end

-- ===== Item/Container: quick loot e depot search =====

if Item and not Item.getQuickLootFlags then
    function Item:getQuickLootFlags()
        return 0
    end

    function Item:getObtainFlags()
        return 0
    end
end

if Container and not Container.hasDepotSearch then
    function Container:hasDepotSearch()
        return false
    end

    -- No engine deles e' o item-padrao dos containers gerenciados (fantasma no
    -- slot 0); cair no getContainerItem fazia TODO container vazio desenhar a si
    -- mesmo no primeiro slot (Store Inbox/Depot Box "com item" que nao existe)
    function Container:getDefaultItem()
        return nil
    end
end

-- ===== UIMinimap: waypoints/rota desenhada (recurso deles) =====

-- O C++ ganhou clearWaypoints/makeWaypoints/makeRouth com o huntfinder, entao o
-- guard antigo (not UIMinimap.clearWaypoints) pulava o bloco INTEIRO e os stubs
-- que ainda faltam nunca eram definidos -- guard por metodo, um a um.

if UIMinimap and not UIMinimap.getWidgetInfoFromPoint then
    -- Marcador custom sob o cursor (o addWidget deles). Como o g_minimap.addWidget
    -- aqui e no-op, nunca ha marcador nenhum -- mas o UIMinimap.onMouseMove chama
    -- em TODO movimento do mouse sobre o minimapa, entao sem o stub o erro sai
    -- dezenas de vezes por segundo enquanto o cursor passa por cima.
    function UIMinimap:getWidgetInfoFromPoint()
        return nil
    end
end

if UIMinimap and not UIMinimap.addWaypoint then
    function UIMinimap:addWaypoint()
    end
end

-- ===== UIWidget: estado custom de estilo e ordenacao de filhos =====
--
-- setCustomState alimenta os $state estendidos do OTUI deles (so visual).
-- orderChildrenByText reordena os filhos pelo texto (usado nas hotkeys).

if UIWidget and not UIWidget.setCustomState then
    function UIWidget:setCustomState()
    end
end

-- setIgnoreEqualFocus: no engine deles suprime o refoque do mesmo filho; aqui
-- nao existe e o clique repetido so re-dispara o handler (inofensivo).
if UIWidget and not UIWidget.setIgnoreEqualFocus then
    function UIWidget:setIgnoreEqualFocus()
    end
end

-- isOfflimit/isTextWraped/getWrappedLinesCount (grafia deles): heuristicas de
-- texto que nao cabe no widget. Sem o dado do engine, medimos pelo tamanho do
-- texto renderizado.
if UIWidget and not UIWidget.isOfflimit then
    function UIWidget:isOfflimit()
        local ok, result = pcall(function()
            return self:getTextSize().width > self:getWidth()
        end)

        return ok and result or false
    end
end

-- A altura de UMA linha sai de um label-sonda por fonte (1 e 2 linhas, para
-- capturar o espacamento entre linhas). Comparar getTextSize().height com a
-- propria altura — o shim antigo — nunca acusa wrap em label text-auto-resize
-- (a altura ja cresceu junto com o texto): era isso que deixava a 2a linha da
-- inspection da Cyclopedia por baixo da linha seguinte.
if UIWidget and not UIWidget.getWrappedLinesCount then
    local fontMetricsCache = {}

    local function getFontMetrics(fontName)
        if not fontName or fontName == '' then
            return nil
        end

        local cached = fontMetricsCache[fontName]
        if cached ~= nil then
            return cached or nil
        end

        local ok, metrics = pcall(function()
            local probe = g_ui.createWidget('Label', g_ui.getRootWidget())
            probe:setVisible(false)
            probe:setFont(fontName)
            probe:setText('Ag')

            local oneLine = probe:getTextSize().height

            probe:setText('Ag\nAg')

            local twoLines = probe:getTextSize().height

            probe:destroy()

            return { first = oneLine, step = twoLines - oneLine }
        end)

        if not ok or not metrics or metrics.first <= 0 or metrics.step <= 0 then
            fontMetricsCache[fontName] = false
            return nil
        end

        fontMetricsCache[fontName] = metrics
        return metrics
    end

    function UIWidget:getWrappedLinesCount()
        local ok, count = pcall(function()
            local textHeight = self:getTextSize().height
            local metrics = getFontMetrics(self:getFont())

            if not metrics or textHeight <= 0 then
                return 1
            end

            return math.max(1, math.floor((textHeight - metrics.first) / metrics.step + 0.5) + 1)
        end)

        return ok and count or 1
    end

    function UIWidget:isTextWraped()
        return self:getWrappedLinesCount() > 1
    end
end

if UIWidget and not UIWidget.orderChildrenByText then
    function UIWidget:orderChildrenByText(childId)
        local children = self:getChildren()
        local ordered = {}

        for _, child in ipairs(children) do
            table.insert(ordered, child)
        end

        table.sort(ordered, function(a, b)
            local ta = childId and a:getChildById(childId) and a:getChildById(childId):getText() or a:getText()
            local tb = childId and b:getChildById(childId) and b:getChildById(childId):getText() or b:getText()

            return (ta or '') < (tb or '')
        end)

        for index, child in ipairs(ordered) do
            self:moveChildToIndex(child, index)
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

-- ===== metodos de widget do engine deles (Game Store/Bazaar) =====
--
-- UIItem:hook(): no client deles marca o item de VITRINE (loja, bazar) como
-- so-exibicao; o equivalente nosso e setVirtual. Sem o metodo, o loop de
-- renderizacao das ofertas morre na primeira (attempt to call method 'hook').
if not UIItem.hook then
    function UIItem:hook()
        self:setVirtual(true)
    end
end

-- setTimer/clearTimer: contador regressivo desenhado no botao (buy do world
-- transfer). Nao vendemos world transfer (mundo unico); no-op.
if not UIWidget.setTimer then
    function UIWidget:setTimer()
    end

    function UIWidget:clearTimer()
    end
end

-- setHTML: o engine deles renderiza HTML simples (descricoes da loja: <i>,
-- <br/>, <img> de iconezinho, &#8226;). Aqui vira texto puro: tags fora,
-- entidades traduzidas. O <img> ja vem com texto-legenda na propria descricao
-- (configureDescription), entao so remover a tag preserva o sentido.
if not UIWidget.setHTML then
    local function htmlToText(html)
        local text = tostring(html or "")

        text = text:gsub("<br%s*/?>", "\n")
        text = text:gsub("<img[^>]*>", "")
        text = text:gsub("<[^>]+>", "")
        text = text:gsub("&#8226;", string.char(149)) -- bullet (fontes do client sao cp1252, nao UTF-8)
        text = text:gsub("&nbsp;", " ")
        text = text:gsub("&amp;", "&")
        text = text:gsub("&lt;", "<")
        text = text:gsub("&gt;", ">")

        return text
    end

    function UIWidget:setHTML(html)
        self:setText(htmlToText(html))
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

-- Antialiasing do painel Graphics: o engine tem o proprio combo de 3 modos
-- (UIMap.setAntiAliasingMode: 0 None, 1 Antialiasing, 2 Smooth Retro — os
-- MESMOS nomes do Options). O dataset/settings.lua deles so' repassa um bool
-- (setSmooth(antialiasing == 2)); o shim recupera a opcao inteira para nao
-- perder o Smooth Retro. setUpscaling segue no-op (sem equivalente).
if not g_app.setSmooth then
    function g_app.setSmooth(smooth)
        local mode = smooth and 1 or 0

        if not smooth then
            local settings = modules.client_settings
            local ok, v = pcall(function()
                return settings and settings.getOption and settings.getOption('antialiasing')
            end)
            if ok and v == 3 then
                mode = 2
            end
        end

        local interface = modules.game_interface
        local mapPanel = interface and interface.getMapPanel and interface.getMapPanel()
        if mapPanel and mapPanel.setAntiAliasingMode then
            mapPanel:setAntiAliasingMode(mode)
        end
    end

    function g_app.setUpscaling()
    end
end

-- Dash (painel Gameplay): o engine ja tem o teto de pre-walk configuravel.
-- ATENCAO: g_game tem auto-stub por metatable (la' em cima), entao o guard
-- destes shims tem que ser rawget — "not g_game.X" e' sempre falso e deixava
-- o shim como codigo morto (o E2E pegou pelo assert de estado).
if rawget(g_game, "setMaxPreWalkingSteps") == nil then
    function g_game.setMaxPreWalkingSteps(steps)
        g_game.setWalkMaxSteps(steps)
    end
end

-- Colourise Loot Value (painel Interface): implementacao no gamelib/ui/uiitem
-- (molduras por valor; dados do marketavg/cyclopedia). 0 None, 1 Frames,
-- 2 Corners — o dataset manda combo-1.
if rawget(g_game, "setLootValueState") == nil then
    _G.ElyseraLootValueState = 1

    function g_game.setLootValueState(state)
        _G.ElyseraLootValueState = tonumber(state) or 0

        if refreshLootValueFrames then
            pcall(refreshLootValueFrames)
        end
    end
end

-- ===== Mark Target Visually (painel Game Window) =====
--
-- No engine deles frame/highlight do alvo sao C++. Aqui o frame e' o
-- static square vermelho e o highlight e' o overlay do setMarked (Thing),
-- aplicados no onAttackingCreatureChange. isMarked() e' "cor != white",
-- entao limpar = voltar para white.

do
    local framing = true
    local highlighting = true
    local hooked = false

    local function applyTargetMark(creature)
        if not creature then
            return
        end
        if framing then
            creature:showStaticSquare('#FF0000')
        else
            creature:hideStaticSquare()
        end
        creature:setMarked(highlighting and '#FF000077' or 'white')
    end

    local function clearTargetMark(creature)
        if not creature then
            return
        end
        creature:hideStaticSquare()
        creature:setMarked('white')
    end

    local function onAttackingCreatureChange(creature, oldCreature)
        pcall(clearTargetMark, oldCreature)
        pcall(applyTargetMark, creature)
    end

    local function ensureHook()
        if hooked or not connect then
            return
        end
        hooked = true
        connect(g_game, { onAttackingCreatureChange = onAttackingCreatureChange })
    end

    if rawget(g_game, "setFramingTarget") == nil then
        function g_game.setFramingTarget(enable)
            framing = enable and true or false
            ensureHook()
            pcall(applyTargetMark, g_game.getAttackingCreature())
        end

        function g_game.setHighlightingTarget(enable)
            highlighting = enable and true or false
            ensureHook()
            pcall(applyTargetMark, g_game.getAttackingCreature())
        end
    end
end

-- ===== g_crypt =====

if not g_crypt.md5Encode then
    -- Usado pela tela de login para gerar o STATE do login social
    -- ("google_<hex>" / "discord_<hex>", entergame.lua). Nao precisa ser md5
    -- de verdade — e' um identificador opaco de sessao — mas devolver ''
    -- quebrava o gauth em silencio (state "google_" vazio, polling morria em
    -- "Invalid session."). O sha256 do engine da' um hex de 64 que o gauth
    -- aceita.
    function g_crypt.md5Encode(s)
        return g_crypt.sha256(s or '')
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

-- ===== g_map: arcos de vida/mana =====
--
-- Os arcos sao o modulo game_healthcircle (arte nas medidas do cliente oficial,
-- tools/healthcircle/make_arcs.py). O dataset do client_settings chama estes
-- tres em g_map e o setShowArcs/setHarmonyLeftDraw no map panel (ponte em
-- UIMap, mais abaixo).

if not g_map.setArcDistance then
    function g_map.setArcDistance(fraction)
        local hc = modules.game_healthcircle
        if hc then
            hc.setArcDistance(fraction)
        end
    end

    function g_map.setArcOpacity(fraction)
        local hc = modules.game_healthcircle
        if hc then
            hc.setArcOpacity(fraction)
        end
    end

    function g_map.setArcStyle(style)
        local hc = modules.game_healthcircle
        if hc then
            hc.setArcStyle(style)
        end
    end
end

-- limite/stack de efeitos viraram binds C++ (Map/Tile/Effect); os dois abaixo
-- continuam stub (mensagens/efeito textual por categoria, recurso deles)
if not g_map.setLimitEffects then
    function g_map.setLimitEffects()
    end

    function g_map.setUnlimitEffects()
    end

    function g_map.enableStackEffects()
    end
end

if not g_map.setShowMessageEnabled then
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

    -- getMonsterByName saiu daqui: quem implementa e' o gamelib (core/monster.lua, por cima do
    -- bind getMonsterRaceByName). O bloco inteiro so' depende do getMonsterList, entao um stub
    -- deixado aqui APAGA a implementacao de verdade — foi o que escondeu o getItemByName.

    -- Catalogo estatico da aba Houses: a tabela RubinotHouses vem do
    -- /rubinot_houses (gerado do otservbr-house.xml, dofile no init.lua),
    -- indexada pelo clientid que o servidor usa na lista do leilao (0xC7).
    function g_things.getHouseList()
        return RubinotHouses or {}
    end

    -- Areas/subareas do mapa da cyclopedia. A tabela RubinotMapAreas vem do
    -- /rubinot_areas (gerado do map.dat deles, dofile no init.lua). Sem ela os
    -- getters caem no fallback vazio -- o painel Subarea abre sem nome/doacao.

    -- getAreaById: 0 = area desconhecida (o setImprovevedValue usa como guarda);
    -- para subarea valida devolve o proprio id. So subarea (type 2) e' donavel.
    function g_things.getAreaById(id)
        local a = RubinotMapAreas and RubinotMapAreas[id]

        if a and a.type == 2 then
            return id
        end

        return 0
    end

    -- getSubAreaById: clique numa cidade -> lista dos ids das subareas dela.
    function g_things.getSubAreaById(cityId)
        local a = RubinotMapAreas and RubinotMapAreas[cityId]

        if a and a.children then
            return a.children
        end

        return {}
    end

    -- nome (e texto de respawn, vazio -- o map.dat nao traz) de uma area por id.
    -- Usado pelo UIRealMinimap:getAreaNameById via realmap.lua no clique da regiao.
    function g_things.getAreaNameById(id)
        local a = RubinotMapAreas and RubinotMapAreas[id]

        if a then
            return a.name, ''
        end

        return '', ''
    end

    function g_things.getAchievementList()
        return {}
    end

    -- getItemByName tambem saiu: e' bind C++ (ThingTypeManager::getItemByName).

    -- Tabela de precos que o loadJson da cyclopedia semeia nos analysers: no
    -- engine deles vem do servidor; aqui sai das medias do market (mesma fonte
    -- do getAverageMarketValue). Copia, porque o loadJson muta o retorno ao
    -- mesclar os precos custom do jogador.
    function g_things.getItemsPrice()
        local prices = {}

        for id, price in pairs(_G.ElyseraMarketAvgPrices or {}) do
            prices[id] = price
        end

        return prices
    end

    -- Categorias do Market: no engine deles os nomes vem do appearances; aqui
    -- derivamos dos proprios assets — id -> nome oficial (marketCategoryNames
    -- acima), so para categorias que tem pelo menos um item marketavel. Sem isso
    -- a lista de categorias ficava so no "Weapons: All" (que o t_market insere
    -- na mao) e nada listava.
    local marketCategoriesCache

    function g_things.getMarketCategories()
        if marketCategoriesCache then
            return marketCategoriesCache
        end

        local categories = {}
        local found = false

        -- 33 = ThingAttrMarket (literal: o gamelib pode nao ter carregado ainda)
        for _, thingType in pairs(g_things.findThingTypeByAttr(33, 0)) do
            local marketData = thingType:getMarketData()

            if marketData and marketCategoryNames[marketData.category] then
                categories[marketData.category] = marketCategoryNames[marketData.category]
                found = true
            end
        end

        -- so cacheia depois que o dat carregou (antes disso a varredura vem vazia)
        if found then
            marketCategoriesCache = categories
        end

        return categories
    end

    -- Aba "Custom" do market deles (mounts/outfits/auras da store, attr 59 do dat
    -- proprio) — nossos assets oficiais nao tem esse dado, aba fica vazia mesmo.
    function g_things.getMarketCustomCategories()
        return {}
    end

    function g_things.getOutfitsEffectsOffsets()
        return {}
    end

    function g_things.setOutfitEffectOffset()
    end
end

-- ===== ThingType: campos de display do dat estendido deles =====
--
-- O dat do RubinOT guarda por item a categoria custom do market e creature/item
-- de preview (mounts/outfits/auras da store). O appearances oficial nao tem nada
-- disso; devolver 0 cai nos fallbacks do proprio modulo (marketData.showAs etc.).
-- Sem estes stubs o t_market morria na PRIMEIRA linha da lista de itens.

if ThingType and not ThingType.getCustomMarket then
    function ThingType:getCustomMarket()
        return 0 -- CustomMarketCategory.None
    end

    function ThingType:getDisplayItem()
        return 0
    end

    function ThingType:getDisplayCreatureMale()
        return 0
    end

    function ThingType:getDisplayCreatureFemale()
        return 0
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

-- ===== Helper (singleton do helper deles) =====
--
-- O `Change Gold` do game_helper chama `Helper.changeGold()` (helper.lua:2879) e o
-- `Helper` inteiro e' um singleton de C++ do client do RubinOT -- aqui ele nao
-- existia nem como tabela, entao o autoChangeGold estourava
-- "attempt to index global 'Helper'" a CADA ciclo do routineChecks (1 s): 6.870
-- linhas de erro numa sessao e nenhuma moeda trocada.
--
-- A troca em si e' do servidor: `data/scripts/actions/items/change_gold.lua` do
-- Canary transforma pilha de 100 gold em 1 platinum e 100 platinum em 1 crystal
-- no `use`. O client so' precisa achar a pilha fechada e usar.
--
-- UMA moeda por chamada de proposito: o routineChecks roda a cada 1 s e o
-- `timeBetweenActions` do servidor e' 200 ms -- disparar a bag inteira de uma vez
-- so' renderia "You are exhausted" e as trocas seriam descartadas.

if not Helper then
    Helper = {}
end

if not Helper.changeGold then
    local COIN_UPGRADE = {
        [3031] = true, -- gold coin   -> platinum coin
        [3035] = true  -- platinum coin -> crystal coin
    }

    local lastChangeGold = 0

    function Helper.changeGold()
        if not g_game.isOnline() then
            return
        end

        if g_clock.millis() - lastChangeGold < 250 then
            return
        end

        for _, container in pairs(g_game.getContainers() or {}) do
            for _, item in pairs(container:getItems() or {}) do
                if COIN_UPGRADE[item:getId()] and item:getCount() == 100 then
                    lastChangeGold = g_clock.millis()
                    g_game.use(item)

                    return
                end
            end
        end
    end

    autoStubSingleton(Helper, 'Helper')
end

-- ===== saida voluntaria x queda de conexao =====
--
-- O `onGameEnd` do characterlist precisa saber se a partida acabou porque o jogador
-- pediu (safeLogout/forceLogout, inclusive o logout implicito do LoginEvent:tryLogin
-- ao trocar de personagem) ou porque a conexao caiu -- so' no segundo caso o
-- Auto Reconnect do helper deve reagendar o login. Marcar aqui, na raiz, cobre os
-- cinco pontos de chamada espalhados pelos modulos.

do
    local voluntaryLogout = false

    local function markVoluntary(native)
        return function(...)
            voluntaryLogout = true

            return native(...)
        end
    end

    if g_game.safeLogout then
        g_game.safeLogout = markVoluntary(g_game.safeLogout)
    end

    if g_game.forceLogout then
        g_game.forceLogout = markVoluntary(g_game.forceLogout)
    end

    -- Zerar no login, e nao na leitura: o onGameEnd do characterlist chega a ser
    -- chamado mais de uma vez pelo mesmo fim de partida, e um "le e zera" deixaria
    -- a segunda passada achando que a saida foi involuntaria -- reagendando login
    -- logo depois de um logout pedido pelo jogador.
    if g_game.loginWorld then
        local nativeLoginWorld = g_game.loginWorld

        function g_game.loginWorld(...)
            voluntaryLogout = false

            return nativeLoginWorld(...)
        end
    end

    function g_game.isVoluntaryLogout()
        return voluntaryLogout
    end
end

-- ===== g_game.sendEquipmentPreset =====
--
-- O botao de Equipment Preset da action bar monta a lista de slots e chama
-- `g_game.sendEquipmentPreset` (actionbar.lua:2235). No client do RubinOT isso e' um
-- bind de C++ que manda um pacote proprio e o SERVIDOR deles veste o set inteiro --
-- aqui a chamada caia no auto-stub logo abaixo: clique sem erro nenhum e sem efeito.
--
-- O Canary nao tem esse opcode, mas tem o `playerEquipItem` (game.cpp:4170), que acha
-- o item na backpack/loot pouch pelo id (+tier) e ja' resolve o slot sozinho, inclusive
-- desequipando arma de duas maos e quiver. Entao o preset vira uma sequencia de
-- `equipItemId`, um por slot.
--
-- Dois detalhes que decidem o comportamento:
--   * o `playerEquipItem` e' TOGGLE -- se o slot ja' tem aquele mesmo item ele
--     DESEQUIPA. Por isso os slots que ja' estao certos sao pulados; sem isso metade
--     do set saia do corpo a cada clique.
--   * cada equip marca `setNextAction(now + timeBetweenActions)` (200 ms) e o
--     servidor so' guarda UMA acao adiada por vez (setNextActionTask sobrescreve a
--     anterior). Disparar os 9 de uma vez perde quase tudo -- daí o escalonamento.

-- rawget de proposito: o auto-stub la' de cima ja' devolve no-op para qualquer
-- chave ausente de g_game, entao um `if not g_game.sendEquipmentPreset` nunca
-- seria verdadeiro e este bloco inteiro seria pulado em silencio.
if not rawget(g_game, 'sendEquipmentPreset') then
    local EQUIP_STEP = 250

    local presetEvent

    local function equipNext(queue, index)
        presetEvent = nil

        if not g_game.isOnline() then
            return
        end

        local entry = queue[index]
        if not entry then
            return
        end

        g_game.equipItemId(entry.itemId, entry.tier)

        if queue[index + 1] then
            presetEvent = scheduleEvent(function()
                equipNext(queue, index + 1)
            end, EQUIP_STEP)
        end
    end

    function g_game.sendEquipmentPreset(entries)
        if not g_game.isOnline() or type(entries) ~= 'table' then
            return
        end

        local player = g_game.getLocalPlayer()
        if not player then
            return
        end

        if presetEvent then
            removeEvent(presetEvent)
            presetEvent = nil
        end

        local queue = {}

        for _, entry in ipairs(entries) do
            local itemId = entry.itemId or 0
            local tier = entry.tier or 0

            -- mesma regra do botao Equip da action bar: com smart mode o que se veste
            -- e' a variante ATIVA do par (energy ring -> energy ring (active)).
            if entry.smartMode and smartList and smartList[itemId] then
                itemId = smartList[itemId]
            end

            if itemId > 0 and entry.slot then
                -- O tier entra na comparacao SEMPRE. Um "tier == 0 ou igual" deixaria
                -- um preset de tier 0 aceitar a peca tier 3 que ja' esta' no corpo e
                -- nunca trocar -- e o `searchForItem` do Canary casa tier exato, entao
                -- e' de fato outra peca.
                local worn = player:getInventoryItem(entry.slot)
                local alreadyOn = worn and worn:getId() == itemId and worn:getTier() == tier

                if not alreadyOn then
                    queue[#queue + 1] = { slot = entry.slot, itemId = itemId, tier = tier }
                end
            end
        end

        table.sort(queue, function(a, b)
            return a.slot < b.slot
        end)

        equipNext(queue, 1)
    end
end
