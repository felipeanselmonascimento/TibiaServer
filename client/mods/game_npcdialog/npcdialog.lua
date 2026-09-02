-- Janela de dialogo de NPC -- port do `TNpcModal` do RubinOT.
--
-- No cliente deles essa tela e' C++ (nao tem .otui no acervo). O layout do
-- `npcdialog.otui` e os dados desta tabela sairam de emular no Unicorn a funcao que a
-- monta -- ver `tools/rubinot_ui/dump_screen.py`. A logica aqui e' nossa, ligada nos
-- eventos que o NOSSO engine emite.
--
-- Ela substitui a aba "NPCs" do console como lugar da conversa: e' o que a opcao
-- `showNpcDialogInNewWindow` do dataset deles liga (e que vinha ligada sem nada do
-- outro lado -- ver game_npctrade).

npcDialogWindow = nil
npcConsole = nil
consoleTextEdit = nil
buttonsPanel = nil
npcNameLabel = nil
npcOutfit = nil

local MAX_LINES = 60
local NPC_COLOR = '#5FF7F7'
-- fala do jogador para NPC e' AZUL (`privatePlayerToNpc` = TextColors.blue no
-- const.lua); o amarelo que eu tinha posto e' o de say normal
local OWN_COLOR = '#9F9DFD'
local INFO_COLOR = '#FFFFFF'
local KEYWORD_COLOR = '#1f9ffe'
local ICON = 35

-- Botoes de resposta rapida. `clip` e' o X do icone na folha `icons-npcdialog`
-- (455x70 = 13 icones de 35 px; linha de baixo = pressionado) e sai do 3o argumento
-- do createButton deles (`0x1406600f0`), lido em 0x14065bb8c..0x14065be80.
--
-- QUANDO cada botao aparece: quem manda e' o SERVIDOR, no pacote 0x1C
-- (`onNpcChatWindow(data)` -> `data.buttons` = { {id, text}, ... }). O `id` e' o
-- `KeywordButtonIcon` do `staticdata.h`, que e' o MESMO enum do `BUTTON` do
-- `data/modules/scripts/npc/npc_dialog.lua` do Canary -- ver `serverId` abaixo. E' de
-- la' que sai o banco do Naji, o `sail` do barqueiro etc., a partir do
-- `npcConfig.flags.profession` de cada NPC.
--
-- A regra da palavra-chave no texto continua aqui como FALLBACK, para servidor que
-- nao emita o 0x1C (Canary sem o npc_dialog.lua, TFS antigo): enquanto nenhum pacote
-- chegar a janela se vira com `always` + `keyword`.
local QUICK_BUTTONS = {
	{ id = 'yesButton', clip = 0, say = 'yes', tooltip = 'Yes', always = true, serverId = 7 },
	{ id = 'noButton', clip = 35, say = 'no', tooltip = 'No', always = true, serverId = 8 },
	{ id = 'byeButton', clip = 70, say = 'bye', tooltip = 'Bye', always = true, serverId = 9 },
	{ id = 'tradeButton', clip = 105, say = 'trade', tooltip = 'Trade', always = true, serverId = 0 },
	{ id = 'tradesupplyButton', clip = 140, say = 'trade supply', tooltip = 'Trade supply', keyword = 'supply', serverId = 1 },
	{ id = 'tradeequipmentButton', clip = 175, say = 'trade equipment', tooltip = 'Trade equipment', keyword = 'equipment', serverId = 2 },
	{ id = 'withdrawButton', clip = 210, say = 'withdraw', tooltip = 'Withdraw', keyword = 'withdraw', serverId = 5 },
	{ id = 'depositallButton', clip = 245, say = 'deposit all', tooltip = 'Deposit all', keyword = 'deposit', serverId = 4 },
	{ id = 'balanceButton', clip = 280, say = 'balance', tooltip = 'Balance', keyword = 'balance', serverId = 6 },
	{ id = 'travelButton', clip = 315, say = 'passage', tooltip = 'Passage', keyword = 'passage', serverId = 3 },
	{ id = 'missionButton', clip = 350, say = 'mission', tooltip = 'Mission', keyword = 'mission' },
	{ id = 'sellallButton', clip = 385, say = 'sell all', tooltip = 'Sell all', keyword = 'sell all' },
	{ id = 'adventurerButton', clip = 420, say = 'adventurer stone', tooltip = "Adventurer's stone", keyword = 'adventurer', serverId = 12 }
}

