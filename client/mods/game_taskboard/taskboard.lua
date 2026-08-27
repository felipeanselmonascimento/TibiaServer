-- Task Board (port do RubinOT / layout do cliente oficial): Bounty Tasks,
-- Weekly Tasks e Hunting Task Shop.
-- Protocolo: extended opcode 115 em string ("get"/acoes -> "json|<snapshot>",
-- "prog|<bounty>|<kills csv>"). Servidor: server/data/scripts/creaturescripts/
-- custom/taskboard.lua.

TaskBoard = {}

local OPCODE = 115

local window = nil
local data = nil -- ultimo snapshot
local creaturePool = {} -- lista {name, look} da preferred list (mensagem "pool|")
local currentTab = "bounty"
local pendingConfirm = nil
-- no RubinOT quem decide a aba de abertura e' o servidor (onShowTaskBoard
-- "weeklyMenu"): com escolha semanal pendente o board abre direto na aba
-- Weekly. Aqui o pulo e' feito no 1o snapshot apos o show()
local jumpOnOpen = false

local DIFF_ORDER = { "beginner", "adept", "expert", "master" }
local DIFF_LABEL = { beginner = "Beginner", adept = "Adept", expert = "Expert", master = "Master" }
-- choices-button.png: 4 botoes x 3 estados (up/pressed/disabled) de 108x20
local CHOICE_CLIP_Y = { beginner = 0, adept = 60, expert = 120, master = 180 }
-- tooltips dos botoes de dificuldade, texto exato do rubinot_dx.exe;
-- o "(Requires level N)" e' anexado com o level vindo do servidor
local CHOICE_TOOLTIP = {
	beginner = "Beginner tasks include easy creatures.",
	adept = "Adept tasks include easy and medium creatures.",
	expert = "Expert tasks include medium and hard creatures.",
	master = "Master tasks include hard and challenging creatures.",
}

local ICON = {
	htp = "/images/game/prey/preyhuntingtask-tokens",
	bp = "/images/game/taskboard/icon-currency-bountypoints",
	ss = "/images/game/taskboard/icon-currency-soulseals",
	rt = "/images/game/taskboard/icon-currency-taskreroll",
}

local BOUNTY_INFO = [[Select one of three Bounty tasks to complete and earn a reward.

Tasks are grouped by difficulty:
- Beginner tasks include easy creatures.
- Adept tasks include easy and medium creatures. (Requires level 30)
- Expert tasks include medium and hard creatures. (Requires level 150)
- Master tasks include hard and challenging creatures. (Requires level 400)

You can change the difficulty at any time, but it only takes effect when selecting your next task.

Use the Preferred List to customise which tasks can appear when you roll.

Tasks can be re-rolled using Reroll Tokens. One token can be claimed for free each day. You can store up to 10 Reroll Tokens at a time.

There is a chance for Silver and Gold tasks to appear, which grant greater rewards.]]

local TALISMAN_INFO = [[Upgrades to your Bounty Talisman are permanent and bound to your character.

The bonuses apply when battling creatures from your active Bounty Task.]]

local TALISMAN_TRACKS = {
	{ key = "damage", label = "Damage Against Creatures", icon = "icon-bountyring-damageagainstmonster" },
	{ key = "leech", label = "Life Leech", icon = "icon-bountyring-lifeleech" },
	{ key = "loot", label = "More Loot", icon = "icon-bountyring-moreloot" },
	{ key = "bestiary", label = "Chance for Double Bestiary Progress", icon = "icon-bountyring-doublebestiarychance" },
}

local SHOP_CAT_BACKDROP = {
	mount = "backdrop_huntingtaskpoint_shop_Mount",
	outfit = "backdrop_huntingtaskpoint_shop_outfit",
	decoration = "backdrop_huntingtaskpoint_shop_decoration",
	boost = "backdrop_huntingtaskpoint_shop_boost",
}

local function comma(n)
	local s = tostring(math.floor(n or 0))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (formatted:gsub("^,", ""))
end

-- cabecalhos de celula no RubinOT vem com cada palavra capitalizada
-- ("Cyclops Toe", nao "cyclops toe")
local function titleCase(s)
	return (tostring(s or ""):gsub("(%a)([%w']*)", function(a, b)
		return a:upper() .. b
	end))
end

-- ============================================================================
-- rede
-- ============================================================================

local function send(cmd)
	local protocol = g_game.getProtocolGame()
	if protocol then
		protocol:sendExtendedOpcode(OPCODE, cmd)
	end
end

