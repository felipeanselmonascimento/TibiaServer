-- Ponte Canary/mehah -> mod game_store do RubinOT.
--
-- O mod (decompilado do client deles) escuta eventos que o C++ DELES emitia
-- (onStoreCategories, onStoreOffers, onStoreHomeOffers...) com tabelas "ricas"
-- (offer.offers[], disabledReasons[], filter, bundles...). O nosso C++ (mehah)
-- parseia os MESMOS pacotes do Canary mas emite onParseStore* com outro formato
-- (storeData.offers[].subOffers[]...). Este arquivo traduz um dialeto no outro
-- e adapta as chamadas de envio (g_game.requestStoreOffers com openType
-- numerico etc.) para os binds que existem aqui.
--
-- Carregado por ULTIMO no store.otmod: embrulha init()/terminate() do store.lua
-- para conectar/desconectar os tradutores junto com o resto.

local ReasonBase = 1 -- indices de disable reason do Canary sao 0-based; Lua e 1-based
local HOME_NO_DISABLED = 65535 -- sentinela do C++ (staticdata.h) para "sem disable reason"

local descriptionCache = {}

-- ===== envio: dialeto RubinOT -> binds nossos =====

local origRequestStoreOffers = g_game.requestStoreOffers
local origBuyStoreOffer = g_game.buyStoreOffer

-- No engine deles: requestStoreOffers(openType, texto, offerId). No nosso o bind
-- homonimo e requestStoreOffers(categoryName, subCategory, sortOrder, serviceType)
-- e cada openType tem um bind proprio.
function g_game.requestStoreOffers(openType, text, offerId)
    if type(openType) == "string" then -- assinatura mehah, passthrough
        return origRequestStoreOffers(openType, text or "", offerId or 0, 0)
    end

    if openType == OPEN_HOME then
        g_game.sendRequestStoreHome()
    elseif openType == OPEN_CATEGORY then
        origRequestStoreOffers(text or "", "", 0, 0)
    elseif openType == OPEN_USEFUL_THINGS then
        g_game.sendRequestUsefulThings(offerId or 0)
    elseif openType == OPEN_OFFER then
        g_game.sendRequestStoreOfferById(offerId or 0, 0, 0)
    elseif openType == OPEN_SEARCH then
        g_game.sendRequestStoreSearch(text or "", 0, 0)
    else
        g_logger.warning(string.format("game_store/compat: requestStoreOffers openType %s sem mapeamento", tostring(openType)))
    end
end

-- Deles: buyStoreOffer(id, action, name, sexByte, daily, world) (6 args, varios
-- opcionais/nil). Nosso bind: buyStoreOffer(offerId, action, name, type, location)
-- com todos obrigatorios -- normaliza os nil.
function g_game.buyStoreOffer(offerId, action, name, extraByte, _daily, world)
    return origBuyStoreOffer(offerId, action or 0, name or "", extraByte or 0, world or "")
end

-- O Canary nao responde ao C_GetOfferDescription: ele ja EMPURRA a descricao de
-- cada offer (0xEA) junto do pacote de offers. Cacheia e responde localmente.
function g_game.requestOfferDescription(offerId)
    local description = descriptionCache[offerId]
    if description then
        onStoreDescription(offerId, description)
    end
end

-- Icones PNG baixados (ex.: Exalted Dust, 32x32): a loja deles desenha o PNG
-- no tamanho NATURAL (o image-auto-resize encolhe o widget para o tamanho da
-- imagem). O unico ajuste e centralizar o icone menor dentro da zona de 64px
-- da lista de ofertas (aqui ele ficava colado no canto) e desligar a
-- suavizacao (pixel art nitida).
function Store.downloadImage(_, requestId, path, showDisabled)
    HTTP.downloadImage(Store.url .. path, function(localPath, err)
        if err then
            if DEVELOPERMODE then
                g_logger.warning("HTTP error: " .. err .. " - " .. Store.url .. path)
            end

            return
        end

        local widget = Store.imageRequests[requestId]

        if not widget then
            return
        end

        widget:setImageSmooth(false)
        widget:setImageSource(localPath, false)

        widget.imagePath = localPath

        -- centraliza PNG menor que 64 na moldura do icone da lista de ofertas
        -- (id "image" filho direto do box de oferta, que tem >= 200 de largura)
        local parent = widget:getParent()

        -- preview da direita (infopanel): desenha no tamanho NATIVO, igual ao
        -- que o fitItemNative faz com o item -- senao o PNG estica na moldura
        -- inteira (126x126) e um icone de 32 px fica 4x maior que um item
        if parent and parent:getId() == "infopanel" then
            Offers.fitImageNative(widget)
        end

        if widget:getId() == "image" and parent and parent:getWidth() >= 200 then
            local w, h = widget:getWidth(), widget:getHeight()

            if w > 0 and w < 64 then
                widget:setMarginLeft(10 + math.floor((64 - w) / 2))
            end

            if h > 0 and h < 64 then
                widget:setMarginTop(10 + math.floor((64 - h) / 2))
            end
        end

        if showDisabled and widget.disabled then
            widget.disabled:setVisible(true)
        end
    end)