-- KeywordButtonIcon -> entrada da folha. Missao e sell all sao so' do RubinOT: nao
-- existem no enum, so' saem no fallback. O 12 (pedra do aventureiro) e' extensao
-- NOSSA do enum: o npc_dialog.lua do server manda quando o NPC tem o keyword
-- "adventurer stone" na raiz (curandeiros de templo).
local BUTTON_BY_SERVER_ID = {}

for _, entry in ipairs(QUICK_BUTTONS) do
	if entry.serverId then
		BUTTON_BY_SERVER_ID[entry.serverId] = entry
	end
end

local currentNpcName = nil
local chatEnabled = true
local buttons = {}
-- lista que veio no ultimo 0x1C; `nil` = servidor mudo, cai no fallback de palavra-chave
local serverButtons = nil
-- o servidor ja' falou 0x1C alguma vez nesta sessao? entao e' ELE quem abre e fecha a
-- janela, e a fala de NPC sozinha nao abre mais nada
local serverDriven = false
-- `g_clock.millis()` do ultimo fechamento deliberado (bye / X / closeNpcChannel)
local closedAt = 0

local function stamp()
	return os.date('%H:%M:%S')
end

local function npcCreature()
	if not currentNpcName or not g_game.isOnline() then
		return nil
	end

	local player = g_game.getLocalPlayer()

	if not player then
		return nil
	end

	for _, creature in ipairs(g_map.getSpectatorsInRange(player:getPosition(), false, 8, 6)) do
		if creature:isNpc() and creature:getName() == currentNpcName then
			return creature
		end
	end

	return nil
end

local refreshOutfit

function refreshOutfit()
	local creature = npcCreature()

	-- so' troca quando acha: se o NPC saiu do alcance (ou a fala chegou antes do
	-- creature aparecer) o pedestal continua com o boneco de antes, em vez de esvaziar
	if creature then
		npcOutfit:setOutfit(creature:getOutfit())
		npcOutfit:setDirection(2)      -- virado para o jogador
		npcOutfit:setCenter(true)
		npcOutfit:setVisible(true)
	elseif not npcOutfit:isVisible() then
		-- ainda sem boneco: tentar de novo quando o creature entrar na lista
		scheduleEvent(function()
			if isVisible() then
				refreshOutfit()
			end
		end, 500)
	end
end

-- Redesenha a fileira. Com pacote do servidor a lista dele e' a verdade INTEIRA (some
-- ate' o `trade` fixo, se o NPC nao vender nada); sem pacote, volta ao `always`.
--
-- A ordem dos botoes e' a da folha, nao a do pacote: o servidor manda yes/no/bye antes
-- do trade, e seguir isso mudaria o desenho da janela a cada NPC.
local function applyButtons()
	for _, entry in ipairs(QUICK_BUTTONS) do
		local button = buttons[entry.id]

		button.sayText = entry.say
		button:setVisible(not serverButtons and entry.always == true)
	end

	for _, sent in ipairs(serverButtons or {}) do
		local entry = BUTTON_BY_SERVER_ID[sent.id]

		if entry then
			-- o texto do botao e' o do SERVIDOR: e' a palavra que o keywordHandler dele
			-- espera ("deposit all", "sail"...), que nem sempre e' a legenda do icone
			buttons[entry.id].sayText = sent.text
			buttons[entry.id]:setVisible(true)
		end
	end

	buttonsPanel:updateLayout()
end

local function resetButtons()
	serverButtons = nil
	applyButtons()
end

-- Fallback para servidor que nao emite o 0x1C: a fala do NPC e' que revela os botoes
-- extras (o "trade" no texto acende o icone da bolsa, etc.). Com o pacote na mao isto
-- nao roda -- senao a palavra "balance" numa frase acenderia botao que o NPC nao tem.
local function revealButtons(text)
	if serverButtons then
		return
	end

	local lower = text:lower()
	local changed = false

	for _, entry in ipairs(QUICK_BUTTONS) do
		if entry.keyword and not buttons[entry.id]:isVisible() and lower:find(entry.keyword, 1, true) then
			buttons[entry.id]:setVisible(true)
			changed = true
		end
	end

	if changed then
		buttonsPanel:updateLayout()
	end
