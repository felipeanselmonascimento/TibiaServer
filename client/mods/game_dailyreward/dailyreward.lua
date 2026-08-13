-- Reward Wall — a UI (.otui + arte) e' a do RubinOT; a camada de rede e' a DESTE
-- cliente. O modulo original deles assumia o protocolo/API deles em tudo:
--
--   * g_game.openDailyReward / dailyRewardHistory / dailyRewardConfirm nao existem
--     aqui (chamam-se sendOpenRewardWall / requestOpenRewardHistory /
--     requestGetRewardDaily). O rubinot_compat responde por qualquer g_game.* que
--     nao exista com um no-op SILENCIOSO -- era por isso que o botao do painel
--     lateral nao fazia nada.
--   * onDailyReward aqui entrega UM objeto (DailyRewardData: days, freeRewards,
--     premiumRewards, bonuses) e nao tres tabelas soltas. A classe deles indexava
--     `DailyReward.premiumRewards[i]` com premiumRewards == nil, e o erro de Lua
--     estourava DENTRO do parse do pacote -- o unwind derrubava o client inteiro
--     (crash na estatua: Access violation em lua_newuserdata, ver crashreport.log).
--   * em onOpenRewardWall o 5o argumento aqui e' errorMessage (std::string), nao um
--     codigo de estado numerico. Quem diz se o dia ja' foi coletado e'
--     wasDailyRewardTaken (4o). Ver ProtocolGame::parseOpenRewardWall.
--
-- Este arquivo e' o port de volta do modules/game_rewardwall que funcionava antes
-- da troca em massa de modulos, agora rodando sobre a arvore do RubinOT.

-- 1 = veio de uma reward shrine (coleta gratis), 0 = veio do botao do painel
local OPEN_FROM = { PANEL = 0, SHRINE = 1 }

local BUNDLE = { ITEMS = 1, PREY = 2, XPBOOST = 3 }

local DAYS = 7
local BONUSES = 6 -- escudos de bonus da area de descanso (bonusStreak_0..5)

local COLORS = { ROW_ODD = "#414141", ROW_EVEN = "#484848", TEXT = "#c0c0c0", ALERT = "#d33c3c" }

-- Miolo do botao de cada dia: diz que TIPO de recompensa aquele dia da'.
local DAY_ICON = {
	PICK = "/images/dailyreward/icon-reward-pickitems",
	FIXED = "/images/dailyreward/icon-reward-fixeditems",
	XPBOOST = "/images/dailyreward/icon-reward-xpboost"
}

-- Medalha da streak: troca de metal conforme os dias consecutivos.
local STREAK_ICON = {
	{ 100, "icon-rewardstreak-gold" },
	{ 50, "icon-rewardstreak-silver" },
	{ 25, "icon-rewardstreak-bronze" },
	{ 0, "icon-rewardstreak-default" }
}

-- globais que os .otui referenciam nos @onClick
dailyRewardWindow = nil
dailyRewardHistory = nil
selectRewardWindow = nil
confirmRewardWindow = nil

local CONFIRM_TEXT = "Are you sure you want to claim this reward?"

local dailyData = nil -- ultimo onDailyReward
local wall = {} -- ultimo onOpenRewardWall
local bonusShrine = OPEN_FROM.PANEL
local pickedItems = {} -- itemId -> quantidade
local pickLimit = 0
local pickRows = {}

local function player()
	return g_game.getLocalPlayer()
end

local function jokerCount()
	local p = player()

	return p and p:getResourceBalance(ResourceJokerReward) or 0
end

local function isPremium()
	local p = player()

	return p and p:isPremium() or false
end

local function clockText(seconds)
	if seconds < 0 then
		seconds = 0
	end

	return string.format("%02d:%02d", math.floor(seconds / 3600), math.floor(seconds % 3600 / 60))
end

-- Texto com trecho colorido. O markup [color=x] do RubinOT nao existe neste
-- cliente; o nosso e' o `{trecho, cor}` do UIWidget::setColoredText.
local function setColored(widget, text)
	widget:setColoredText(text)
end

-- /*=============================================
-- =            Descricao das recompensas        =
-- =============================================*/