end

-- rubinot_compat devolve 0 fixo; aqui da para ser honesto via resource balance
-- (RESOURE_COIN_TRANSFERRABLE = 91, const.h)
function g_game.getTransferableTibiaCoins()
    local player = g_game.getLocalPlayer()
    return player and (player:getResourceBalance(91) or 0) or 0
end

-- ===== abrir a loja direto numa categoria =====
--
-- Usado pelos botoes de XP Boost (skills/topbar): alem de pedir as ofertas da
-- categoria, seleciona ela na arvore lateral como se o jogador tivesse clicado
-- (expande o pai e destaca o filho). Com a loja fechada a navegacao fica
-- pendente e a janela SO aparece quando as ofertas da categoria chegam
-- (bridgeProducts): sem isso o jogador via a Home abrir e depois trocar de
-- tela. A Home dessa sequencia nem e renderizada (bridgeHome pula).

local pendingCategory = nil

local function selectCategoryByName(name)
    if not StoreWindow or not Categories.categoryTable then
        return false
    end

    for index, category in pairs(Categories.categoryTable) do
        local treeItem = StoreWindow.categories:getChildById(tostring(index))

        if treeItem then
            if category.name == name then
                if Categories.selectTreeItem == treeItem.mainButton then
                    -- ja selecionada (onSelectCategory retornaria cedo, sem request)
                    if not (Offers.displayPanel and Offers.displayPanel:getId() == name) then
                        g_game.requestStoreOffers(OPEN_CATEGORY, name, 0)
                    end
                else
                    Categories:onSelectCategory(treeItem.mainButton)
                end

                return true
            end

            for childIndex, child in ipairs(category.childs or {}) do
                if child.name == name then
                    -- expande o pai sem disparar request (o clique no filho ja manda)
                    Categories:onSelectCategory(treeItem.mainButton, true)

                    local panel = treeItem:getChildById("panel")
                    local button = panel and panel:getChildById("TreeButton" .. childIndex)

                    if button and button.onClick then
                        -- filho ja selecionado nao re-envia o request no onClick;
                        -- se o painel atual e outro (ex.: Home), pede na mao
                        local wasSelected = button:isOn()

                        button.onClick()

                        if wasSelected and not (Offers.displayPanel and Offers.displayPanel:getId() == name) then
                            g_game.requestStoreOffers(OPEN_CATEGORY, name, 0)
                        end

                        return true
                    end

                    return false
                end
            end
        end
    end

    return false
end

function Store.openToCategory(name)
    if StoreWindow and StoreWindow:isVisible() then
        if not selectCategoryByName(name) then
            -- catalogo sem a categoria (nome mudou?): pelo menos mostra as ofertas
            g_game.requestStoreOffers(OPEN_CATEGORY, name, 0)
        end

        return
    end

    pendingCategory = name

    g_game.openStore()

    -- rede de seguranca: se as ofertas da categoria nao chegarem (erro do
    -- servidor, categoria sumida), mostra a loja como estiver em vez de
    -- deixar a janela presa escondida
    scheduleEvent(function()
        if pendingCategory == name then
            pendingCategory = nil

            if StoreWindow and not StoreWindow:isVisible() and g_game.isOnline() then
                showStoreWindow()
            end
        end
    end, 3000)
end

-- ===== recepcao: onParseStore* (mehah) -> handlers do mod =====

local function toRubinSubOffer(sub)
    local disabledReasons = {}
    if sub.disabled then
        disabledReasons[1] = { reasonId = (sub.reasonIdDisable or 0) + ReasonBase }
    end

    return {
        id = sub.id or 0,
        count = math.max(sub.count or 1, 1),
        price = sub.price or 0,
        coinType = sub.coinType or COIN_TYPE_DEFAULT,
        basePrice = sub.basePrice or 0,
        saleValidUntilTimestamp = sub.validUntil or 0,
        disabledReasons = disabledReasons,
        disabledReason = ""
    }
end