end

local sayToNpc

local function addLine(text, color)
	local label = g_ui.createWidget('NpcDialogLabel', npcConsole)

	label:setColor(color)

	-- a largura do label sai do `margin-right: 14` no otui, nao daqui: o
	-- `UIVerticalLayout` do npcConsole redefine a largura de todo filho como
	-- `paddingRect - marginLeft - marginRight` e atropela qualquer setWidth

	-- Palavra-chave do NPC vem entre chaves (`ask me for a {trade}`). Duas marcacoes
	-- diferentes tem de sair daqui, e faltava uma:
	--
	--   `{trecho, cor}`                    -> pinta (setColoredText)
	--   `[text-event]trecho[/text-event]`  -> torna CLICAVEL
	--
	-- So' a cor nao basta: o `getTextByPos`, de quem o clique depende, le o mapa
	-- `m_rectToWord`, e o `UIWidget::updateRectToWord` desiste na primeira linha se
	-- `m_textEvents` estiver vazio -- e `m_textEvents` so' nasce do `[text-event]`
	-- (`processCodeTags`, uiwidgettext.cpp). Sem a tag o texto fica azul e morto, que
	-- era o sintoma. O `\1` na frente da palavra e' o marcador de "sem sublinhado" que
	-- o proprio processCodeTags entende -- o Tibia nao sublinha palavra-chave de NPC.
	if text:find('{') then
		local keywords = {}

		for word in text:gmatch('{(.-)}') do
			keywords[word:lower()] = true
		end

		label:setColoredText((text:gsub('{(.-)}',
			'{[text-event]\1%1[/text-event], ' .. KEYWORD_COLOR .. '}')))

		label:setEventListener(EVENT_TEXT_CLICK)
		label:setEventListener(EVENT_TEXT_HOVER)

		label.onTextClick = function(_, clicked)
			-- `getTextByPos` nem sempre devolve a palavra limpa: pode vir com a
			-- pontuacao colada ("trade.") ou com o trecho inteiro. Em vez de exigir
			-- igualdade, procurar qual das palavras-chave esta' no que foi clicado.
			local hit = (clicked or ''):lower()

			for word in pairs(keywords) do
				if hit:find(word, 1, true) then
					sayToNpc(word)
					return
				end
			end
		end

		-- cursor de mao sobre a palavra, como o console faz no `onTextHoverChange`
		label.onTextHoverChange = function(_, _, hovered)
			if hovered then
				g_mouse.pushCursor('pointer')
			else
				g_mouse.popCursor('pointer')
			end
		end
	else
		label:setText(text)
	end

	-- com `align-bottom` o BLOCO inteiro encosta no rodape, mas a ordem dentro dele
	-- continua normal (indice 1 no topo). Entao e' so' anexar -- mexer no indice, como
	-- na 1a versao, deixava a conversa de tras para a frente.
	local children = npcConsole:getChildren()

	while #children > MAX_LINES do
		children[1]:destroy()
		children = npcConsole:getChildren()
	end

	npcConsole:updateLayout()

	local bar = npcDialogWindow:recursiveGetChildById('npcConsoleScrollBar')

	if bar then
		addEvent(function()
			bar:setValue(bar:getMaximum())
		end)
	end
end

function sayToNpc(text)
	if not g_game.isOnline() or text == '' then
		return
	end

	-- `Game::talkPrivate` do nosso engine e' (mode, receiver, message) -- TRES
	-- argumentos. O 4o (worldId) e' extensao do chat entre mundos deles e nao existe
	-- aqui; o receiver nao pode ir vazio, que o C++ retorna cedo e nada e' enviado.
	g_game.talkPrivate(MessageModes.NpcTo, currentNpcName or '', text)
	addLine(stamp() .. ' ' .. g_game.getCharacterName() .. ': ' .. text, OWN_COLOR)

	-- a conversa tambem tem de aparecer na aba NPCs do console: a fala do NPC chega la'
	-- pelo sinal do servidor, mas a NOSSA so' existe aqui -- e' preciso empurrar
	local player = g_game.getLocalPlayer()

	if player and modules.game_console then
		modules.game_console.onTalk(g_game.getCharacterName(), player:getLevel(),
			MessageModes.NpcTo, text, 0, player:getPosition())
	end