-- Textos exatamente como os do RubinOT (classes/DailyReward.lua deles). As tags
-- <li> viram "* item" numa linha propria no setFormatedText do UILabel -- que a
-- corelib deles TEM (o port antigo, na corelib do mehah, nao tinha e usava texto
-- cru). As quebras sao manuais: a coluna tem 215 px e o texto sem elas era cortado.
local TEXT_FREE = "Rewards for Free Account: %s"
local TEXT_PREMIUM = "Rewards for Premium Account: %s"
local TEXT_PICK = "\nPick %d item from the list. Among \nother items it contains: %s"
local TEXT_PREY = "<li>%dx Prey Wildcard</li>"
local TEXT_XPBOOST = "<li>%d minutes 50%% XP Boost</li>"

-- Constroi o texto de um dia a partir do formato de dados DESTE cliente.
local function describeReward(reward)
	if not reward then
		return ""
	end

	if reward.selectableItems and next(reward.selectableItems) ~= nil then
		-- so' os dois primeiros nomes, com quebra antes do segundo, e "..." no
		-- terceiro -- a mesma conta que a parede deles faz
		local names = ""

		for i, item in ipairs(reward.selectableItems) do
			if names == "" then
				names = "\n" .. item.name
			elseif i < 3 then
				names = names .. ", " .. (i % 2 == 0 and "\n" or "") .. item.name
			else
				names = names .. "..."

				break
			end
		end

		return string.format(TEXT_PICK, reward.itemsToSelect or 1, names)
	end

	local bundle = reward.bundleItems and reward.bundleItems[1]

	if not bundle then
		return ""
	end

	if bundle.bundleType == BUNDLE.XPBOOST then
		-- os minutos vem no itemId; o count do XP boost e' sempre 0 no parse
		-- (`bundle.count or bundle.itemId` daria 0, que em Lua e' verdadeiro)
		return string.format(TEXT_XPBOOST, bundle.itemId or 0)
	end

	return string.format(TEXT_PREY, bundle.count or 0)
end

-- Qual dos tres icones o dia mostra (mesma regra da parede oficial:
-- escolha de itens > xp boost > pacote fixo).
local function rewardIcon(reward)
	if not reward then
		return ""
	end

	if reward.selectableItems and next(reward.selectableItems) ~= nil then
		return DAY_ICON.PICK
	end

	local bundle = reward.bundleItems and reward.bundleItems[1]

	if bundle and bundle.bundleType == BUNDLE.XPBOOST then
		return DAY_ICON.XPBOOST
	end

	return DAY_ICON.FIXED
end

-- O quadro de baixo tem DOIS conteudos sobrepostos na mesma area: as duas colunas
-- (free/premium) e o tooltipTodo, que ocupa o painel inteiro. So um pode estar
-- escrito por vez, senao o texto de um sai por cima do outro.
local function clearDescription()
	if not dailyRewardWindow then
		return
	end

	local desc = dailyRewardWindow.Description

	if not desc then
		return
	end

	desc.tooltipTodo:setText("")
	-- o setFormatedText desenha em labels FILHAS; so' o setText nao limpa nada
	desc.freeDesc.freeDescLabel:setText("")
	desc.freeDesc.freeDescLabel:setFormatedText("")
	desc.premDesc.premiumDescLabel:setText("")
	desc.premDesc.premiumDescLabel:setFormatedText("")
end

local function setDayDescriptions(dayIndex)
	if not dailyRewardWindow or not dailyData then
		return
	end

	local desc = dailyRewardWindow.Description

	if not desc then
		return
	end

	clearDescription()

	local free = dailyData.freeRewards and dailyData.freeRewards[dayIndex]
	local premium = dailyData.premiumRewards and dailyData.premiumRewards[dayIndex]

	desc.freeDesc.freeDescLabel:setFormatedText(string.format(TEXT_FREE, describeReward(free)))
	desc.premDesc.premiumDescLabel:setFormatedText(string.format(TEXT_PREMIUM, describeReward(premium)))
end

-- volta o quadro pro estado padrao (descricao do dia corrente)
local function restoreDescription()
	setDayDescriptions((wall.dayStreakDay or 0) + 1)
end

-- unico indicador confiavel de "ja coletei hoje" (ver o bloco no topo)
local function isClaimed()
	return (wall.wasDailyRewardTaken or 0) ~= 0
end

-- texto do quadro de baixo, igual ao setupBonusLabelDesc deles
local function setStreakTooltip(hovered)
	if not dailyRewardWindow then
		return
	end

	local label = dailyRewardWindow.Description.tooltipTodo

	if not hovered then
		restoreDescription()

		return
	end

	clearDescription()

	local text

	if isClaimed() then
		-- quando ja' coletou, o proprio servidor manda a explicacao em
		-- errorMessage; so' cai no texto local se vier vazio
		text = wall.errorMessage

		if not text or text == "" then
			text = "Congratulations! You claimed your daily reward in time. Come back after\n" ..
				"the next regular server save for more rewards.\n" ..
				"Raise your reward streak to benefit from bonuses in resting areas."
		end
	elseif (wall.tokens or 0) > 0 then
		text = string.format("Hurry! Claim your daily reward before the next regular server save to raise\n" ..
			"your reward streak by one.\n" ..
			"To prevent a reset of your reward streak, %d Daily Reward Jokers will be used.\n" ..
			"Raise your reward streak to benefit from bonuses in resting areas.", wall.tokens)
	else
		text = "Hurry! Claim your daily reward before the next regular server save to raise\n" ..
			"your reward streak by one.\n" ..
			"To prevent a reset of your reward streak.\n" ..
			"Raise your reward streak to benefit from bonuses in resting areas."
	end

	label:setText(text)
end

-- /*=============================================
-- =            Janela de escolha de itens       =
-- =============================================*/

function closeSelectReward()
	if selectRewardWindow then
		selectRewardWindow:destroy()

		selectRewardWindow = nil
	end

	pickedItems = {}
	pickRows = {}

	if dailyRewardWindow then
		dailyRewardWindow:show()
		dailyRewardWindow:raise()
		dailyRewardWindow:focus()
	end
end

local function pickedTotal()
	local total = 0

	for _, count in pairs(pickedItems) do
		total = total + count
	end

	return total
end

-- Troca a arte da seta entre a versao normal e a "-disabled". Nao usa
-- setEnabled: o $disabled do Button ainda aplica opacidade por cima, e a arte
-- ja' e' a apagada. Clicar numa seta apagada nao faz nada porque o changeAmount
-- limita o valor de qualquer jeito.
local function setArrow(button, icon, enabled)
	button:setIcon("/images/dailyreward/" .. icon .. (enabled and "" or "-disabled"))
end

local function refreshPickWindow()
	if not selectRewardWindow then
		return
	end

	local total = pickedTotal()
	local complete = total >= pickLimit

	setColored(selectRewardWindow.selectLabel, string.format("You have selected {%d, %s} of %d reward items.", total, complete and "#0B8A0A" or "#F75F5F", pickLimit))

	local weight = 0

	for _, row in ipairs(pickRows) do
		local count = pickedItems[row.itemId] or 0

		row.countEdit:setText(tostring(count))
		row.oz:setText(string.format("%.2f oz", count * (row.unitWeight or 0)))

		weight = weight + count * (row.unitWeight or 0)

		-- as setas da direita SOMAM: travam quando o total bate o limite (vale
		-- pra todas as linhas). as da esquerda SUBTRAEM: travam so' na linha
		-- que esta' em zero.
		setArrow(row.rightSkip, "icon-arrowright", not complete)
		setArrow(row.rightSkipPlus, "icon-arrowskipright", not complete)
		setArrow(row.leftSkip, "icon-arrow", count > 0)
		setArrow(row.leftSkipPlus, "icon-arrowskip", count > 0)
	end

	if selectRewardWindow.totalWeightLabel then
		selectRewardWindow.totalWeightLabel:setText(string.format("Total Weight: %.2f oz", weight))
	end

	selectRewardWindow.ok:setEnabled(total > 0)
end

local function changeAmount(row, delta)
	local current = pickedItems[row.itemId] or 0
	local room = pickLimit - pickedTotal() + current
	local value = math.max(0, math.min(room, current + delta))

	pickedItems[row.itemId] = value > 0 and value or nil

	refreshPickWindow()
end

-- /*=============================================
-- =            Confirmacao (Yes / No)           =
-- =============================================*/

-- Nada e' enviado sem passar por aqui: e' a caixa que o RubinOT poe entre o
-- clique e a coleta, com atalho Y/N. Vale para os dois caminhos -- o dia de
-- pacote fixo (prey/xp), que vem direto do botao, e o Ok da janela de escolha.
local function sendClaim()
	local items = pickedItems

	if selectRewardWindow then
		selectRewardWindow:destroy()

		selectRewardWindow = nil
	end

	pickedItems = {}
	pickRows = {}

	g_game.requestGetRewardDaily(bonusShrine == OPEN_FROM.SHRINE and 0 or 1, items)
	-- a parede aberta ainda mostra o estado de ANTES da coleta; pede o novo
	g_game.sendOpenRewardWall()
end

function askConfirm()
	if confirmRewardWindow then
		return
	end

	if selectRewardWindow then
		selectRewardWindow:hide()
	end

	if dailyRewardWindow then
		dailyRewardWindow:hide()
	end

	local function closeConfirm()
		if confirmRewardWindow then
			confirmRewardWindow:destroy()

			confirmRewardWindow = nil
		end
	end

	local function yes()
		closeConfirm()
		sendClaim()
	end

	local function no()
		closeConfirm()

		if selectRewardWindow then
			selectRewardWindow:show()
			selectRewardWindow:raise()
			selectRewardWindow:focus()
		elseif dailyRewardWindow then
			dailyRewardWindow:show()
			dailyRewardWindow:raise()
			dailyRewardWindow:focus()
		end
	end

	confirmRewardWindow = displayGeneralBox(tr("Warning"), tr(CONFIRM_TEXT), {
		{
			text = tr("Yes"),
			callback = yes
		},
		{
			text = tr("No"),
			callback = no
		}
	}, yes, no)

	g_keyboard.bindKeyPress("Y", yes, confirmRewardWindow)
	g_keyboard.bindKeyPress("N", no, confirmRewardWindow)
end

local function openPickWindow(reward)
	pickedItems = {}
	pickRows = {}
	pickLimit = reward.itemsToSelect or 1

	dailyRewardWindow:hide()

	selectRewardWindow = g_ui.createWidget("MainWindowSelect", modules.game_interface.getRootPanel())

	for i, item in ipairs(reward.selectableItems) do
		local row = g_ui.createWidget("RewardSelectLabel", selectRewardWindow.itemPanel)

		row.item:setItemId(item.itemId)
		row.name:setText(item.name)
		row.oz:setText("0.00 oz")
		row:setBackgroundColor(i % 2 == 0 and COLORS.ROW_EVEN or COLORS.ROW_ODD)

		row.itemId = item.itemId
		row.unitWeight = (item.weight or 0) / 100

		row.leftSkipPlus.onClick = function()
			changeAmount(row, -pickLimit)
		end
		row.leftSkip.onClick = function()
			changeAmount(row, -1)
		end
		row.rightSkip.onClick = function()
			changeAmount(row, 1)
		end
		row.rightSkipPlus.onClick = function()
			changeAmount(row, pickLimit)
		end

		table.insert(pickRows, row)
	end

	local p = player()

	selectRewardWindow.freeCapacityLabel:setText(string.format("Free Capacity: %d oz", p and math.floor(p:getFreeCapacity()) or 0))

	selectRewardWindow.closeButton.onClick = closeSelectReward
	selectRewardWindow.ok.onClick = askConfirm

	refreshPickWindow()
end

-- /*=============================================
-- =            Coleta                           =
-- =============================================*/

local function onClaimReward()
	if not player() then
		return
	end

	local dayIndex = (wall.dayStreakDay or 0) + 1 -- os dados vem 1-based
	local rewards = isPremium() and dailyData and dailyData.premiumRewards or dailyData and dailyData.freeRewards
	local reward = rewards and rewards[dayIndex]

	if reward and reward.selectableItems and next(reward.selectableItems) ~= nil then
		openPickWindow(reward)

		return
	end

	-- pacote fixo: nao tem o que escolher, vai direto para a confirmacao
	pickedItems = {}

	askConfirm()
end

-- /*=============================================
-- =            Montagem da parede               =
-- =============================================*/

-- Preenche o miolo dos 7 botoes. Depende do pacote onDailyReward, que pode
-- chegar antes ou depois do onOpenRewardWall — por isso roda a partir dos dois.
local function applyDayIcons()
	if not dailyRewardWindow or not dailyData then
		return
	end

	local grid = dailyRewardWindow.miniWindowDailyReward.dailyReward
	local rewards = isPremium() and dailyData.premiumRewards or dailyData.freeRewards

	for i = 0, DAYS - 1 do
		local button = grid:recursiveGetChildById("dailyButton_" .. i)

		if button then
			button:setIcon(rewardIcon(rewards and rewards[i + 1]))
		end
	end
end

-- Escudos de bonus da area de descanso. O texto de cada um vem no proprio
-- pacote onDailyReward (data.bonuses, {name, id}).
local function applyBonusTooltips()
	if not dailyRewardWindow or not dailyData then
		return
	end

	local panel = dailyRewardWindow.miniWindowBonuses.preyBonus
	local bonuses = dailyData.bonuses or {}

	for i = 0, BONUSES - 1 do
		local shield = panel:recursiveGetChildById("bonusStreak_" .. i)

		if shield then
			local bonus = bonuses[i + 1]

			shield.bonusText = bonus and bonus.name or ""

			shield.onHoverChange = function(widget, hovered)
				if hovered and widget.bonusText ~= "" then
					clearDescription()
					dailyRewardWindow.Description.tooltipTodo:setText(widget.bonusText)
				else
					restoreDescription()
				end
			end
		end
	end
end

local function buildWall()
	if not dailyRewardWindow then
		return
	end

	local grid = dailyRewardWindow.miniWindowDailyReward.dailyReward
	local streak = wall.dayStreakDay or 0
	local claimed = isClaimed()
	local cost = wall.tokens or 0
	local jokers = jokerCount()

	for i = 0, DAYS - 1 do
		local button = grid:recursiveGetChildById("dailyButton_" .. i)
		local panel = grid:recursiveGetChildById("dailyPanel_" .. i)
		local arrow = grid:recursiveGetChildById("processArrow_" .. i)

		-- botao: so o dia corrente fica clicavel, e so se der pra coletar
		if button then
			if i ~= streak then
				button:setImageSource("/images/dailyreward/nextbg")
				button.blocked:setImageSource("/images/ui/ditherpattern64")
				button.blocked:setMargin(1)
				button:mergeStyle({
					["$pressed"] = {
						["image-clip"] = "0 0 66 66"
					}
				})

				button.onClick = nil
			elseif not claimed then
				button:setImageSource("/images/dailyreward/buttonbg")
				button:mergeStyle({
					["$pressed"] = {
						["icon-offset"] = "1 1",
						["image-clip"] = "0 66 66 66"
					}
				})
				button.blocked:setImageSource("")

				button.onClick = onClaimReward
			else
				button:setImageSource("/images/dailyreward/nextbg")
				button.blocked:setImageSource("")
				button:mergeStyle({
					["$pressed"] = {
						["image-clip"] = "0 0 66 66"
					}
				})

				button.onClick = nil
			end

			button.onHoverChange = function(_, hovered)
				if hovered then
					setDayDescriptions(i + 1)
				else
					restoreDescription()
				end
			end
		end

		-- painel de baixo: check / cadeado / relogio
		if panel then
			panel.dailyPanelProgress:setVisible(false)
			panel.dailyIconLabel:setVisible(false)
			panel.dailyBlocked:setVisible(false)
			panel.dailyPanelLabel:setVisible(true)
			panel.dailyPanelLabel:setIcon("")
			panel.dailyPanelLabel:setText("")

			if i < streak then
				panel.dailyPanelLabel:setText(" ")
				panel.dailyPanelLabel:setIcon("/images/dailyreward/icon-checkmark")
			elseif i > streak then
				panel.dailyPanelLabel:setVisible(false)
				panel.dailyBlocked:setVisible(true)
			elseif claimed then
				-- ja' coletou: no lugar do custo entra a contagem ate' o proximo
				local left = (wall.nextRewardTime or os.time()) - os.time()

				panel.dailyPanelProgress:setVisible(true)
				panel.dailyPanelProgress:setText(clockText(left))
				-- ordem importa: o setValue(v, min, max) reescreve o minimo, entao
				-- o setMinimum da janela de 24 h tem que vir DEPOIS dele
				panel.dailyPanelProgress:setValue(os.time(), 0, wall.nextRewardTime or 0)
				panel.dailyPanelProgress:setMinimum((wall.nextRewardTime or 0) - 86400)
				panel.dailyPanelProgress:updateBackground()
			else
				panel.dailyPanelLabel:setText(cost > 0 and tostring(cost) or "1")
				panel.dailyPanelLabel:setColor(cost > jokers and COLORS.ALERT or "#ffffff")
				panel.dailyIconLabel:setVisible(true)
			end
		end

		if arrow and i < streak then
			arrow:setImageSource("/images/dailyreward/icon-rewardarrow-active")
		elseif arrow then
			arrow:setImageSource("/images/dailyreward/icon-rewardarrow-inactive")
		end
	end
end

local function updateStreakPanel()
	local bonuses = dailyRewardWindow.miniWindowBonuses
	local info = bonuses.jokerInfo
	local claimed = isClaimed()
	local cost = wall.tokens or 0
	local jokers = jokerCount()
	local level = wall.dayStreakLevel or 0

	info.streakWidget:setText(tostring(level))

	for _, tier in ipairs(STREAK_ICON) do
		if level >= tier[1] then
			info.streakWidget:setImageSource("/images/dailyreward/" .. tier[2])

			break
		end
	end

	info.jokers.jokerInfoLabel:setText(cost > 3 and ">3" or tostring(cost))
	info.jokers.jokerInfoLabel:setColor(jokers < cost and COLORS.ALERT or COLORS.TEXT)
	dailyRewardWindow.jokers.jokersLabel:setText(tostring(math.min(3, jokers)))

	local timer = info.timerStreakPanel

	timer.timerStreakProgress:setVisible(false)
	timer.timerStreakLabel:setVisible(true)
	timer.timerStreakLabel:setText("")
	timer.timerStreakCheck:setVisible(claimed)

	if claimed then
		timer.timerStreakLabel:setVisible(false)
		bonuses.bonusLabel:setText("You already claimed your daily reward.")
	else
		setColored(bonuses.bonusLabel, "Claim your daily reward before server save.\n If you don't claim your reward now, your {streak will be reset, " .. COLORS.ALERT .. "}.")

		local deadline = wall.timeLeft or 0

		if deadline > 0 then
			local text = clockText(deadline - os.time())

			timer.timerStreakProgress:setVisible(true)
			timer.timerStreakProgress:setText(text)
			timer.timerStreakProgress:setValue(os.time(), 0, deadline)
			timer.timerStreakProgress:setMinimum(deadline - 86400)
			timer.timerStreakProgress:updateBackground()
			timer.timerStreakLabel:setVisible(false)
		end
	end

	bonuses.bonusLabel.onHoverChange = function(_, hovered)
		setStreakTooltip(hovered)
	end
end

-- /*=============================================
-- =            Pacotes                          =
-- =============================================*/

function onOpenRewardWall(bonusShrines, nextRewardTime, dayStreakDay, wasDailyRewardTaken, errorMessage, tokens, timeLeft, dayStreakLevel)
	if not player() or not dailyRewardWindow then
		return
	end

	bonusShrine = bonusShrines
	wall = {
		nextRewardTime = nextRewardTime,
		dayStreakDay = dayStreakDay,
		wasDailyRewardTaken = wasDailyRewardTaken,
		errorMessage = errorMessage,
		tokens = tokens,
		timeLeft = timeLeft,
		dayStreakLevel = dayStreakLevel
	}

	updateStreakPanel()
	buildWall()
	applyDayIcons()
	applyBonusTooltips()
	setDayDescriptions(dayStreakDay + 1)

	dailyRewardWindow:show()
	dailyRewardWindow:raise()
	dailyRewardWindow:focus()
end

function onDailyReward(data)
	dailyData = data

	applyDayIcons()
	applyBonusTooltips()

	if dailyRewardWindow and dailyRewardWindow:isVisible() then
		restoreDescription()
	end
end

function onRewardHistory(history)
	if dailyRewardHistory then
		dailyRewardHistory:destroy()

		dailyRewardHistory = nil
	end

	dailyRewardHistory = g_ui.displayUI("history")

	dailyRewardHistory:focus()
	dailyRewardHistory.instantAcess.instantLabel:setText(tostring(player() and player():getResourceBalance(ResourceReward) or 0))
	dailyRewardHistory.jokers.jokersLabel:setText(tostring(jokerCount()))

	for i, entry in ipairs(history) do
		local row = g_ui.createWidget("HistoryDescription", dailyRewardHistory.historyPanel.historyListPanel)

		row.date:setText(os.date("%Y.%m.%d, %X", entry[1]))
		row.streak:setText(tostring(entry[4]))
		row.description:setText(entry[3])
		row:setBackgroundColor(i % 2 == 0 and COLORS.ROW_ODD or COLORS.ROW_EVEN)
	end
end

local function onFreeCapacityChange(_, freeCapacity)
	if selectRewardWindow and selectRewardWindow.freeCapacityLabel then
		selectRewardWindow.freeCapacityLabel:setText(string.format("Free Capacity: %d oz", math.floor(freeCapacity)))
	end
end

-- /*=============================================
-- =            Janela                           =
-- =============================================*/

function show()
	if not dailyRewardWindow then
		return
	end

	-- a parede so' fica com conteudo valido depois da resposta do servidor
	g_game.sendOpenRewardWall()
	dailyRewardWindow:show()
	dailyRewardWindow:raise()
	dailyRewardWindow:focus()
end

function hide()
	if not dailyRewardWindow then
		return
	end

	dailyRewardWindow:hide()
	modules.game_sidebuttons.setButtonVisible("rewardWallDialog", false)
end

function toggle()
	if not dailyRewardWindow then
		return
	end

	if dailyRewardWindow:isVisible() then
		hide()
	else
		show()
	end
end

function closeDaily()
	hide()

	if confirmRewardWindow then
		confirmRewardWindow:destroy()

		confirmRewardWindow = nil
	end

	if selectRewardWindow then
		selectRewardWindow:destroy()

		selectRewardWindow = nil
	end

	if dailyRewardHistory then
		dailyRewardHistory:destroy()

		dailyRewardHistory = nil
	end
end

function requestHistory()
	hide()
	g_game.requestOpenRewardHistory()
end

function closeHistory()
	closeDaily()
end

function backHistory()
	if dailyRewardHistory then
		dailyRewardHistory:destroy()

		dailyRewardHistory = nil
	end

	if dailyRewardWindow then
		dailyRewardWindow:show()
		dailyRewardWindow:raise()
		dailyRewardWindow:focus()
	end
end

local function offline()
	closeDaily()

	dailyData = nil
	wall = {}
end

-- /*=============================================
-- =            Modulo                           =
-- =============================================*/

function init()
	g_ui.importStyle("selectreward")

	dailyRewardWindow = g_ui.displayUI("dailyreward")

	dailyRewardWindow:hide()

	connect(g_game, {
		onGameEnd = offline,
		onDailyReward = onDailyReward,
		onOpenRewardWall = onOpenRewardWall,
		onRewardHistory = onRewardHistory
	})
	connect(LocalPlayer, {
		onFreeCapacityChange = onFreeCapacityChange
	})
end

function terminate()
	disconnect(g_game, {
		onGameEnd = offline,
		onDailyReward = onDailyReward,
		onOpenRewardWall = onOpenRewardWall,
		onRewardHistory = onRewardHistory
	})
	disconnect(LocalPlayer, {
		onFreeCapacityChange = onFreeCapacityChange
	})

	if confirmRewardWindow then
		confirmRewardWindow:destroy()

		confirmRewardWindow = nil
	end

	if selectRewardWindow then
		selectRewardWindow:destroy()

		selectRewardWindow = nil
	end

	if dailyRewardHistory then
		dailyRewardHistory:destroy()

		dailyRewardHistory = nil
	end

	if dailyRewardWindow then
		dailyRewardWindow:destroy()

		dailyRewardWindow = nil
	end
end