local function toRubinOffer(offer)
    local subs = {}

    for _, sub in ipairs(offer.subOffers or {}) do
        subs[#subs + 1] = toRubinSubOffer(sub)
    end

    if #subs == 0 then
        subs[1] = toRubinSubOffer({})
    end

    local first = (offer.subOffers or {})[1] or {}

    return {
        id = first.id or 0,
        name = offer.name or "",
        state = first.state or OFFER_STATE_NONE,
        icon = offer.icon or "",
        itemId = offer.itemId or 0,
        offerType = offer.type or 0, -- 1 mount, 2 outfit, 3 item, 4 hireling (iguais nos dois)
        mountId = offer.mountId or 0,
        type = offer.outfitId or 0,
        head = offer.outfitHead or 0,
        body = offer.outfitBody or 0,
        legs = offer.outfitLegs or 0,
        feet = offer.outfitFeet or 0,
        maleOutfit = offer.maleOutfitId or 0,
        tryMode = 0, -- try-on: sem opcode no Canary; 0 esconde o botao
        TimesBought = offer.popularityScore or 0,
        filter = "",
        bundles = {},
        internalType = 0,
        nextTransferTime = 0,
        availableWorlds = {},
        RequiresConfiguration = offer.configurable and 1 or 0,
        offers = subs
    }
end

local function homeToRubinOffer(offer)
    local disabledReasons = {}
    local reasonIndex = offer.disabledReasonIndex or HOME_NO_DISABLED

    if reasonIndex ~= HOME_NO_DISABLED then
        disabledReasons[1] = { reasonId = reasonIndex + ReasonBase }
    end

    local outfit = offer.outfit or {}

    return {
        id = offer.id or 0,
        name = offer.name or "",
        state = offer.unknownByte2 or OFFER_STATE_NONE, -- o Canary manda o state nessa posicao
        icon = offer.icon or "",
        itemId = offer.itemType or 0,
        offerType = offer.type or 0,
        mountId = offer.mountClientId or 0,
        type = offer.sexId or 0,
        head = outfit.lookHead or 0,
        body = outfit.lookBody or 0,
        legs = outfit.lookLegs or 0,
        feet = outfit.lookFeet or 0,
        maleOutfit = 0,
        tryMode = 0,
        TimesBought = offer.popularityScore or 0,
        filter = "",
        bundles = {},
        internalType = 0,
        nextTransferTime = 0,
        availableWorlds = {},
        RequiresConfiguration = 0,
        discountPrice = offer.price or 0,
        coinType = offer.coinType or COIN_TYPE_DEFAULT,
        offers = {
            {
                id = offer.id or 0,
                count = 1,
                price = offer.price or 0,
                coinType = offer.coinType or COIN_TYPE_DEFAULT,
                basePrice = 0,
                saleValidUntilTimestamp = 0,
                disabledReasons = disabledReasons,
                disabledReason = ""
            }
        }
    }
end

local function bridgeCategories(categories)
    local list = {}

    for _, category in ipairs(categories or {}) do
        list[#list + 1] = {
            name = category.name or "",
            parent = category.parent or "",
            icon = (category.icons and category.icons[1]) or ""
        }
    end

    if pendingCategory then
        -- navegacao direta: monta a arvore com a janela ainda escondida e
        -- clica na categoria alvo (o request sai daqui); quem mostra a janela
        -- e o bridgeProducts, ja com o painel certo na tela
        local target = pendingCategory

        Categories:configure(list)

        if not selectCategoryByName(target) then
            -- categoria sumiu do catalogo: volta ao fluxo normal (Home)
            pendingCategory = nil

            showStoreWindow()
        end

        return
    end

    onStoreCategories(list)
end

-- O onSelectionOffer registra o download do preview em infopanel.image.image —
-- filho que NAO existe (nil): o callback jogava a imagem fora e o preview de
-- oferta com icone PNG ficava vazio. Um auto-campo apontando para o proprio
-- widget conserta o registro sem tocar no codigo deles.
local function fixInfopanelImage()
    local panel = Offers and Offers.displayPanel
    local info = panel and panel:recursiveGetChildById("infopanel")
    local image = info and info:getChildById("image")

    if image and not image:getChildById("image") then
        image.image = image
    end
end

local function bridgeProducts(storeData)
    if not storeData then
        return
    end

    local offers = {}

    for _, offer in ipairs(storeData.offers or {}) do
        offers[#offers + 1] = toRubinOffer(offer)
    end

    local reasons = storeData.disableReasons or {}

    if storeData.categoryName == "Search" then
        onStoreSearchOffers(storeData.categoryName, offers, storeData.tooManyResults or false, reasons)
    else
        onStoreOffers(storeData.categoryName or "", offers, storeData.redirectId or 0, 0, storeData.menuFilter or {}, "", reasons)
    end

    fixInfopanelImage()

    -- fecho da navegacao direta: as ofertas da categoria alvo chegaram com a
    -- janela escondida -- mostra a loja ja na tela certa, sem flash de Home
    if pendingCategory and storeData.categoryName == pendingCategory then
        pendingCategory = nil

        if StoreWindow and not StoreWindow:isVisible() then
            showStoreWindow()
        end
    end
end

local function bridgeHome(storeData)
    if not storeData then
        return
    end

    -- navegacao direta em andamento: a Home dessa sequencia nem e renderizada
    -- (a janela esta escondida e o painel final sera o da categoria pedida)
    if pendingCategory then
        return
    end

    local offers = {}

    for _, offer in ipairs(storeData.offers or {}) do
        offers[#offers + 1] = homeToRubinOffer(offer)
    end

    local banners = {}

    for _, banner in ipairs(storeData.banners or {}) do
        banners[#banners + 1] = { banner.image or "", banner.bannerType or 0, banner.offerId or 0 }
    end

    if #banners == 0 then
        -- HomeOffer.configurePanels indexa homePanel sem guarda; com lista vazia
        -- estoura. Um sentinela com caminho vazio so gera um download que falha
        -- em silencio.
        banners[1] = { "", 0, 0 }
    end

    onStoreHomeOffers("Home", offers, math.max(storeData.bannerDelay or 10, 3), banners, storeData.disableReasons or {}, 0, {})
end

local function bridgeCoins(coins, transferableCoins)
    onCoinBalance(coins or 0, transferableCoins or 0, 0)
end

local function bridgePurchaseStatus(message)
    onStorePurchase(message or "")
end

local function bridgeHistory(currentPage, pageCount, entries)
    local list = {}

    for _, entry in ipairs(entries or {}) do
        -- tupla do C++: {time, mode, amount, coinType, productName}
        list[#list + 1] = {
            description = os.date("%Y-%m-%d, %H:%M:%S", entry[1] or 0),
            price = entry[3] or 0,
            name = entry[5] or ""
        }
    end

    onStoreTransactionHistory(currentPage or 0, pageCount or 1, list)
end

local function bridgeError(message, errorType)
    onStoreError(errorType or 0, message or "")
end

local function bridgeDescription(offerId, description)
    descriptionCache[offerId] = description or ""

    -- se a offer ja esta na tela, atualiza direto (o mod ignora ids desconhecidos)
    onStoreDescription(offerId, description or "")
end

local function bridgePurchaseData(offerId, purchaseType)
    onRequestPurchaseData(offerId, purchaseType)
end

local bridgeEvents = {
    onParseStoreGetCategories = bridgeCategories,
    onParseStoreCreateProducts = bridgeProducts,
    onParseStoreCreateHome = bridgeHome,
    onParseStoreGetCoin = bridgeCoins,
    onParseStoreGetPurchaseStatus = bridgePurchaseStatus,
    onParseStoreGetHistory = bridgeHistory,
    onParseStoreError = bridgeError,
    onParseStoreOfferDescriptions = bridgeDescription,
    onRequestPurchaseData = bridgePurchaseData
}

-- ===== escala do preview de montaria =====

-- O `Offers.mountScales` do mod e a lista de montarias cujo canvas nao cabe no
-- desenho padrao: para elas a loja pede fit + caixa maior, no lugar do padding
-- rect. Eles so tinham a 2716; o Frozen Vulpes (2660) e 4x4 e cai no mesmo caso
-- -- sem a entrada ele sai com metade do tamanho das outras montarias, porque o
-- Creature::draw encaixa um framebuffer de 128 px dentro do quadrado de 64.
local BIG_MOUNTS = {
    [2660] = { widgetSize = "128 128", scale = 1 }, -- Frozen Vulpes
}

-- ===== acoplamento no ciclo de vida do modulo =====

local baseInit = init
local baseTerminate = terminate

function init()
    baseInit()

    for mountId, escala in pairs(BIG_MOUNTS) do
        Offers.mountScales[mountId] = escala
    end
    connect(g_game, bridgeEvents)

    -- Character Bazaar depende de opcodes proprios do RubinOT que nao existem
    -- no Canary; esconde o botao ate portarmos o sistema.
    local auctionButton = StoreWindow and StoreWindow.coinsPanel and StoreWindow.coinsPanel:getChildById("auctionCharacter")
    if auctionButton then
        auctionButton:setVisible(false)
    end
end

function terminate()
    disconnect(g_game, bridgeEvents)
    descriptionCache = {}
    baseTerminate()
end