end

function show(npcName)
	local isNew = npcName and npcName ~= currentNpcName

	if npcName then
		currentNpcName = npcName
		npcNameLabel:setText(npcName)
	end

	if isNew or not npcDialogWindow:isVisible() then
		npcConsole:destroyChildren()
		-- `applyButtons`, nao `resetButtons`: com dois NPCs por perto os dois cumprimentam,
		-- e a fala (que vem ~1 s depois do pacote, pelo addEvent do `NpcHandler:say`)
		-- troca o NPC em foco. Jogar a lista do servidor fora nessa troca deixava a
		-- janela com os quatro botoes do fallback -- a lista so' morre quando a conversa
		-- acaba (`hide`, 0x1C de fechamento, fim de jogo).
		applyButtons()
		npcDialogWindow:show()
		npcDialogWindow:raise()
		addLine(stamp() .. ' Talking to ' .. (currentNpcName or '?') .. '.', INFO_COLOR)
	end

	refreshOutfit()
	consoleTextEdit:focus()
end

function hide()
	npcDialogWindow:hide()
	resetButtons()
	closedAt = g_clock.millis()

	if g_game.isOnline() then
		g_game.closeNpcChannel()
	end
end

function isVisible()
	return npcDialogWindow and npcDialogWindow:isVisible()
end

function onSendText()
	local text = consoleTextEdit:getText()

	consoleTextEdit:clearText()
	sayToNpc(text)
end

function toggleChat()
	chatEnabled = not chatEnabled

	local button = npcDialogWindow:recursiveGetChildById('toggleChat')

	button:setText(chatEnabled and 'Chat On' or 'Chat Off')
	consoleTextEdit:setEnabled(chatEnabled)

	if chatEnabled then
		consoleTextEdit:focus()
	end
end

-- Pacote 0x1C: e' o servidor dizendo com quem se esta' falando e quais botoes essa
-- conversa tem. Ele chega ANTES da fala do NPC -- o `NpcHandler:say` do Canary joga a
-- saudacao num addEvent de `talkDelayTimeForOutgoingMessages` --, entao e' AQUI que a
-- janela abre; o `onTalk` seguinte ja' vem com o mesmo nome e nao reinicia nada.
function onNpcChatWindow(data)
	local npcIds = data.npcIds or {}
	-- o ultimo da lista e' o NPC da vez (e' o que o `sendWindow` usa para montar os
	-- botoes); os anteriores sao conversas ainda abertas com outros NPCs
	local creature = #npcIds > 0 and g_map.getCreatureById(npcIds[#npcIds]) or nil

	-- o servidor so' manda isto com o NPC em talk range, entao o creature esta' na lista
	-- do cliente; se mesmo assim faltar, deixa a janela para o `onTalk` abrir
	if creature then
		show(creature:getName())
	end

	serverDriven = true
	serverButtons = data.buttons or {}
	applyButtons()
end

function onNpcChatWindowClose()
	serverDriven = true
	npcDialogWindow:hide()
	resetButtons()
	closedAt = g_clock.millis()
end

-- fala de NPC chega pelo sinal generico; o balao sobre a cabeca continua com o console
function onTalk(name, level, mode, text)
	if mode ~= MessageModes.NpcFrom and mode ~= MessageModes.NpcFromStartBlock then
		return
	end

	-- A despedida ("Good bye.") chega ~1 s DEPOIS do clique no bye, porque o
	-- `NpcHandler:say` do Canary atrasa toda fala num addEvent -- e reabria a janela que
	-- o proprio bye tinha acabado de fechar. Com o 0x1C na mesa quem manda abrir e'
	-- SO' ele; sem o pacote, ignora fala de NPC logo depois de um fechamento nosso.
	if not isVisible() and (serverDriven or g_clock.millis() - closedAt < 3000) then
		return
	end

	show(name)
	revealButtons(text)
	addLine(stamp() .. ' ' .. name .. ': ' .. text, NPC_COLOR)
end

-- Largura da janela: 397 fechada (valor do binario deles) e +202 com a loja aberta --
-- 202 e' exatamente a margem direita do `verticalSeparator` no dump, ou seja o espaco
-- que a coluna de compra ocupa la'. A lista em si continua sendo a do game_npctrade.
local COLLAPSED_WIDTH = 397
local TRADE_WIDTH = 202