function TaskBoard.onOpcode(protocol, opcode, buffer)
	if opcode ~= OPCODE then
		return
	end
	local kind, payload = buffer:match("^(%w+)|(.*)$")
	if kind == "json" then
		local ok, decoded = pcall(json.decode, payload)
		if not ok or type(decoded) ~= "table" then
			g_logger.error("[TaskBoard] snapshot JSON invalido: " .. tostring(decoded))
			return
		end
		data = decoded
		TaskBoard.render()
		if jumpOnOpen then
			jumpOnOpen = false
			if data.weekly and data.weekly.choicePending then
				TaskBoard.showTab("weekly")
			end
		end
	elseif kind == "pool" then
		-- "Nome:look:h.b.l.f,..." (bestiario inteiro; fora do JSON).
		-- As cores sao opcionais (monstro sem template vem com o campo vazio).
		creaturePool = {}
		for name, look, colors in payload:gmatch("([^:,]+):(%d+):([%d%.]*)") do
			creaturePool[#creaturePool + 1] = { name = name, look = tonumber(look), colors = colors ~= "" and colors or nil }
		end
	elseif kind == "prog" then
		TaskBoard.onProgress(payload)
	end
end

function TaskBoard.onProgress(payload)
	if not data then
		return
	end
	local bountyDone, killsCsv = payload:match("^(%d+)|(.*)$")
	if not bountyDone then
		return
	end
	local bounty = data.bounty
	if bounty and bounty.active and bounty.active > 0 and bounty.offers and bounty.offers[bounty.active] then
		bounty.offers[bounty.active].done = tonumber(bountyDone)
	end
	if data.weekly and data.weekly.kills then
		for idx, done in killsCsv:gmatch("(%d+):(%d+)") do
			local task = data.weekly.kills[tonumber(idx)]
			if task then
				task.done = tonumber(done)
			end
		end
	end
	if window and window:isVisible() then
		TaskBoard.renderBounty()
		TaskBoard.renderWeekly()
	end
end

-- ============================================================================
-- ciclo de vida
-- ============================================================================

function TaskBoard.init()
	connect(g_game, {
		onGameEnd = TaskBoard.offline,
	})

	window = g_ui.displayUI("taskboard")

	-- icones das moedas do rodape (BP, HTP, Soulseals — igual as fotos)
	local bar = window.bottomBar
	bar.bpView.icon:setImageSource(ICON.bp)
	bar.htpView.icon:setImageSource(ICON.htp)
	bar.ssView.icon:setImageSource(ICON.ss)

	local bounty = window.contentPanel.bountyPanel
	bounty.setupPanel.headerBar.caption:setText("Set Up & Reroll Tasks")
	bounty.setupPanel.helpIcon:setTooltip(BOUNTY_INFO)
	bounty.setupPanel.rerollCostView.icon:setImageSource(ICON.rt)
	bounty.talismanPanel.headerBar.caption:setText("Bounty Talisman")
	bounty.talismanPanel.talHelpIcon:setTooltip(TALISMAN_INFO)

	local weekly = window.contentPanel.weeklyPanel
	weekly.killPanel.headerBar.caption:setText("Kill Tasks")
	weekly.deliveryPanel.headerBar.caption:setText("Delivery Tasks")
	weekly.progressPanel.headerBar.caption:setText("Weekly Progress")
	weekly.rewardsPanel.headerBar.caption:setText("Weekly Rewards")
	weekly.weeklyOverlay.resultsWindow.headerBar.caption:setText("Weekly Progress")
	weekly.weeklyOverlay.resultsWindow.headerBar.caption:setColor("#909090") -- cor do builder deles (0x140e22030)
	weekly.rewardsPanel.pendingHtpView.icon:setImageSource(ICON.htp)
	weekly.rewardsPanel.pendingSsView.icon:setImageSource(ICON.ss)
	-- texto integral do binario deles (cluster 0x3e34490)
	weekly.rewardsPanel.ssHelp:setTooltip(
		"You receive 1 Soulseal for each completed task. Soulseals can be\nused in the Soulpit. Click the obelisk there, then your character to\nopen a menu where you can select a creature you want to\nchallenge on your own.")

	-- talisman: icones e titulos fixos
	local rows = { bounty.talismanPanel.talDamage, bounty.talismanPanel.talLeech, bounty.talismanPanel.talLoot, bounty.talismanPanel.talBestiary }
	for idx, trackDef in ipairs(TALISMAN_TRACKS) do
		rows[idx].icon:setImageSource("/images/game/taskboard/" .. trackDef.icon)
		rows[idx].title:setText(trackDef.label)
		rows[idx].costView.icon:setImageSource(ICON.bp)
	end

	-- combobox de dificuldade da bounty
	local combo = bounty.setupPanel.difficultyCombo
	for _, d in ipairs(DIFF_ORDER) do
		combo:addOption(DIFF_LABEL[d], d)
	end
	combo.onOptionChange = function(widget, text, dataOpt)
		if not TaskBoard._rendering then
			send("bounty_diff|" .. dataOpt)
		end
	end

	ProtocolGame.registerExtendedOpcode(OPCODE, TaskBoard.onOpcode)
end

function TaskBoard.terminate()
	disconnect(g_game, {
		onGameEnd = TaskBoard.offline,
	})
	ProtocolGame.unregisterExtendedOpcode(OPCODE)
	if pendingConfirm then
		pendingConfirm:destroy()
		pendingConfirm = nil
	end
	if window then
		window:destroy()
		window = nil
	end
	data = nil
	TaskBoard = nil
end

function TaskBoard.offline()
	TaskBoard.hide()
	data = nil
end

function TaskBoard.show()
	if not g_game.isOnline() then
		return
	end
	jumpOnOpen = true
	send("get")
	window:show()
	window:raise()
	window:focus()
	TaskBoard.showTab(currentTab)
end

function TaskBoard.hide()
	if window then
		window:hide()
	end
end

function TaskBoard.toggle()
	if window and window:isVisible() then
		TaskBoard.hide()
	else
		TaskBoard.show()
	end
end

function TaskBoard.showTab(tab)
	currentTab = tab
	local content = window.contentPanel
	content.bountyPanel:setVisible(tab == "bounty")
	content.weeklyPanel:setVisible(tab == "weekly")
	content.shopPanel:setVisible(tab == "shop")
	window.menuBounty:setOn(tab == "bounty")
	window.menuWeekly:setOn(tab == "weekly")
	window.menuShop:setOn(tab == "shop")
end

-- ============================================================================
-- render
-- ============================================================================

function TaskBoard.render()
	if not data or not window then
		return
	end
	TaskBoard._rendering = true
	TaskBoard.renderBalances()
	TaskBoard.renderBounty()
	TaskBoard.renderWeekly()
	TaskBoard.renderShop()
	TaskBoard.renderPreferred()
	TaskBoard._rendering = false
end

function TaskBoard.renderBalances()
	local bal = data.bal or {}
	local bar = window.bottomBar
	bar.bpView.value:setText(comma(bal.bp))
	bar.htpView.value:setText(comma(bal.htp))
	bar.ssView.value:setText(comma(bal.ss))
end

-- colors = "h.b.l.f" do outfit do monstro: sem elas o looktype montado em
-- template (Lizard Magician e cia.) desenha o boneco CINZA, sem tintura.
local function setCreatureLook(widget, look, colors)
	if look and look > 0 then
		local outfit = { type = look }
		if colors then
			local h, b, l, f = colors:match("^(%d+)%.(%d+)%.(%d+)%.(%d+)$")
			if h then
				outfit.head, outfit.body = tonumber(h), tonumber(b)
				outfit.legs, outfit.feet = tonumber(l), tonumber(f)
			end
		end
		widget:setOutfit(outfit)
		local creature = widget:getCreature()
		if creature then
			creature:setStaticWalking(1000)
		end
		return true
	end
	return false
end

function TaskBoard.renderBounty()
	local bounty = data.bounty or {}
	local panel = window.contentPanel.bountyPanel
	local setup = panel.setupPanel

	-- combobox sem re-disparar
	setup.difficultyCombo:setCurrentOptionByData(bounty.difficulty or "beginner", true)

	local tokens = (data.bal and data.bal.rt) or 0
	setup.rerollCostView.value:setText(tostring(tokens))
	setup.claimDailyButton:setEnabled(not data.daily and tokens < 10)
	setup.claimDailyButton:setTooltip(data.daily and "Already claimed today." or "Claim your free daily Reroll Token.")
	setup.rerollButton:setEnabled(tokens > 0)
	setup.rerollButton:setTooltip(tokens > 0 and "Reroll your three Bounty Tasks for 1 Reroll Token (abandons your active task)." or "You do not have any Reroll Tokens.")
	setup.rerollWarnIcon:setVisible(tokens >= 10)
	setup.rerollWarnIcon:setTooltip("You cannot store more than 10 Reroll Tokens.")

	-- ofertas: sem task ativa mostra as 3; com task ativa so ela fica,
	-- centralizada (as outras duas somem, igual RubinOT)
	local function fillOffer(widget, offer, index, isActive)
		widget.banner:setImageSource("/images/game/taskboard/backdrop_tasksystem_" .. (offer.tier == "normal" and "normal_task" or (offer.tier .. "_task")))
		widget.banner.creatureName:setText(offer.name)
		widget.banner:setTooltip(offer.tier ~= "normal" and (offer.tier:gsub("^%l", string.upper) .. " task: greater rewards!") or nil)
		setCreatureLook(widget.creature, offer.look, offer.colors)
		widget.creature:setTooltip(offer.name)
		widget.killsLabel:setText((offer.done or 0) .. " / " .. offer.need .. " kills")
		widget.xpLabel:setText("\149 " .. comma(offer.xp) .. " XP")
		widget.bpLabel:setText("\149 " .. tostring(offer.pts))
		local hasTokens = (offer.tokens or 0) > 0
		widget.tokenLabel:setVisible(hasTokens)
		widget.tokenIcon:setVisible(hasTokens)
		if hasTokens then
			widget.tokenLabel:setText("\149 " .. tostring(offer.tokens))
		end

		local button = widget.actionButton
		button.onClick = nil
		button:setVisible(true)
		if isActive then
			button:setStyle("TaskBoardClaimButton")
			button:setEnabled((offer.done or 0) >= offer.need)
			button:setTooltip((offer.done or 0) >= offer.need and "Claim your reward." or "Finish the task first.")
			button.onClick = function()
				send("bounty_claim")
			end
		else
			button:setStyle("TaskBoardSelectButton")
			button:setEnabled(true)
			button:setTooltip("Start this Bounty Task.")
			button.onClick = function()
				send("bounty_select|" .. index)
			end
		end
	end

	local active = bounty.active or 0
	if active > 0 and bounty.offers and bounty.offers[active] then
		panel.tasksInset.offer1:setVisible(false)
		panel.tasksInset.offer3:setVisible(false)
		panel.tasksInset.offer2:setVisible(true)
		fillOffer(panel.tasksInset.offer2, bounty.offers[active], active, true)
	else
		for i = 1, 3 do
			local widget = panel.tasksInset["offer" .. i]
			local offer = bounty.offers and bounty.offers[i]
			widget:setVisible(offer ~= nil)
			if offer then
				fillOffer(widget, offer, i, false)
			end
		end
	end

	-- talisman
	local tal = data.talisman or {}
	local rows = { panel.talismanPanel.talDamage, panel.talismanPanel.talLeech, panel.talismanPanel.talLoot, panel.talismanPanel.talBestiary }
	for idx, trackDef in ipairs(TALISMAN_TRACKS) do
		local row = rows[idx]
		local info = tal[trackDef.key] or { lvl = 0, pct = 0, nextPct = 0, cost = 0 }
		row.current:setText(string.format("Current: %.2f%%", info.pct or 0))
		local button = row.upgradeButton
		if (info.cost or 0) > 0 then
			button:setText(string.format("Upgrade to %.2f%%", info.nextPct or 0))
			button:setEnabled((data.bal.bp or 0) >= info.cost)
			button:setTooltip(((data.bal.bp or 0) >= info.cost) and string.format("Costs %d Bounty Points.", info.cost) or "Not enough Bounty Points.")
			row.costView:setVisible(true)
			row.costView.value:setText(tostring(info.cost))
			button.onClick = function()
				send("talisman|" .. trackDef.key)
			end
		else
			button:setText("Fully upgraded")
			button:setEnabled(false)
			row.costView:setVisible(false)
			button.onClick = nil
		end
	end
end

-- ============================================================================
-- weekly
-- ============================================================================

local function fillKillCell(cell, task)
	cell.headerBar.caption:setText(task.name == "any" and "Any Creature" or titleCase(task.name))
	cell.anyIcon:setVisible(false)
	cell.creature:setVisible(false)
	if task.name == "any" then
		cell.anyIcon:setVisible(true)
	elseif setCreatureLook(cell.creature, task.look, task.colors) then
		cell.creature:setVisible(true)
		cell.creature:setTooltip(task.name)
	end
	local done = task.done or 0
	local complete = task.claimed or done >= task.need
	cell.doneLabel:setText(tostring(done))
	cell.doneLabel:setColor(complete and "#3cb043" or "#d33c3c")
	cell.needLabel:setText(tostring(task.need))
	cell.doneIcon:setVisible(complete)
	cell:setTooltip(string.format("%s: defeat %d creatures.\nReward: %s XP now, %d Hunting Task Points at the weekly reset.",
		task.name == "any" and "Any Creature" or task.name, task.need, comma(task.xp), task.htp))
end

local function fillDeliveryCell(cell, task, index)
	cell.headerBar.caption:setText(titleCase(task.itemName or "?"))
	cell.item:setItemId(task.item)
	local done = task.done or 0
	local complete = task.claimed or done >= task.need
	cell.doneLabel:setText(tostring(done))
	cell.doneLabel:setColor(complete and "#3cb043" or "#d33c3c")
	cell.needLabel:setText(tostring(task.need))
	cell.doneIcon:setVisible(complete)
	cell.deliverButton:setVisible(not complete)
	cell.deliverButton:setEnabled((task.avail or 0) > 0)
	cell.deliverButton:setTooltip((task.avail or 0) > 0
		and string.format("Deliver the %s you are carrying (%d).", task.itemName, task.avail)
		or string.format("You are not carrying any %s.", task.itemName or "?"))
	cell.deliverButton.onClick = function()
		send("deliver|" .. index)
	end
	cell:setTooltip(string.format("Deliver %d %s.\nReward: %s XP now, %d Hunting Task Points at the weekly reset.",
		task.need, task.itemName or "?", comma(task.xp), task.htp))
end

function TaskBoard.renderWeekly()
	local weekly = data.weekly or {}
	local panel = window.contentPanel.weeklyPanel

	local killGrid = panel.killPanel.grid
	local deliveryGrid = panel.deliveryPanel.grid
	killGrid:destroyChildren()
	deliveryGrid:destroyChildren()

	for _, task in ipairs(weekly.kills or {}) do
		local cell = g_ui.createWidget("TaskBoardKillCell", killGrid)
		fillKillCell(cell, task)
	end
	for i, task in ipairs(weekly.deliveries or {}) do
		local cell = g_ui.createWidget("TaskBoardDeliveryCell", deliveryGrid)
		fillDeliveryCell(cell, task, i)
	end

	local expCost = weekly.expCost or 0
	for _, entry in ipairs({ { panel.killPanel.unlockButton, weekly.killsExp, "kill", "Kill" }, { panel.deliveryPanel.unlockButton, weekly.deliveryExp, "delivery", "Delivery" } }) do
		local button, unlocked, key, label = entry[1], entry[2], entry[3], entry[4]
		button:setVisible(not unlocked)
		button:setTooltip(string.format("Unlock 3 more %s Tasks per week, permanently, for %s gold (bank).", label, comma(expCost)))
		button.onClick = function()
			TaskBoard.confirm(string.format("Unlock 3 additional weekly %s Tasks permanently for %s gold?", label, comma(expCost)), function()
				send("weekly_unlock|" .. key)
			end)
		end
	end

	-- info central: os DOIS formatos do binario deles (0x140e3a74b/0x140e3a8d2) —
	-- o curto quando o XP de kill e delivery e' o mesmo
	local killXp, delivXp = 0, 0
	if weekly.kills and weekly.kills[1] then
		killXp = weekly.kills[1].xp or 0
	end
	if weekly.deliveries and weekly.deliveries[1] then
		delivXp = weekly.deliveries[1].xp or 0
	end
	if killXp == delivXp then
		panel.weeklyInfoLabel:setText(string.format("Each task rewards you with %s XP.", comma(killXp)))
	else
		panel.weeklyInfoLabel:setText(string.format("Each kill task will reward you with %s XP and each delivery task will reward you with %s XP.", comma(killXp), comma(delivXp)))
	end

	-- barra de progresso: rotulos sao a arte progress-labels; o fill e' a
	-- arte destiny_wheel/progressBar clipada por completed/18 (max fixo 18,
	-- como o updater deles passa ao ProgressBarSD)
	local completed = weekly.completed or 0
	local barFill = panel.progressPanel.barBg.barFill
	local pct = math.min(completed / 18, 1)
	local innerW = math.floor(587 * pct)
	barFill:setVisible(innerW > 0)
	if innerW > 0 then
		barFill:setWidth(innerW)
		barFill:setImageClip({ x = 0, y = 0, width = math.max(1, math.floor(197 * pct)), height = 12 })
	end

	-- weekly rewards
	local killsDone, delivDone = 0, 0
	for _, task in ipairs(weekly.kills or {}) do
		if task.claimed then killsDone = killsDone + 1 end
	end
	for _, task in ipairs(weekly.deliveries or {}) do
		if task.claimed then delivDone = delivDone + 1 end
	end
	local killVal = (weekly.kills and weekly.kills[1] and weekly.kills[1].htp) or 25
	local delivVal = (weekly.deliveries and weekly.deliveries[1] and weekly.deliveries[1].htp) or 75
	local rewards = panel.rewardsPanel
	rewards.pendingHtpView.value:setText(comma(weekly.pendingHtp))
	rewards.pendingSsView.value:setText(tostring(completed))
	-- template exato do binario (com os valores por task dinamicos)
	rewards.htpMathHelp:setTooltip(string.format(
		"Hunting Task Points:\n\n    %d * %d (from Kill Tasks)\n+ %d * %d (from Delivery Tasks)\n_______________________\n\n*        %d (from completing Tasks)\n=        %s Hunting Task Points",
		killsDone, killVal, delivDone, delivVal, weekly.mult or 1, comma(weekly.pendingHtp)))
	rewards.daysLabel:setText((weekly.days or 0) .. " day(s) remaining")
	rewards.daysLabel:setColor((weekly.days or 7) <= 1 and "#d33c3c" or "#c0c0c0")

	-- overlay de resultados/escolha. Dois modos, do builder deles
	-- (0x140e22030, flag dl): PRIMEIRA abertura (sem semana anterior) =
	-- fundo pre-renderizado weekly-choice-bg, banner top 59, linhas ocultas;
	-- RESULTADOS (semana virou) = ditherpattern sobre o conteudo real,
	-- banner top 41, linhas visiveis
	local overlay = panel.weeklyOverlay
	overlay:setVisible(weekly.choicePending == true)
	local results = weekly.results
	local showResults = weekly.choicePending == true and results ~= nil
	local firstOpen = weekly.choicePending == true and results == nil
	overlay.choiceBg:setVisible(firstOpen)
	overlay.choiceDither:setVisible(showResults)
	-- no modo primeira abertura os paineis reais somem (o fundo e' a imagem)
	for _, w in ipairs({ panel.killPanel, panel.deliveryPanel, panel.weeklyInfoLabel, panel.progressPanel, panel.rewardsPanel }) do
		w:setVisible(not firstOpen)
	end
	if weekly.choicePending then
		local rw = overlay.resultsWindow
		rw.resultsBackdrop:setMarginTop(showResults and 41 or 59)
		rw.resultsKills:setVisible(showResults)
		rw.resultsDeliveries:setVisible(showResults)
		rw.resultsReward:setVisible(showResults)
		if showResults then
			-- formatos exatos do builder: "completed X / Y", "Total earned: X and Y"
			rw.resultsKills:setText(string.format("You have completed %d / %d kill tasks.", results.kills or 0, results.kt or 6))
			rw.resultsDeliveries:setText(string.format("You have completed %d / %d delivery tasks.", results.deliveries or 0, results.dt or 6))
			rw.resultsReward:setText(string.format("Total earned: %s and %d", comma(results.htp), results.ss or 0))
		end

		local levelOk = {}
		for _, d in ipairs(data.diffs or {}) do
			levelOk[d.id] = { ok = d.ok, level = d.level }
		end
		local buttons = { beginner = rw.choiceBeginner, adept = rw.choiceAdept, expert = rw.choiceExpert, master = rw.choiceMaster }
		for diff, button in pairs(buttons) do
			local baseY = CHOICE_CLIP_Y[diff]
			local info = levelOk[diff] or { ok = true, level = 0 }
			button:setEnabled(info.ok)
			button:setImageClip({ x = 0, y = info.ok and baseY or (baseY + 40), width = 108, height = 20 })
			-- tooltips do rubinot_dx.exe (cluster 0x3e34490), requisito incluso
			button:setTooltip(CHOICE_TOOLTIP[diff]
				.. (info.level > 0 and string.format(" (Requires level %d)", info.level) or ""))
		end
	end
end

-- ============================================================================
-- shop
-- ============================================================================

function TaskBoard.renderShop()
	local panel = window.contentPanel.shopPanel
	local list = panel.shopInset.shopList
	list:destroyChildren()

	for _, offer in ipairs(data.shop or {}) do
		local widget = g_ui.createWidget("TaskBoardShopOffer", list)
		widget.headerBar.caption:setText(offer.name)
		widget.descLabel:setText(offer.desc or "")
		widget.priceView.icon:setImageSource(ICON.htp)
		widget.priceView.value:setText(comma(offer.price))
		local backdrop = SHOP_CAT_BACKDROP[offer.cat]
		if backdrop then
			widget.catBackdrop:setImageSource("/images/game/taskboard/" .. backdrop)
		end

		widget.creature:setVisible(false)
		widget.item:setVisible(false)
		widget.promoIcon:setVisible(false)
		widget.bed0:setVisible(false)
		widget.bed1:setVisible(false)
		if offer.cat == "mount" and offer.clientId and offer.clientId > 0 then
			-- o clientId da montaria e' um looktype: mostra so a montaria (igual RubinOT)
			widget.creature:setVisible(true)
			widget.creature:setOutfit({ type = offer.clientId })
		elseif offer.look and offer.look > 0 then
			widget.creature:setVisible(true)
			widget.creature:setOutfit({ type = offer.look, addons = (offer.addon or 0) > 0 and offer.addon or 0 })
		elseif (offer.promo or 0) > 0 then
			-- card Bonus Promotion Points: icone + "Already purchased X / 50."
			widget.promoIcon:setVisible(true)
			widget.wheelLabel:setVisible(true)
			widget.wheelLabel:setText(string.format("Already purchased %d / 50.", data.promoTotal or 0))
		elseif (offer.itemId2 or 0) > 0 then
			-- Bone Bed: as duas metades empilhadas (bedOffered0/1 do builder)
			widget.bed0:setVisible(true)
			widget.bed0:setItemId(offer.itemId)
			widget.bed1:setVisible(true)
			widget.bed1:setItemId(offer.itemId2)
		elseif offer.itemId and offer.itemId > 0 then
			widget.item:setVisible(true)
			widget.item:setItemId(offer.itemId)
		end

		-- estados do Buy: tooltips exatos do fill deles (0x140e3d3b0)
		local button = widget.buyButton
		local owned = offer.owned and not offer.repeatable
		if (offer.promo or 0) > 0 then
			owned = (data.promoTotal or 0) >= 50
		end
		local htp = (data.bal and data.bal.htp) or 0
		if offer.locked then
			button:setEnabled(false)
			button:setTooltip(offer.locked)
		elseif owned then
			button:setEnabled(false)
			button:setTooltip("Not available.")
		elseif htp < offer.price then
			button:setEnabled(false)
			button:setTooltip("You don't have enough Hunting Task Points.")
		else
			button:setEnabled(true)
			button:setTooltip(nil)
			button.onClick = function()
				TaskBoard.confirm(string.format('Are you sure you want to purchase the offer "%s" for %s Hunting Task Points?', offer.name, comma(offer.price)), function()
					send("buy|" .. offer.id)
				end)
			end
		end
	end
end

-- ============================================================================
-- preferred list (overlay da aba bounty)
-- ============================================================================

local function preferredWindow()
	return window.contentPanel.bountyPanel.preferredOverlay.preferredWindow
end

function TaskBoard.openPreferred()
	window.contentPanel.bountyPanel.preferredOverlay:setVisible(true)
	TaskBoard.renderPreferred()
end

function TaskBoard.closePreferred()
	window.contentPanel.bountyPanel.preferredOverlay:setVisible(false)
end

local function applyRowColors(list)
	-- fundos alternados das linhas visiveis (#414141/#484848, do builder deles);
	-- a focada ganha o realce padrao
	local focused = list:getFocusedChild()
	local i = 0
	for _, child in ipairs(list:getChildren()) do
		if child:isVisible() then
			i = i + 1
			if child == focused then
				child:setBackgroundColor("#585858")
			else
				child:setBackgroundColor(i % 2 == 1 and "#414141" or "#484848")
			end
		end
	end
end

function TaskBoard.filterCreatureList()
	local pw = preferredWindow()
	local filter = pw.creatureListInset.searchEdit:getText():lower()
	local list = pw.creatureListInset.creatureListBg.creatureList
	for _, child in ipairs(list:getChildren()) do
		child:setVisible(filter == "" or (child.creatureName or ""):lower():find(filter, 1, true) ~= nil)
	end
	applyRowColors(list)
end

function TaskBoard.clearPrefSearch()
	preferredWindow().creatureListInset.searchEdit:setText("")
end

local function selectedCreature()
	local focused = preferredWindow().creatureListInset.creatureListBg.creatureList:getFocusedChild()
	return focused and focused.creatureName or nil
end

local function lookByName(name)
	for _, entry in ipairs(creaturePool) do
		if entry.name == name then
			return entry.look, entry.colors
		end
	end
	return 0
end

local function fillPrefSide(row, box, creatureWidget, button, costLabel, list, slot, creatureName, clearCost)
	creatureWidget:setVisible(false)
	if creatureName and creatureName ~= "" then
		if setCreatureLook(creatureWidget, lookByName(creatureName)) then
			creatureWidget:setVisible(true)
		end
		box:setTooltip(creatureName)
		button:setStyle("TaskBoardClearButton")
		button:setEnabled((data.bal.bp or 0) >= clearCost)
		button:setTooltip(string.format("Clear %s for %d Bounty Points.", creatureName, clearCost))
		costLabel:setVisible(true)
		costLabel.value:setText(tostring(clearCost))
		button.onClick = function()
			send("prefclear|" .. list .. "|" .. slot)
		end
	else
		box:setTooltip("Empty slot")
		button:setStyle("TaskBoardAssignButton")
		button:setEnabled(true)
		button:setTooltip("Assign the creature selected in the list to this slot.")
		costLabel:setVisible(false)
		button.onClick = function()
			local creature = selectedCreature()
			if not creature then
				displayErrorBox("Task Board", "Select a creature in the list first.")
				return
			end
			send("pref|" .. list .. "|" .. slot .. "|" .. creature)
		end
	end
end

function TaskBoard.renderPreferred()
	if not data then
		return
	end
	local pw = preferredWindow()
	local prefs = data.prefs or {}

	-- lista de criaturas com preview ANIMADO (outfitId do builder deles);
	-- mantem selecao/filtro
	local list = pw.creatureListInset.creatureListBg.creatureList
	local focused = selectedCreature()
	list:destroyChildren()
	list.onChildFocusChange = function()
		applyRowColors(list)
	end
	for _, entry in ipairs(creaturePool) do
		local row = g_ui.createWidget("TaskBoardCreatureRow", list)
		row.creatureName = entry.name
		row.creatureNameLabel:setText(entry.name)
		setCreatureLook(row.creatureOutfit, entry.look, entry.colors)
		row.onMouseRelease = function(widget)
			list:focusChild(widget, MouseFocusReason)
		end
		if focused == entry.name then
			list:focusChild(row, ActiveFocusReason)
		end
	end
	TaskBoard.filterCreatureList()

	-- linhas de slot
	local slots = pw.selectionPanel.slotsPanel
	slots:destroyChildren()
	local unlocked = prefs.unlocked or 1
	local costs = prefs.costs or { 0, 300, 600, 900, 1200 }
	local clearCost = prefs.clearCost or 0
	for slot = 1, 5 do
		local row = g_ui.createWidget("TaskBoardPrefSlotRow", slots)
		if slot <= unlocked then
			row.openPanel:setVisible(true)
			row.lockedPanel:setVisible(false)
			fillPrefSide(row, row.openPanel.prefBox, row.openPanel.prefCreature, row.openPanel.prefButton, row.openPanel.prefCostView, "preferred", slot, prefs.preferred and prefs.preferred[slot], clearCost)
			fillPrefSide(row, row.openPanel.avoidBox, row.openPanel.avoidCreature, row.openPanel.avoidButton, row.openPanel.avoidCostView, "unwanted", slot, prefs.unwanted and prefs.unwanted[slot], clearCost)
		else
			row.openPanel:setVisible(false)
			row.lockedPanel:setVisible(true)
			local locked = row.lockedPanel
			-- como no RubinOT: TODA linha travada mostra Unlock + custo
			-- (300/600/900/1200); so a proxima da fila fica clicavel
			local cost = costs[slot] or 0
			locked.unlockButton:setVisible(true)
			locked.unlockCostView:setVisible(true)
			locked.unlockCostView.value:setText(tostring(cost))
			if slot == unlocked + 1 then
				locked.unlockButton:setEnabled((data.bal.bp or 0) >= cost)
				locked.unlockButton:setTooltip(((data.bal.bp or 0) >= cost)
					and string.format("Unlock this slot row for %d Bounty Points.", cost)
					or "Not enough Bounty Points.")
				locked.unlockButton.onClick = function()
					send("prefunlock|x")
				end
			else
				locked.unlockButton:setEnabled(false)
				locked.unlockButton:setTooltip("Unlock the previous slots first.")
			end
		end
	end
end

-- ============================================================================
-- acessores de teste + acoes simples
-- ============================================================================

-- acessores usados pelos probes de teste (zz_*)
function TaskBoard.getData()
	return data
end

function TaskBoard.getWindow()
	return window
end

function TaskBoard.claimDaily()
	send("daily")
end

function TaskBoard.reroll()
	send("bounty_reroll")
end

function TaskBoard.weeklyChoice(difficulty)
	send("weekly_choice|" .. difficulty)
end

function TaskBoard.confirm(message, callback)
	if pendingConfirm then
		pendingConfirm:destroy()
		pendingConfirm = nil
	end
	local onOk = function()
		if pendingConfirm then
			pendingConfirm:destroy()
			pendingConfirm = nil
		end
		callback()
	end
	local onCancel = function()
		if pendingConfirm then
			pendingConfirm:destroy()
			pendingConfirm = nil
		end
	end
	pendingConfirm = displayGeneralBox("Confirm Purchase", message, {
		{ text = "Buy", callback = onOk },
		{ text = "Cancel", callback = onCancel },
	}, onOk, onCancel)
end