-- ===== coluna da loja =====
--
-- Os widgets sao os do `tradePanel` do dump; os DADOS vem do game_npctrade, que ja'
-- recebe e normaliza o pacote (tradeItems[BUY]/[SELL], playerItems, getPlayerMoney).
-- Nada de reparentar a janela dele -- foi o erro da 1a tentativa: o `addToPanels` do
-- `show()` dele reancorava a janela de volta no painel lateral.
local tradeHost = nil
local tradeWidgets = {}
local tradeType = nil          -- BUY (1) ou SELL (2), mesma convencao do npctrade
local selectedTrade = nil
local tradeRadio = nil         -- selecao unica na lista

-- Texto da linha, no formato deles: nome numa linha, "Price: N, P.PP oz" na outra,
-- cortado com reticencias e com o texto inteiro no tooltip quando nao cabe.
local NEWLINE = string.char(10)

local function tradeRowText(entry)
	local price = 'Price: ' .. entry.price

	if (entry.weight or 0) > 0 then
		price = price .. string.format(', %.2f oz', entry.weight)
	end

	local function short(text, limit)
		if #text <= limit then
			return text, false
		end

		return text:sub(1, limit) .. '...', true
	end

	local name, cutName = short(entry.name, 15)
	local shortPrice, cutPrice = short(price, 16)

	local full = entry.name .. NEWLINE .. price

	return name .. NEWLINE .. shortPrice, (cutName or cutPrice) and full or nil
end

local function npctrade()
	return modules.game_npctrade
end

local function tradeList()
	local T = npctrade()

	if not T or not T.tradeItems then
		return {}
	end

	return T.tradeItems[tradeType] or {}
end

local function canTrade(entry)
	local T = npctrade()

	if tradeType == 2 then
		return T.getSellQuantity(entry.ptr) > 0
	end

	return T.getPlayerMoney() >= entry.price
end

local function refreshAmount()
	local amount = tonumber(tradeWidgets.amountText:getText()) or 1
	local price = selectedTrade and selectedTrade.price or 0

	tradeWidgets.priceLabel:setText(amount * price)
	tradeWidgets.goldLabel:setText(npctrade() and npctrade().getPlayerMoney() or 0)
end

-- Teto do Amount, o mesmo calculo do refreshItem do painel lateral: vender e'
-- limitado pelo que se carrega (getSellQuantity ja desconta o equipado);
-- comprar, pelo dinheiro e pela capacidade livre. Sem isto o scroll ficava no
-- 100 do estilo e dava para "vender" 100 cordas tendo 2 -- o servidor recusava
-- e o botao parecia quebrado.
local function maxTradeAmount(entry)
	local T = npctrade()

	if not entry or not T then
		return 0
	end

	local cap = T.getMaxAmount(entry) -- 10000 stackable / 100 nao (teto do protocolo)

	if tradeType == 2 then
		return math.max(0, math.min(cap, T.getSellQuantity(entry.ptr)))
	end

	local byMoney = math.floor(T.getPlayerMoney() / math.max(1, entry.price))
	local byCapacity = uint32Max

	if not T.isIgnoreCapacity() and (entry.weight or 0) > 0 then
		byCapacity = math.floor(g_game.getLocalPlayer():getFreeCapacity() / entry.weight)
	end

	return math.max(0, math.min(cap, byMoney, byCapacity))
end

local function applyAmountLimits(entry, keepValue)
	local max = maxTradeAmount(entry)
	local scroll = tradeWidgets.quantityScroll
	local current = tonumber(tradeWidgets.amountText:getText()) or 1

	scroll:setMaximum(max)
	scroll:setMinimum(math.min(1, max))

	-- vender ja nasce no maximo (o painel lateral faz igual); comprar, em 1
	local value

	if keepValue then
		value = math.max(math.min(current, max), math.min(1, max))
	else
		value = tradeType == 2 and max or math.min(1, max)
	end

	scroll:setValue(value)
	tradeWidgets.amountText:setText(tostring(value))
end

local function selectTrade(entry)
	selectedTrade = entry
	tradeWidgets.selectedItem:setItem(entry and entry.ptr or nil)
	tradeWidgets.buyButton:setText(tradeType == 2 and 'Sell' or 'Buy')
	applyAmountLimits(entry)
	refreshAmount()
end

local function refreshTradeList()
	local filter = tradeWidgets.searchFilter:getText():lower()

	tradeWidgets.tradeList:destroyChildren()
	selectedTrade = nil

	if tradeRadio then
		tradeRadio:destroy()
	end

	tradeRadio = UIRadioGroup.create()

	local first

	for _, entry in ipairs(tradeList()) do
		if filter == '' or entry.name:lower():find(filter, 1, true) then
			local row = g_ui.createWidget('TradeListRow', tradeWidgets.tradeList)

			local text, tooltip = tradeRowText(entry)

			row:getChildById('item'):setItem(entry.ptr)
			row:getChildById('label'):setText(text)

			-- nome/preco cortados com reticencias na linha; o inteiro fica no hover
			if tooltip then
				row:setTooltip(tooltip)
			end

			-- cinza quando nao da' para negociar (a cor do TradeListLabel deles);
			-- a cor normal fica guardada para o refresh de goods restaurar
			local label = row:getChildById('label')

			row.labelDefaultColor = label:getColor()

			if not canTrade(entry) then
				label:setColor('#757575')
			end

			row.tradeEntry = entry
			tradeRadio:addWidget(row)

			first = first or row
		end
	end

	tradeRadio.onSelectionChange = function(_, selected)
		selectTrade(selected and selected.tradeEntry or nil)
	end

	if first then
		tradeRadio:selectWidget(first)
	else
		selectTrade(nil)
	end
end

local function setTradeType(newType)
	tradeType = newType
	-- `setOn` e' o que deixa o botao com cara de pressionado ($on no estilo Button);
	-- desabilitar, como eu tinha feito, so' deixava a aba apagada
	tradeWidgets.buyTab:setOn(newType == 1)
	tradeWidgets.sellTab:setOn(newType == 2)
	tradeWidgets.quickSellButton:setEnabled(newType == 2)
	refreshTradeList()
end

local function doTrade()
	if not selectedTrade or not g_game.isOnline() then
		return
	end

	local T = npctrade()
	local max = maxTradeAmount(selectedTrade)

	if max < 1 then
		return
	end

	-- clampa de novo aqui: o servidor nao vende o que nao existe e a recusa
	-- ("You do not have this object") parecia botao quebrado
	local amount = math.min(math.max(1, tonumber(tradeWidgets.amountText:getText()) or 1), max)

	if tradeType == 2 then
		g_game.sellItem(selectedTrade.ptr, amount, T and T.isIgnoreEquipped() == true)
	else
		g_game.buyItem(selectedTrade.ptr, amount, T and T.isIgnoreCapacity() == true, T and T.isBuyWithBackpack() == true)
	end
end

-- O pacote de goods chega a cada venda/compra: recolore as linhas e re-clampa
-- o Amount da selecao sem resetar a lista (o refreshTradeList devolveria a
-- selecao para a primeira linha no meio do uso)
local function onPlayerGoodsChange()
	if not tradeHost or not tradeHost:isVisible() then
		return
	end

	-- o npctrade processa o mesmo sinal e atualiza playerItems; rodar depois
	addEvent(function()
		if not tradeHost:isVisible() then
			return
		end

		for _, row in ipairs(tradeWidgets.tradeList:getChildren()) do
			if row.tradeEntry then
				local ok = canTrade(row.tradeEntry)

				row:getChildById('label'):setColor(ok and row.labelDefaultColor or '#757575')
			end
		end

		if selectedTrade then
			applyAmountLimits(selectedTrade, true)
		end

		refreshAmount()
	end)
end

-- A loja e' SEMPRE desta janela enquanto o modulo existir. O painel lateral do
-- game_npctrade pergunta por aqui antes de se mostrar.
function ownsTrade()
	return npcDialogWindow ~= nil
end

function onOpenNpcTrade()
	-- No clique direito o servidor manda "hi" E "trade" de uma vez, e o pacote da
	-- loja chega ANTES da fala do NPC: guardar `if not isVisible() then return end`
	-- matava a expansao e ainda fazia o painel lateral abrir. A janela e' aberta aqui
	-- mesmo; o nome chega junto com a fala, logo em seguida.
	if not npcDialogWindow:isVisible() then
		npcConsole:destroyChildren()
		applyButtons()
		npcDialogWindow:show()
		npcDialogWindow:raise()
	end

	-- Benjamin abriu a loja dizendo so' "just browse through my wares": nao ha'
	-- palavra-chave no texto, entao o `revealButtons` nao acenderia o icone da bolsa.
	-- Quem abriu a loja E' um NPC de troca -- acender pelo evento, nao pelo texto.
	-- (com o 0x1C isso nao e' preciso: o `npc:isMerchant()` do servidor ja' mandou o
	-- botao. Fica para o fallback.)
	if not serverButtons and not buttons.tradeButton:isVisible() then
		buttons.tradeButton:setVisible(true)
		buttonsPanel:updateLayout()
	end

	-- o icone das espadas cruzadas (Sell All) acende sempre que ha' loja aberta,
	-- como no client deles -- independe do 0x1C, e' evento local de trade
	if not buttons.sellallButton:isVisible() then
		buttons.sellallButton:setVisible(true)
		buttonsPanel:updateLayout()
	end

	npcDialogWindow:setWidth(COLLAPSED_WIDTH + TRADE_WIDTH)
	npcDialogWindow:recursiveGetChildById('verticalSeparator'):setVisible(true)
	tradeHost:setVisible(true)

	-- o quadro do console tem margem direita 12 e ficaria esticado por baixo da
	-- coluna nova: com a loja aberta ele para no separador
	npcDialogWindow:recursiveGetChildById('consolePanel'):setMarginRight(TRADE_WIDTH + 12)
	npcDialogWindow:recursiveGetChildById('buttonsPanel'):setMarginRight(TRADE_WIDTH + 12)
	npcDialogWindow:recursiveGetChildById('consoleTextEdit'):setMarginRight(TRADE_WIDTH + 78)
	npcDialogWindow:recursiveGetChildById('toggleChat'):setMarginRight(TRADE_WIDTH + 12)

	-- o npctrade guarda a moeda e as listas no `onOpenNpcTrade` dele; deixar rodar
	-- primeiro (ele usa addEvent) e so' entao ler
	addEvent(function()
		local T = npctrade()

		if T then
			local currencyId = T.CURRENCYID or 3031
			local currencyName = getItemServerName(currencyId)

			tradeWidgets.currencyItem:setItemId(currencyId)
			-- o nome sai do appearances (market data): loja de token mostra
			-- "Silver Token" no lugar do generico "Currency"
			tradeWidgets.currencyLabel:setText(currencyName ~= '' and currencyName or 'Currency')
		end

		setTradeType(1)
	end)
end

function onCloseNpcTrade()
	-- sem loja nao ha' o que vender: o icone do Sell All apaga junto
	buttons.sellallButton:setVisible(false)
	buttonsPanel:updateLayout()

	tradeHost:setVisible(false)
	npcDialogWindow:recursiveGetChildById('consolePanel'):setMarginRight(12)
	npcDialogWindow:recursiveGetChildById('buttonsPanel'):setMarginRight(12)
	npcDialogWindow:recursiveGetChildById('consoleTextEdit'):setMarginRight(78)
	npcDialogWindow:recursiveGetChildById('toggleChat'):setMarginRight(12)
	npcDialogWindow:setWidth(COLLAPSED_WIDTH)
	npcDialogWindow:recursiveGetChildById('verticalSeparator'):setVisible(false)
end

function onGameEnd()
	currentNpcName = nil
	serverButtons = nil
	serverDriven = false
	closedAt = 0
	npcDialogWindow:hide()
end

function init()
	npcDialogWindow = g_ui.displayUI('npcdialog')
	npcDialogWindow:hide()

	npcConsole = npcDialogWindow:recursiveGetChildById('npcConsole')
	consoleTextEdit = npcDialogWindow:recursiveGetChildById('consoleTextEdit')
	buttonsPanel = npcDialogWindow:recursiveGetChildById('buttonsPanel')
	npcNameLabel = npcDialogWindow:recursiveGetChildById('npcNameLabel')
	npcOutfit = npcDialogWindow:recursiveGetChildById('npcOutfit')
	tradeHost = npcDialogWindow:recursiveGetChildById('tradeHost')

	for _, id in ipairs({ 'tradeList', 'searchFilter', 'eraseButton', 'quantityScroll',
			'amountText', 'priceLabel', 'goldLabel', 'buyButton', 'buyTab', 'sellTab',
			'quickSellButton', 'currencyItem', 'currencyLabel', 'selectedItem' }) do
		tradeWidgets[id] = npcDialogWindow:recursiveGetChildById(id)
	end

	tradeWidgets.buyTab.onClick = function() setTradeType(1) end
	tradeWidgets.sellTab.onClick = function() setTradeType(2) end
	tradeWidgets.buyButton.onClick = doTrade
	tradeWidgets.searchFilter.onTextChange = refreshTradeList
	tradeWidgets.eraseButton.onClick = function()
		tradeWidgets.searchFilter:clearText()
	end
	tradeWidgets.amountText:setText('1')
	tradeWidgets.amountText.onTextChange = function()
		local amount = tonumber(tradeWidgets.amountText:getText())

		if amount then
			tradeWidgets.quantityScroll:setValue(amount)
		end

		refreshAmount()
	end
	tradeWidgets.quantityScroll.onValueChange = function(_, value)
		if tostring(value) ~= tradeWidgets.amountText:getText() then
			tradeWidgets.amountText:setText(value)
		end
	end
	tradeWidgets.quickSellButton.onClick = function()
		local T = npctrade()

		if T and T.quickSell then
			T.quickSell()
		end
	end

	for _, entry in ipairs(QUICK_BUTTONS) do
		local button = g_ui.createWidget('NpcDialogQuickButton', buttonsPanel)

		button:setId(entry.id)
		button:setTooltip(entry.tooltip)
		button:setImageClip({ x = entry.clip, y = 0, width = ICON, height = ICON })
		button:setVisible(entry.always == true)
		button.sayText = entry.say
		button.onClick = function()
			-- as espadas cruzadas abrem a janela de Sell All do npctrade, nao
			-- falam com o NPC (no client deles tambem e' acao local)
			if entry.id == 'sellallButton' then
				local T = npctrade()

				if T and T.quickSell then
					T.quickSell()
				end

				return
			end

			sayToNpc(button.sayText or entry.say)

			-- pelo icone, nao pelo texto: o servidor pode chamar a despedida de outra
			-- coisa que nao "bye" e a janela tem de fechar do mesmo jeito
			if entry.id == 'byeButton' then
				hide()
			end
		end

		buttons[entry.id] = button
	end

	-- `UITextEdit` NAO tem sinal `onEnter` (so' o UIWindow tem, no onKeyDown dele) --
	-- por isso digitar e apertar Enter nao fazia nada: a tecla ia parar no keybind
	-- global "Set To Chat On*" (corelib/keybinds.lua), que despeja no console. Amarrar
	-- na caixa faz o widget com foco atender primeiro.
	g_keyboard.bindKeyDown('Enter', onSendText, consoleTextEdit)
	g_keyboard.bindKeyDown('Num+Enter', onSendText, consoleTextEdit)
	npcDialogWindow:recursiveGetChildById('toggleChat').onClick = toggleChat
	npcDialogWindow:recursiveGetChildById('closeButton').onClick = hide

	connect(g_game, {
		onTalk = onTalk,
		onGameEnd = onGameEnd,
		onOpenNpcTrade = onOpenNpcTrade,
		onCloseNpcTrade = onCloseNpcTrade,
		onPlayerGoods = onPlayerGoodsChange,
		onNpcChatWindow = onNpcChatWindow,
		onNpcChatWindowClose = onNpcChatWindowClose
	})
end

function terminate()
	disconnect(g_game, {
		onTalk = onTalk,
		onGameEnd = onGameEnd,
		onOpenNpcTrade = onOpenNpcTrade,
		onCloseNpcTrade = onCloseNpcTrade,
		onPlayerGoods = onPlayerGoodsChange,
		onNpcChatWindow = onNpcChatWindow,
		onNpcChatWindowClose = onNpcChatWindowClose
	})

	g_keyboard.unbindKeyDown('Enter', consoleTextEdit)
	g_keyboard.unbindKeyDown('Num+Enter', consoleTextEdit)

	npcDialogWindow:destroy()
	npcDialogWindow = nil
	buttons = {}
end
