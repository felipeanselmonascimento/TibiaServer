preyWindow = nil
preyButton = nil
preyWindowButton = nil
preyTracker = nil

local var_0_0 = {}
local var_0_1 = {}
local var_0_2
local var_0_3 = {}
local var_0_4 = {}
local var_0_5 = {}
local var_0_6 = {}
local var_0_7 = {}
local var_0_8 = {}
local var_0_9 = {}
local var_0_10 = {}
local var_0_11 = {}
local var_0_12 = {}
local var_0_13
local var_0_14
local var_0_15
local var_0_16 = 0
local var_0_17 = 0
local var_0_18 = 0
local var_0_19 = 0
local var_0_20 = 0
local var_0_21 = 1
local var_0_22 = 2
local var_0_23 = 3
local var_0_24 = 4
local var_0_25 = 0
local var_0_26 = 1
local var_0_27 = 2
local var_0_28 = 3
local var_0_29 = 5
local var_0_30 = 0
local var_0_31 = 1
local var_0_32 = 2
local var_0_33 = 3
local var_0_34 = 4
local var_0_35 = 16
local var_0_36 = 11
local var_0_37 = {}
local var_0_38 = ""

function bonusDescription(arg_1_0, arg_1_1, arg_1_2)
	if arg_1_0 == var_0_20 then
		return "Damage bonus (" .. arg_1_2 .. "/10)"
	elseif arg_1_0 == var_0_21 then
		return "Damage reduction bonus (" .. arg_1_2 .. "/10)"
	elseif arg_1_0 == var_0_22 then
		return "XP bonus (" .. arg_1_2 .. "/10)"
	elseif arg_1_0 == var_0_23 then
		return "Loot bonus (" .. arg_1_2 .. "/10)"
	elseif arg_1_0 == var_0_20 then
		return "-"
	end

	return "Uknown bonus"
end

function bonusTypeTranslate(arg_2_0)
	if arg_2_0 == var_0_20 then
		return "Damage Boost"
	elseif arg_2_0 == var_0_21 then
		return "Damage Reduction"
	elseif arg_2_0 == var_0_22 then
		return "Bonus XP"
	elseif arg_2_0 == var_0_23 then
		return "Improved Loot"
	end

	return "None"
end

function bonusTypeTranslateText(arg_3_0, arg_3_1)
	local var_3_0 = "No active bonus."

	if arg_3_0 == var_0_20 then
		var_3_0 = tr("You deal +%s%s extra damage against your prey creature.", arg_3_1, "%")
	elseif arg_3_0 == var_0_21 then
		var_3_0 = tr("You take %s%s less damage from your prey creature.", arg_3_1, "%")
	elseif arg_3_0 == var_0_22 then
		var_3_0 = tr("Killing you prey creature rewards +%s%s extra XP.", arg_3_1, "%")
	elseif arg_3_0 == var_0_23 then
		var_3_0 = tr("Your prey creature has a +%s%s chance do drop additional loot.", arg_3_1, "%")
	end

	return var_3_0
end

function timeleftTranslation(arg_4_0)
	if arg_4_0 == 0 then
		return tr("Free")
	end

	local var_4_0 = string.format("%02.f", math.floor(arg_4_0 / 3600))
	local var_4_1 = string.format("%02.f", math.floor(arg_4_0 / 60 - var_4_0 * 60))

	return var_4_0 .. ":" .. var_4_1
end

-- O pacote de prey deles nao e o oficial: manda os campos de bonus tambem no estado
-- de SELECAO, junta selection/selection-change num evento so e chama de "lockType" o
-- que o oficial chama de "option" (0 nenhum / 1 reroll automatico / 2 travado), na
-- posicao onde o nosso C++ manda "wildcards". Traducao abaixo -- sem ela o
-- onPreySelection recebia nextFreeReroll onde espera a lista de nomes e estourava
-- em ipairs(numero) toda vez que a janela de prey chegava.
--
--   nosso onPreySelection(slot, nomes, outfits, nextFreeReroll, wildcards)
--   deles  onPreySelection(slot, bonusType, bonusValue, bonusGrade, nomes, outfits,
--                          nextFreeReroll, lockType)

-- O nextFreeReroll tambem muda de unidade: o modulo deles foi escrito para o
-- protocolo antigo, que manda MINUTOS num u16 (por isso o setTimeUntilFreeReroll
-- multiplica por 60 e a barra usa 1200 = 20 h como escala). O 15.25 manda SEGUNDOS
-- num u32, entao sem dividir o cronometro sai 60x maior.
--
-- O descarte do valor absurdo abaixo e' cinto de seguranca: o Canary mandava lixo
-- quando o reroll gratis ja estava disponivel (em sendPreyData o
-- std::max<uint32_t>(static_cast<uint32_t>((ts - OTSYS_TIME()) / 1000), 0) nao clampa
-- nada -- o int64 negativo ja virou uint32 gigante antes do max -- e chegavam ~4.29e9
-- segundos). Isso esta corrigido no nosso protocolgame.cpp e a stack roda o
-- elysera/canary buildado deste fork, entao a origem some no proximo build da imagem;
-- a guarda fica para servidor com binario antigo.
local REROLL_MAX_SECONDS = 0x7FFFFFFF

function rerollMinutes(nextFreeReroll)
	nextFreeReroll = tonumber(nextFreeReroll) or 0

	if nextFreeReroll <= 0 or nextFreeReroll >= REROLL_MAX_SECONDS then
		return 0
	end

	return math.floor(nextFreeReroll / 60)
end

function onPreySelectionPacket(slot, names, outfits, nextFreeReroll)
	onPreySelection(slot, 0, 0, 0, names, outfits, rerollMinutes(nextFreeReroll), 0)
end

function onPreySelectionChangePacket(slot, names, outfits, bonusType, bonusValue, bonusGrade, nextFreeReroll)
	onPreySelection(slot, bonusType, bonusValue, bonusGrade, names, outfits, rerollMinutes(nextFreeReroll), 0)
end

function onPreyActivePacket(slot, name, outfit, bonusType, bonusValue, bonusGrade, timeLeft, nextFreeReroll, _, option)
	onPreyActive(slot, name, outfit, bonusType, bonusValue, bonusGrade, timeLeft, rerollMinutes(nextFreeReroll), option or 0)
end

function onPreyInactivePacket(slot, nextFreeReroll, wildcards)
	onPreyInactive(slot, rerollMinutes(nextFreeReroll), wildcards)
end

function onPreyWildcardPacket(slot, raceList, nextFreeReroll)
	onPreyWildcard(slot, raceList, rerollMinutes(nextFreeReroll), 0, 0, 0)
end

-- Mais dois eventos que so mudam de nome/ordem entre o C++ deles e o nosso:
--   deles onResourceBalance(tipo, valor)      nosso onResourcesBalanceChange(valor, valorAntigo, tipo)
--   deles onPreyPrice(preco)                  nosso onPreyRerollPrice(preco, wildcard, direto)
function onResourcesBalanceChangePacket(value, _, resourceType)
	onResourceBalance(resourceType, value)
end

function onPreyRerollPricePacket(price)
	onPreyPrice(price)
end

-- Os eventos com nome igual ao do nosso C++ entram pelo adaptador; o
-- onPreyFreeRolls/onPreyWildcard deles nao existem aqui (o oficial nao manda) e
-- ficaram de fora.
--
-- A tabela SO pode ser montada dentro do init(): onGameEnd/onResourceBalance/
-- onPreyTimeLeft/onPreyPrice/onPreyLocked sao globais definidas depois neste arquivo,
-- e montada aqui em cima o construtor lia nil e a chave nem entrava na tabela -- ou
-- seja, esses eventos nunca chegavam a ser conectados (era por isso que o saldo de
-- gold/wildcards ficava 0, o preco do reroll nao aparecia e slot bloqueado nao ganhava
-- titulo).
--
-- O onGameStart = check fica DE FORA de proposito: o check() so serve para criar os
-- botoes "preyButton"/"preyTrackerButton" no topmenu, e aqui quem abre a prey e o
-- game_sidebuttons (preyDialog/preyWidget) -- conectar duplicaria os botoes. A outra
-- coisa que ele faz (var_0_1 = g_things.getMonsterList()) o show() ja refaz sozinho.
local preyEvents

function init()
	preyEvents = {
		onGameEnd = onGameEnd,
		onResourcesBalanceChange = onResourcesBalanceChangePacket,
		onPreyTimeLeft = onPreyTimeLeft,
		onPreyRerollPrice = onPreyRerollPricePacket,
		onPreyLocked = onPreyLocked,
		onPreyInactive = onPreyInactivePacket,
		onPreyActive = onPreyActivePacket,
		onPreySelection = onPreySelectionPacket,
		onPreySelectionChangeMonster = onPreySelectionChangePacket,
		onPreyWildcardSelection = onPreyWildcardPacket
	}

	connect(g_game, preyEvents)

	preyWindow = g_ui.displayUI("prey")

	preyWindow:hide()

	preyTracker = g_ui.createWidget("PreyTracker", g_ui.getRootWidget())

	preyTracker:setup()
	preyTracker:setContentMaximumHeight(280)
	preyTracker:setContentMinimumHeight(49)
	preyTracker:close()

	preyWindowButton = preyWindow:recursiveGetChildById("preyWindowButton")

	if g_game.isOnline() then
		check()
	end
end

local var_0_39 = {
	shopTempButton = "You can activate this prey whenever your account has Premium Status.",
	autoRerollCheck = "If you tick this option, you will automatically roll for a new prey bonus whenever your prey is about to expire. This will also extend the hunting time of your active prey creature for another 2 hours.",
	rerollBonus = "Click here to get a bonus with a higher value. The bonus for your prey will be selected randomly from one of the following: damage boost, damage reduction, bonus XP, improved loot. Your prey will be active for 2 hours hunting time again. Your prey creature will stay the same.",
	selectionList = "Select a new prey creature for the next 2 hours hunting time. You will benefit from the following bonus:",
	choosePreyButtonBonus = "Click on this button to confirm %s as your prey creature for the next 2 hours hunting time. You will benefit from the following bonus: %s",
	choosePreyButton = "Click on this button to confirm selected monsters as your prey creature for the next 2 hours hunting time.",
	preyCandidate = "Select a new prey creature for the next 2 hours hunting time.",
	rerollButtonBonus = "If you like to select another prey crature, click here to get a new list with 9 creatures to choose from.\nThe newly selected prey will be active for 2 hours hunting time again.",
	rerollButton = "If you like to select another prey crature, click here to get a new list with 9 creatures to choose from.\nThe newly selected prey will be active for 2 hours hunting time again.",
	pickSpecificPrey = "If you like to select another prey creature, click here to choose from all available creatures.\nThe newly selected prey will be active for 2 hours hunting time again.",
	time = "You will get your next Free List Reroll in %s.\nYou get a Free List Reroll every 20 hours for each slot.",
	selectPrey = "Click here to get a bonus with a higher value. The bonus for your prey will be selected randomly from one of the following: damage boost, damage reduction, bonus XP, improved loot. Your prey will be active for 2 hours hunting time again. Your prey creature will stay the same.",
	noBonusIcon = "This prey is not available for your character yet.\nCheck the large blue button(s) to learn how to unlock this prey slot",
	preyWindow = "",
	shopPermButton = "Go to the Store to purchase the Permanent Prey Slot. Once you have completed the purchase, you can activate a prey here, no matter if your character is on a free or a Premium account.",
	time_free = "Your next List Reroll is free of charge.\nYou get a Free List Reroll every 20 hours for each slot.",
	lockPreyCheck = "If you tick this option, you will lock your prey creature and prey bonus. This means whenever your prey is about to expire its hunting time is simply extended by another 2 hours."
}

function onHover(arg_6_0)
	if type(arg_6_0) == "string" then
		return preyWindow.description:setText(var_0_39[arg_6_0])
	elseif type(arg_6_0) == "number" then
		local var_6_0 = preyWindow["slot" .. arg_6_0 + 1]
		local var_6_1 = var_6_0.active.creatureAndBonus
		local var_6_2 = var_6_0.title:getText()
		local var_6_3 = timeleftTranslation(var_6_0.timeLeft)
		local var_6_4 = bonusTypeTranslate(var_6_0.bonusType)
		local var_6_5 = bonusTypeTranslateText(var_6_0.bonusType, var_6_0.bonusValue)
		local var_6_6 = ""

		for iter_6_0 = 1, 10 do
			if iter_6_0 <= var_6_0.bonusGrade then
				var_6_6 = var_6_6 .. "^"
			else
				var_6_6 = var_6_6 .. ";"
			end
		end

		local var_6_7 = tr("Creature: %s\nDuration: %s\nValue: %s\nType: %s\n%s", var_6_2, var_6_3, var_6_6, var_6_4, var_6_5)

		return preyWindow.description:setText(var_6_7)
	end

	if not arg_6_0:isVisible() then
		return false
	end

	local var_6_8 = arg_6_0:getId()
	local var_6_9 = var_0_39[var_6_8]

	if not var_6_9 then
		return
	end

	if var_6_8 == "choosePreyButton" and arg_6_0:getActionId() > 0 then
		local var_6_10 = preyWindow["slot" .. arg_6_0:getActionId()]
		local var_6_11 = var_6_10.bonusType
		local var_6_12 = var_6_10.bonusValue

		if var_6_11 > 0 then
			if var_6_10.wildcard:isVisible() and var_6_10.wildcard.monsterList:getFocusedChild() then
				local var_6_13 = var_6_10.wildcard.monsterList:getFocusedChild():getText()
				local var_6_14 = tr("+%s%s %s", var_6_12, "%", getBonusDescription(var_6_11))

				var_6_9 = tr(var_0_39.choosePreyButtonBonus, var_6_13, var_6_14)
			elseif var_6_10.select:isVisible() then
				local var_6_15 = var_6_10.select.list:getFocusedChild() or var_6_10.select.list:getFirstChild()

				if var_6_15 then
					local var_6_16 = tr("+%s%s %s", var_6_12, "%", getBonusDescription(var_6_11))

					var_6_9 = tr(var_0_39.choosePreyButtonBonus, var_6_15.creature:getTooltip(), var_6_16)
				end
			end
		end
	elseif var_6_8 == "time" then
		if arg_6_0:getText() == "Free" then
			var_6_9 = var_0_39.time_free
		else
			var_6_9 = tr(var_6_9, arg_6_0:getText())
		end
	end

	preyWindow.description:setText(var_6_9)
end

function onSpecialHover(arg_7_0, arg_7_1, arg_7_2)
	local var_7_0 = var_0_39[arg_7_0]

	if arg_7_0 == "selectionList" then
		if arg_7_1 == var_0_24 then
			preyWindow.description:setText(var_0_39.selectPrey)
		else
			local var_7_1 = tr("%s +%s%s %s", var_7_0, arg_7_2, "%", getBonusDescription(arg_7_1))

			preyWindow.description:setText(var_7_1)
		end
	end
end

function terminate()
	disconnect(g_game, preyEvents)

	if preyButton then
		preyButton:destroy()
	end

	if var_0_15 then
		var_0_15:destroy()
	end

	preyWindow:destroy()
	preyTracker:destroy()

	if var_0_14 then
		var_0_14:destroy()

		var_0_14 = nil
	end
end

function setUnsupportedSettings()
	local var_9_0 = {
		"slot1",
		"slot2",
		"slot3"
	}

	for iter_9_0, iter_9_1 in pairs(var_9_0) do
		local var_9_1 = preyWindow[iter_9_1]

		for iter_9_2, iter_9_3 in pairs({
			var_9_1.active,
			var_9_1.inactive,
			var_9_1.select
		}) do
			iter_9_3.buttonsPanel.select.price.text:setText("5")
			iter_9_3:recursiveGetChildById("pickSpecificPrey"):setOn(true)
			iter_9_3.buttonsPanel.select.price.text:setColor("#c0c0c0")

			if var_0_19 < 5 then
				iter_9_3.buttonsPanel.select.price.text:setColor("#d33c3c")
				iter_9_3:recursiveGetChildById("pickSpecificPrey"):setOn(false)
			end

			iter_9_3:recursiveGetChildById("pickSpecificPrey").onClick = function()
				if not iter_9_3:recursiveGetChildById("pickSpecificPrey"):isOn() then
					return
				end

				if var_0_19 - 5 < 0 then
					return
				end

				onConfirmUsingWildcard(iter_9_0 - 1, 5, var_0_28)
			end

			iter_9_3.buttonsPanel.reroll.button.rerollButton:setOn(true)
			iter_9_3.buttonsPanel.reroll.price.text:setColor("#c0c0c0")

			local var_9_2 = iter_9_3.buttonsPanel.reroll.button.time

			if var_0_16 + var_0_17 < var_0_18 and var_9_2:getText() ~= "Free" then
				iter_9_3.buttonsPanel.reroll.price.text:setColor("#d33c3c")
				iter_9_3.buttonsPanel.reroll.button.rerollButton:setOn(false)
			end

			var_9_2:setPercent(var_9_2:getPercent())
		end

		for iter_9_4, iter_9_5 in pairs({
			var_9_1.active,
			var_9_1.inactive
		}) do
			iter_9_5.buttonsPanel.choose.price.text:setText("1")
			iter_9_5.buttonsPanel.choose.price.text:setColor("#c0c0c0")
			iter_9_5:recursiveGetChildById("rerollBonus"):setOn(true)

			iter_9_5:recursiveGetChildById("rerollBonus").onClick = function()
				if not iter_9_5:recursiveGetChildById("rerollBonus"):isOn() then
					return
				end

				onConfirmUsingWildcard(iter_9_0 - 1, 1, var_0_26)
			end

			if var_0_19 < 1 then
				iter_9_5.buttonsPanel.choose.price.text:setColor("#d33c3c")
				iter_9_5:recursiveGetChildById("rerollBonus"):setOn(false)
			end

			iter_9_5.buttonsPanel.autoRerollPrice.text:setText("1")
			iter_9_5.buttonsPanel.autoRerollPrice.text:setColor("#c0c0c0")

			if var_0_19 < 1 then
				iter_9_5.buttonsPanel.autoRerollPrice.text:setColor("#d33c3c")
			end

			iter_9_5.buttonsPanel.lockPreyPrice.text:setText("5")
			iter_9_5.buttonsPanel.lockPreyPrice.text:setColor("#c0c0c0")

			if var_0_19 < 5 then
				iter_9_5.buttonsPanel.lockPreyPrice.text:setColor("#d33c3c")
			end

			function iter_9_5.buttonsPanel.autoReroll.autoRerollCheck.onClick()
				if iter_9_5.buttonsPanel.autoReroll.autoRerollCheck:isChecked() then
					g_game.preyAction(iter_9_0 - 1, var_0_29, 0)
				else
					onEnableAutoReroll(iter_9_0 - 1)
				end
			end

			function iter_9_5.buttonsPanel.lockPrey.lockPreyCheck.onClick()
				if iter_9_5.buttonsPanel.lockPrey.lockPreyCheck:isChecked() then
					g_game.preyAction(iter_9_0 - 1, var_0_29, 0)
				else
					onEnableLockPrey(iter_9_0 - 1)
				end
			end

			iter_9_5.buttonsPanel.autoReroll.autoRerollCheck:setChecked(false)
			iter_9_5.buttonsPanel.lockPrey.lockPreyCheck:setChecked(false)

			if var_9_1.lockType == 1 then
				iter_9_5.buttonsPanel.autoReroll.autoRerollCheck:setChecked(true)
			elseif var_9_1.lockType == 2 then
				iter_9_5.buttonsPanel.lockPrey.lockPreyCheck:setChecked(true)
			end
		end
	end
end

function check()
	var_0_1 = g_things.getMonsterList()

	if g_game.getFeature(GamePrey) then
		if not preyButton then
			preyButton = modules.client_topmenu.addRightGameToggleButton("preyButton", tr("Prey Dialog"), "/images/icons/icon-preydialogue", toggle)
		end

		if not var_0_15 then
			var_0_15 = modules.client_topmenu.addRightGameToggleButton("preyTrackerButton", tr("Kill Tracker"), "/images/icons/icon-prey-widget", toggleTracker)
		end
	elseif preyButton then
		preyButton:destroy()

		preyButton = nil
	end
end

function toggleTracker()
	if preyTracker:isVisible() then
		preyTracker:close()
	else
		if not m_interface.addToPanels(preyTracker) then
			modules.game_sidebuttons.setButtonVisible("preyWidget", false)

			return false
		end

		preyTracker:open()
		preyTracker:getParent():moveChildToIndex(preyTracker, #preyTracker:getParent():getChildren())
	end
end

function onGameEnd()
	preyWindow.slot3.lockType = nil

	hide()
end

function hide(arg_17_0)
	var_0_1 = nil

	preyWindow:hide()

	if not arg_17_0 then
		preyTracker:close()
		preyTracker:setParent(nil)
	end

	g_client.setInputLockWidget(nil)
	preyWindowButton:setChecked(false)

	if var_0_14 then
		var_0_14:destroy()

		var_0_14 = nil
	end

	if var_0_13 then
		removeEvent(var_0_13)

		var_0_13 = nil
	end
end

function show(arg_18_0)
	preyWindowButton:setChecked(true)
	setUnsupportedSettings()
	preyWindow:show(true)
	preyWindow:raise()
	preyWindow:focus()
	g_client.setInputLockWidget(preyWindow)

	if arg_18_0 ~= nil then
		preyWindow:setPosition(arg_18_0)
	end

	local var_18_0 = g_game.getLocalPlayer()

	onResourceBalance(ResourceBank, var_18_0:getResourceValue(ResourceBank))
	onResourceBalance(ResourceInventary, var_18_0:getResourceValue(ResourceInventary))
	onResourceBalance(ResourcePreyBonus, var_18_0:getResourceValue(ResourcePreyBonus))

	if var_0_1 == nil then
		var_0_1 = g_things.getMonsterList()
	end

	updateWildCardWindow()

	var_0_13 = cycleEvent(function()
		updateRerollTime()
	end, 1000)
end

function toggle()
	if preyWindow:isVisible() then
		return hide(true)
	end

	preyWindow:show(true)
	preyWindow:raise()
	preyWindow:focus()
end

function onPreyFreeRolls(arg_21_0, arg_21_1)
	local var_21_0 = preyWindow["slot" .. arg_21_0 + 1]
	local var_21_1 = arg_21_1 / 1200 * 100
	local var_21_2 = timeleftTranslation(arg_21_1 * 60)

	if not var_21_0 then
		return
	end

	for iter_21_0, iter_21_1 in pairs({
		var_21_0.active,
		var_21_0.inactive
	}) do
		local var_21_3 = iter_21_1.reroll.button.time
		local var_21_4 = iter_21_1.reroll.price.text

		var_21_3:setText(var_21_2)

		if arg_21_1 == 0 then
			var_21_4:setText("Free")
		end

		var_21_3:setPercent(var_21_1)
	end
end

function onPreyTimeLeft(arg_22_0, arg_22_1)
	var_0_37[arg_22_0] = var_0_37[arg_22_0] or {
		two = "",
		one = ""
	}

	local var_22_0 = var_0_37[arg_22_0].one .. timeleftTranslation(arg_22_1) .. var_0_37[arg_22_0].two
	local var_22_1 = preyTracker.contentsPanel["slot" .. arg_22_0 + 1]
	local var_22_2 = string.gsub(var_22_1:getTooltip(), "[^\n]*Duration: [^\n]*\n?", "Duration: " .. timeleftTranslation(arg_22_1) .. "\n")

	var_22_1:setTooltip(var_22_2)

	local var_22_3 = arg_22_1 / 7200 * 100

	arg_22_0 = "slot" .. arg_22_0 + 1

	local var_22_4 = preyTracker.contentsPanel[arg_22_0]

	var_22_4.time:setPercent(var_22_3)

	for iter_22_0, iter_22_1 in pairs({
		var_22_4.creatureName,
		var_22_4.creature,
		var_22_4.preyType,
		var_22_4.time
	}) do
		iter_22_1:setTooltip(var_22_0)

		function iter_22_1.onClick()
			show()
		end
	end

	local var_22_5 = preyWindow[arg_22_0]

	if not var_22_5 then
		return
	end

	local var_22_6 = var_22_5.active.creatureAndBonus.timeLeft
	local var_22_7 = var_22_5.active.creatureAndBonus.textLabel
	local var_22_8 = timeleftTranslation(arg_22_1, true)

	var_22_7:setText(var_22_8)
	var_22_6:setPercent(var_22_3)
end

function onPreyPrice(arg_24_0)
	var_0_18 = arg_24_0

	local var_24_0 = {
		"slot1",
		"slot2",
		"slot3"
	}

	for iter_24_0, iter_24_1 in pairs(var_24_0) do
		local var_24_1 = preyWindow[iter_24_1]

		for iter_24_2, iter_24_3 in pairs({
			var_24_1.active,
			var_24_1.inactive,
			var_24_1.select
		}) do
			local var_24_2 = iter_24_3.buttonsPanel.reroll.price.text
			local var_24_3 = iter_24_3.buttonsPanel.reroll.button.time

			if var_24_3:getText() ~= "Free" then
				local var_24_4 = arg_24_0 < 100000 and comma_value(arg_24_0) or math.ceil(arg_24_0 / 1000) .. "  k"

				var_24_2:setText(var_24_4)
				iter_24_3.buttonsPanel.reroll.price.textOff:setVisible(false)
			else
				var_24_2:setText(0)
				iter_24_3.buttonsPanel.reroll.price.textOff:setText(math.ceil(arg_24_0 / 1000) .. " k")
				iter_24_3.buttonsPanel.reroll.price.textOff:setVisible(true)
				var_24_3:setPercent(0)
			end
		end
	end

	setUnsupportedSettings()
end

function setTimeUntilFreeReroll(arg_25_0, arg_25_1)
	var_0_0[arg_25_0] = {
		minutesLeft = arg_25_1,
		startTime = os.time()
	}

	local var_25_0 = preyWindow["slot" .. arg_25_0 + 1]

	if not var_25_0 then
		return
	end

	local var_25_1 = arg_25_1 / 1200 * 100
	local var_25_2 = timeleftTranslation(arg_25_1 * 60)

	for iter_25_0, iter_25_1 in pairs({
		var_25_0.active,
		var_25_0.inactive,
		var_25_0.select
	}) do
		local var_25_3 = iter_25_1.buttonsPanel.reroll.button.time

		var_25_3:setPercent(var_25_1)
		var_25_3:setText(var_25_2)

		local var_25_4 = iter_25_1.buttonsPanel.reroll.price.text

		if arg_25_1 > 0 then
			local var_25_5 = var_0_18 < 100000 and comma_value(var_0_18) or math.ceil(var_0_18 / 1000) .. "  k"

			var_25_4:setText(var_25_5)
			iter_25_1.buttonsPanel.reroll.price.textOff:setVisible(false)
		else
			var_25_4:setText(0)
			iter_25_1.buttonsPanel.reroll.price.textOff:setText(math.ceil(var_0_18 / 1000) .. " k")
			iter_25_1.buttonsPanel.reroll.price.textOff:setVisible(true)
		end

		function iter_25_1.buttonsPanel.reroll.button.rerollButton.onClick()
			if not iter_25_1.buttonsPanel.reroll.button.rerollButton:isOn() then
				return
			end

			onRerollButtonAction(arg_25_0, arg_25_1 <= 0)
		end
	end
end

function setBonusGradeStars(arg_27_0, arg_27_1)
	local var_27_0 = preyWindow["slot" .. arg_27_0 + 1].active.creatureAndBonus.bonus.grade

	var_27_0:destroyChildren()

	for iter_27_0 = 1, 10 do
		if iter_27_0 <= arg_27_1 then
			g_ui.createWidget("Star", var_27_0).onHoverChange = function()
				onHover(arg_27_0)
			end
		else
			g_ui.createWidget("NoStar", var_27_0).onHoverChange = function()
				onHover(arg_27_0)
			end
		end
	end
end

function getBigIconPath(arg_30_0)
	local var_30_0 = "/images/game/prey/"

	if arg_30_0 == var_0_20 then
		return var_30_0 .. "prey_bigdamage"
	elseif arg_30_0 == var_0_21 then
		return var_30_0 .. "prey_bigdefense"
	elseif arg_30_0 == var_0_22 then
		return var_30_0 .. "prey_bigxp"
	elseif arg_30_0 == var_0_23 then
		return var_30_0 .. "prey_bigloot"
	end
end

function getSmallIconPath(arg_31_0)
	local var_31_0 = "/images/game/prey/"

	if arg_31_0 == var_0_20 then
		return var_31_0 .. "prey_damage"
	elseif arg_31_0 == var_0_21 then
		return var_31_0 .. "prey_defense"
	elseif arg_31_0 == var_0_22 then
		return var_31_0 .. "prey_xp"
	elseif arg_31_0 == var_0_23 then
		return var_31_0 .. "prey_loot"
	end

	return var_31_0 .. "prey_no_bonus"
end

function getExtendIcon(arg_32_0)
	local var_32_0 = "/images/game/prey/"
	local var_32_1 = g_game.getLocalPlayer()

	if not var_32_1 then
		return var_32_0 .. "prey-auto-extend-disabled"
	end

	local var_32_2 = var_32_1:getResourceValue(ResourcePreyBonus)

	if arg_32_0 == 1 then
		return var_32_2 < 1 and var_32_0 .. "prey-auto-reroll-enabled-failing" or var_32_0 .. "prey-auto-reroll-enabled"
	elseif arg_32_0 == 2 then
		return var_32_2 < 5 and var_32_0 .. "prey-lock-prey-enabled-failing" or var_32_0 .. "prey-lock-prey-enabled"
	end

	return var_32_0 .. "prey-auto-extend-disabled"
end

function getBonusDescription(arg_33_0)
	if arg_33_0 == var_0_20 then
		return "Damage Boost"
	elseif arg_33_0 == var_0_21 then
		return "Damage Reduction"
	elseif arg_33_0 == var_0_22 then
		return "XP Bonus"
	elseif arg_33_0 == var_0_23 then
		return "Improved Loot"
	end

	return "None"
end

function getTooltipBonusDescription(arg_34_0, arg_34_1)
	if arg_34_0 == var_0_20 then
		return "You deal +" .. arg_34_1 .. "% extra damage against your prey creature."
	elseif arg_34_0 == var_0_21 then
		return "You take " .. arg_34_1 .. "% less damage from your prey creature."
	elseif arg_34_0 == var_0_22 then
		return "Killing your prey creature rewards +" .. arg_34_1 .. "% extra XP."
	elseif arg_34_0 == var_0_23 then
		return "Your creature has a +" .. arg_34_1 .. "% chance to drop additional loot."
	end
end

function capitalFormatStr(arg_35_0)
	local var_35_0 = ""

	arg_35_0 = string.split(arg_35_0, " ")

	for iter_35_0, iter_35_1 in ipairs(arg_35_0) do
		var_35_0 = var_35_0 .. " " .. string.gsub(iter_35_1, "^%l", string.upper)
	end

	return var_35_0:trim()
end

function onItemBoxChecked(arg_36_0, arg_36_1, arg_36_2)
	if not arg_36_0 then
		return
	end

	if arg_36_1 and arg_36_1.highlight then
		arg_36_1.highlight:setBackgroundColor("alpha")
		arg_36_1:setBorderWidth(0)
		arg_36_1:setBorderColor("alpha")
	end

	if arg_36_0.creature then
		local var_36_0 = tr("Selected: %s", arg_36_0.creature:getTooltip())

		preyWindow["slot" .. arg_36_2].title:setText(short_text(var_36_0, 28))
		preyWindow["slot" .. arg_36_2].select:recursiveGetChildById("choosePreyButton"):setOn(true)
		preyWindow["slot" .. arg_36_2].select:recursiveGetChildById("choosePreyButton"):setActionId(arg_36_2)
	end

	if arg_36_0.highlight then
		arg_36_0.highlight:setBackgroundColor("white")
		arg_36_0:setChecked(true)
	end

	arg_36_0:setBorderWidth(1)
	arg_36_0:setBorderColor("white")
end

function onResourceBalance(arg_37_0, arg_37_1)
	if arg_37_0 == ResourceBank then
		var_0_16 = arg_37_1
	elseif arg_37_0 == ResourceInventary then
		var_0_17 = arg_37_1
	elseif arg_37_0 == ResourcePreyBonus then
		var_0_19 = arg_37_1

		preyWindow.wildCards.text:setText(var_0_19)
	end

	local var_37_0 = {}

	setStringColor(var_37_0, "Cash: " .. comma_value(var_0_17), "#3f3f3f")
	setStringColor(var_37_0, " $", "#f7e6fe")
	setStringColor(var_37_0, "\nBank: " .. comma_value(var_0_16), "#3f3f3f")
	setStringColor(var_37_0, " $", "#f7e6fe")
	preyWindow.gold.text:setTooltip(var_37_0)
	setUnsupportedSettings()

	if arg_37_0 == ResourceBank or arg_37_0 == ResourceInventary then
		preyWindow.gold.text:setText(comma_value(var_0_16 + var_0_17))
	end
end

function onWildcardChange(arg_38_0, arg_38_1, arg_38_2, arg_38_3)
	if not arg_38_0 then
		return
	end

	if not arg_38_1 then
		arg_38_0.wildcard.choose.button.choosePreyButton:setOn(false)
		arg_38_0.wildcard.choose.button.choosePreyButton:setActionId(0)

		var_0_11[arg_38_3] = nil
		var_0_12[arg_38_3] = nil

		arg_38_0.title:setText("Select your prey creature")
		arg_38_0.wildcard.panel.creature:setOutfit({})

		return
	end

	arg_38_0.wildcard.choose.button.choosePreyButton:setOn(true)
	arg_38_0.wildcard.choose.button.choosePreyButton:setActionId(string.match(arg_38_0:getId(), "%d+$"))
	arg_38_1:setBackgroundColor("#585858")

	if arg_38_2 then
		arg_38_2:setBackgroundColor(arg_38_2.background)
	end

	if var_0_11[arg_38_3] then
		var_0_11[arg_38_3]:setBackgroundColor(var_0_11[arg_38_3].background)
		var_0_11[arg_38_3]:setColor("#c0c0c0")
	end

	var_0_11[arg_38_3] = arg_38_1
	var_0_12[arg_38_3] = tonumber(arg_38_1:getId())

	local var_38_0 = g_things.getMonsterList()[var_0_12[arg_38_3]]

	if not var_38_0 then
		return
	end

	arg_38_0.title:setText("Selected: " .. short_text(var_38_0[1], 18))
	arg_38_0.wildcard.panel.creature:setOutfit({
		type = var_38_0[2],
		auxType = var_38_0[3],
		head = var_38_0[4],
		body = var_38_0[5],
		legs = var_38_0[6],
		feet = var_38_0[7],
		addons = var_38_0[8]
	})
end

function onTextEdit(arg_39_0)
	var_0_38 = arg_39_0:getText()

	updateSearchWildcard(arg_39_0:getParent():getParent())
end

function move(arg_40_0, arg_40_1, arg_40_2)
	preyTracker:setParent(arg_40_0)
	preyTracker:open()

	if arg_40_2 then
		preyTracker:setHeight(arg_40_1)
		preyTracker:minimize()
	else
		preyTracker:maximize()
		preyTracker:setHeight(arg_40_1)
	end

	return preyTracker
end

function isThirdSlotLocked()
	local var_41_0 = preyWindow.slot3.lockType

	if var_41_0 == nil then
		return true
	end

	if var_41_0 ~= nil and var_41_0 >= 0 then
		return false
	end

	return true
end

function updatePreyWidget(arg_42_0, arg_42_1)
	local var_42_0 = preyTracker.contentsPanel["slot" .. arg_42_0 + 1]

	if arg_42_1 == var_0_30 then
		var_42_0:setVisible(false)

		return
	end

	local var_42_1 = preyWindow["slot" .. arg_42_0 + 1]

	if arg_42_0 == 2 then
		var_42_0:setVisible(true)
	end

	if arg_42_1 == var_0_32 then
		local var_42_2 = var_42_1.active.creatureAndBonus

		var_42_0.creature:setOutfit(var_42_2.creature:getOutfit())
		var_42_0.creatureName:setText(short_text(var_42_1.title:getText(), 12))
		var_42_0.time:setPercent(var_42_2.timeLeft:getPercent())
		var_42_0.preyType:setImageSource(getSmallIconPath(var_42_1.bonusType))
		var_42_0.preyAutoExtend:setImageSource(getExtendIcon(var_42_1.lockType))
		var_42_0.creature:show()
		var_42_0.noCreature:hide()

		local var_42_3 = var_42_1.title:getText()
		local var_42_4 = timeleftTranslation(var_42_1.timeLeft)
		local var_42_5 = bonusTypeTranslate(var_42_1.bonusType)
		local var_42_6 = var_42_1.lockType == 0 and "false" or "true"
		local var_42_7 = bonusTypeTranslateText(var_42_1.bonusType, var_42_1.bonusValue)
		local var_42_8 = ""

		for iter_42_0 = 1, 10 do
			if iter_42_0 <= var_42_1.bonusGrade then
				var_42_8 = var_42_8 .. "^"
			else
				var_42_8 = var_42_8 .. ";"
			end
		end

		local var_42_9 = "Creature: %s\nDuration: %s\nValue: %s\nType: %s\nAutomatic Extend Prey: %s\n%s\n\nClick in this window to open the prey dialog."

		var_42_0:setTooltip(tr(var_42_9, var_42_3, var_42_4, var_42_8, var_42_5, var_42_6, var_42_7))

		function var_42_0.onClick()
			show()
		end
	else
		var_42_0.creature:hide()
		var_42_0.noCreature:show()
		var_42_0.creatureName:setText("Inactive")
		var_42_0.time:setPercent(0)
		var_42_0.preyAutoExtend:setImageSource(getExtendIcon(var_42_1.lockType))
		var_42_0.preyType:setImageSource(getSmallIconPath(var_42_1.bonusType))
		var_42_0:setTooltip("Inactive Prey. \n\nUse the prey dialog to activate it. You can open the prey dialog by cliking in this window.")

		function var_42_0.onClick()
			show()
		end
	end
end

function onRerollButtonAction(arg_45_0, arg_45_1)
	if var_0_14 then
		return
	end

	g_client.setInputLockWidget(nil)
	preyWindow:hide()

	local function var_45_0()
		g_game.preyAction(arg_45_0, var_0_25, 0)
		var_0_14:destroy()

		var_0_14 = nil

		preyWindow:show(true)
		preyWindow:raise()
		preyWindow:focus()
		g_client.setInputLockWidget(preyWindow)
	end

	local function var_45_1()
		var_0_14:destroy()

		var_0_14 = nil

		preyWindow:show(true)
		preyWindow:raise()
		preyWindow:focus()
		g_client.setInputLockWidget(preyWindow)
	end

	local var_45_2 = "Are you sure you want to use the Free List Reroll?"

	if not arg_45_1 then
		var_45_2 = tr("Do you want to spend %s gold for a List Reroll?\nYou currently have %s gold available for the purchase.", comma_value(var_0_18), (comma_value(var_0_16 + var_0_17)))
	end

	var_0_14 = displayGeneralBox(tr("Confirm of Using List Reroll"), var_45_2, {
		{
			text = tr("Yes"),
			callback = var_45_0
		},
		{
			text = tr("No"),
			callback = var_45_1
		}
	}, var_45_0, var_45_1)
end

function onConfirmUsingWildcard(arg_48_0, arg_48_1, arg_48_2)
	if var_0_14 then
		return
	end

	g_client.setInputLockWidget(nil)
	preyWindow:hide()

	local function var_48_0()
		g_game.preyAction(arg_48_0, arg_48_2, 0)
		var_0_14:destroy()

		var_0_14 = nil

		preyWindow:show(true)
		preyWindow:raise()
		preyWindow:focus()
		g_client.setInputLockWidget(preyWindow)
	end

	local function var_48_1()
		var_0_14:destroy()

		var_0_14 = nil

		preyWindow:show(true)
		preyWindow:raise()
		preyWindow:focus()
		g_client.setInputLockWidget(preyWindow)
	end

	local var_48_2 = tr("Are you sure you want to use %s of your remaining %s Prey Wildcards?", arg_48_1, var_0_19)

	var_0_14 = displayGeneralBox(tr("Confirmation of Using Prey Wildcards"), var_48_2, {
		{
			text = tr("Yes"),
			callback = var_48_0
		},
		{
			text = tr("No"),
			callback = var_48_1
		}
	}, var_48_0, var_48_1)
end

function onEnableAutoReroll(arg_51_0)
	if var_0_14 then
		return
	end

	g_client.setInputLockWidget(nil)
	preyWindow:hide()

	local function var_51_0()
		g_game.preyAction(arg_51_0, var_0_29, 1)
		var_0_14:destroy()

		var_0_14 = nil

		preyWindow:show(true)
		preyWindow:raise()
		preyWindow:focus()
		g_client.setInputLockWidget(preyWindow)
	end

	local function var_51_1()
		var_0_14:destroy()

		var_0_14 = nil

		preyWindow:show(true)
		preyWindow:raise()
		preyWindow:focus()
		g_client.setInputLockWidget(preyWindow)
	end

	local var_51_2 = tr("Do you want to enable the Automatic Bonus Reroll?\nEach time the Automatic Bonus Reroll is triggered, 1 of your Prey Wildcards will be consumed.")

	var_0_14 = displayGeneralBox(tr("Confirmation of Using Prey Wildcards"), var_51_2, {
		{
			text = tr("Yes"),
			callback = var_51_0
		},
		{
			text = tr("No"),
			callback = var_51_1
		}
	}, var_51_0, var_51_1)
end

function onEnableLockPrey(arg_54_0)
	if var_0_14 then
		return
	end

	g_client.setInputLockWidget(nil)
	preyWindow:hide()

	local function var_54_0()
		g_game.preyAction(arg_54_0, var_0_29, 2)
		var_0_14:destroy()

		var_0_14 = nil

		preyWindow:show(true)
		preyWindow:raise()
		preyWindow:focus()
		g_client.setInputLockWidget(preyWindow)
	end

	local function var_54_1()
		var_0_14:destroy()

		var_0_14 = nil

		preyWindow:show(true)
		preyWindow:raise()
		preyWindow:focus()
		g_client.setInputLockWidget(preyWindow)
	end

	local var_54_2 = tr("Do you want to enable the Lock Prey?\nEach time the Lock Prey is triggered, 5 of your Prey Wildcards will be consumed.")

	var_0_14 = displayGeneralBox(tr("Confirmation of Using Prey Wildcards"), var_54_2, {
		{
			text = tr("Yes"),
			callback = var_54_0
		},
		{
			text = tr("No"),
			callback = var_54_1
		}
	}, var_54_0, var_54_1)
end

function onPreyActive(arg_57_0, arg_57_1, arg_57_2, arg_57_3, arg_57_4, arg_57_5, arg_57_6, arg_57_7, arg_57_8)
	local var_57_0 = preyWindow["slot" .. arg_57_0 + 1]

	if not var_57_0 then
		return
	end

	local var_57_1 = arg_57_6 / 7200 * 100

	var_57_0.inactive:hide()
	var_57_0.locked:hide()
	var_57_0.wildcard:hide()
	var_57_0.select:hide()
	var_57_0.active:show()
	var_57_0.title:setText(capitalFormatStr(arg_57_1))

	local var_57_2 = var_57_0.active.creatureAndBonus

	var_57_2.creature:setOutfit(arg_57_2)
	setTimeUntilFreeReroll(arg_57_0, arg_57_7)
	var_57_2.bonus.icon:setImageSource(getBigIconPath(arg_57_3))

	function var_57_2.bonus.icon.onHoverChange(arg_58_0, arg_58_1)
		onHover(arg_57_0)
	end

	setBonusGradeStars(arg_57_0, arg_57_5)
	var_57_2.timeLeft:setPercent(var_57_1)
	var_57_2.textLabel:setText(timeleftTranslation(arg_57_6))

	function var_57_0.active.buttonsPanel.reroll.button.rerollButton.onClick()
		if not var_57_0.active.buttonsPanel.reroll.button.rerollButton:isOn() then
			return
		end

		onRerollButtonAction(arg_57_0, arg_57_7 <= 0)
	end

	var_57_0.bonusType = arg_57_3
	var_57_0.bonusValue = arg_57_4
	var_57_0.bonusGrade = arg_57_5
	var_57_0.lockType = arg_57_8
	var_57_0.timeLeft = arg_57_6

	setUnsupportedSettings()
	updatePreyWidget(arg_57_0, var_0_32)
end

function onPreySelection(arg_60_0, arg_60_1, arg_60_2, arg_60_3, arg_60_4, arg_60_5, arg_60_6, arg_60_7)
	local var_60_0 = preyWindow["slot" .. arg_60_0 + 1]

	if not var_60_0 then
		return
	end

	var_60_0.active:hide()
	var_60_0.locked:hide()
	var_60_0.wildcard:hide()
	var_60_0.inactive:hide()
	var_60_0.select:show()
	var_60_0.title:setText(tr("Select your prey creature"))

	local var_60_1 = var_60_0.select.list

	var_60_1:destroyChildren()
	var_60_0.select.buttonsPanel.choose.button.choosePreyButton:setOn(false)
	var_60_0.select.buttonsPanel.choose.button.choosePreyButton:setActionId(arg_60_0 + 1)

	for iter_60_0, iter_60_1 in ipairs(arg_60_4) do
		local var_60_2 = g_ui.createWidget("PreyCreatureBox", var_60_1)

		function var_60_2.onHoverChange()
			onSpecialHover("selectionList", arg_60_1, arg_60_2)
		end

		iter_60_1 = capitalFormatStr(iter_60_1)

		var_60_2.creature:setTooltip(iter_60_1)
		var_60_2.creature:setOutfit(arg_60_5[iter_60_0])

		if iter_60_0 == 1 then
			onItemBoxChecked(var_60_2, nil, arg_60_0 + 1)
		end
	end

	function var_60_1.onChildFocusChange(arg_62_0, arg_62_1, arg_62_2)
		arg_62_2 = arg_62_2 or arg_62_0:getFirstChild()

		onItemBoxChecked(arg_62_1, arg_62_2, arg_60_0 + 1)
	end

	function var_60_0.select.buttonsPanel.choose.button.choosePreyButton.onClick()
		if not var_60_0.select.buttonsPanel.choose.button.choosePreyButton:isOn() then
			return true
		end

		g_game.preyAction(arg_60_0, var_0_27, var_60_1:getChildIndex(var_60_1:getFocusedChild()) - 1)
	end

	function var_60_0.select.buttonsPanel.reroll.button.rerollButton.onClick()
		if not var_60_0.select.buttonsPanel.reroll.button.rerollButton:isOn() then
			return
		end

		onRerollButtonAction(arg_60_0, arg_60_6 <= 0)
	end

	var_60_0.lockType = arg_60_7
	var_60_0.bonusType = arg_60_1
	var_60_0.bonusValue = arg_60_2

	setTimeUntilFreeReroll(arg_60_0, arg_60_6)
	setUnsupportedSettings()
	updatePreyWidget(arg_60_0, var_0_33)
end

function updateSearchWildcard(arg_65_0)
	arg_65_0.wildcard.monsterList:focusChild(nil)

	if var_0_38 == "" then
		updateWildCardWindow()

		return
	end

	local var_65_0 = tonumber(arg_65_0:getId():match("%d+")) - 1

	var_0_10[var_65_0] = {}

	for iter_65_0, iter_65_1 in pairs(var_0_9[var_65_0]) do
		local var_65_1 = var_0_1[iter_65_1]
		local var_65_2 = string.searchEscape(var_0_38:lower())

		if string.find(var_65_1[1]:lower(), var_65_2) then
			table.insert(var_0_10[var_65_0], iter_65_1)
		end
	end

	for iter_65_2, iter_65_3 in ipairs(var_0_8[var_65_0]) do
		if iter_65_2 > #var_0_10[var_65_0] then
			iter_65_3:setBackgroundColor("alpha")
			iter_65_3:setText("")
			iter_65_3.icon:setVisible(false)
			iter_65_3:setFocusable(false)
		else
			local var_65_3 = var_0_10[var_65_0][iter_65_2]
			local var_65_4 = iter_65_2 % 2 == 0 and "#484848" or "#414141"

			iter_65_3:setFocusable(true)
			iter_65_3:setBackgroundColor(var_65_4)

			iter_65_3.background = var_65_4

			iter_65_3:setId(var_65_3)
			iter_65_3:setColor("#c0c0c0")

			local var_65_5 = var_0_1[var_65_3]

			if var_65_5 then
				iter_65_3:setText(string.capitalize(var_65_5[1]))
			end

			iter_65_3.icon:setVisible(false)
			iter_65_3:setTextOffset("0 0")
		end
	end

	local var_65_6 = arg_65_0.wildcard:recursiveGetChildById("monsterListScrollBar")

	var_65_6:setMinimum(var_0_3[var_65_0])
	var_65_6:setMaximum(#var_0_10[var_65_0])

	function var_65_6.onValueChange(arg_66_0, arg_66_1, arg_66_2)
		onSearchValueChange(arg_66_0, arg_66_1, arg_66_2, var_65_0)
	end
end

function onSearchValueChange(arg_67_0, arg_67_1, arg_67_2, arg_67_3)
	local var_67_0 = preyWindow["slot" .. arg_67_3 + 1]

	if not var_67_0 then
		return
	end

	local var_67_1 = math.max(var_0_3[arg_67_3], arg_67_1)

	if var_67_1 + var_0_6[arg_67_3] - 1 > #var_0_10[arg_67_3] then
		var_67_1 = #var_0_10[arg_67_3] - var_0_6[arg_67_3] + 1
	end

	for iter_67_0, iter_67_1 in ipairs(var_0_8[arg_67_3]) do
		local var_67_2 = arg_67_1 > 0 and var_67_1 + iter_67_0 - 1 or var_67_1 + iter_67_0
		local var_67_3 = var_0_10[arg_67_3][var_67_2]
		local var_67_4 = var_67_2 % 2 == 0 and "#484848" or "#414141"

		iter_67_1:setBackgroundColor(var_67_4)

		iter_67_1.background = var_67_4

		iter_67_1:setId(var_67_3)
		iter_67_1:setColor("#c0c0c0")

		local var_67_5 = var_0_1[var_67_3]

		if not var_67_5 then
			-- block empty
		else
			if var_67_5 then
				iter_67_1:setText(string.capitalize(var_67_5[1]))
			end

			if var_0_12[arg_67_3] == var_67_3 then
				var_67_0.wildcard.monsterList:focusChild(iter_67_1)
				iter_67_1:setBackgroundColor("#585858")
				iter_67_1:setColor("#f4f4f4")

				var_0_11[arg_67_3] = iter_67_1
			end

			iter_67_1.icon:setVisible(false)
			iter_67_1:setTextOffset("0 0")
		end
	end
end

local function var_0_40(arg_68_0, arg_68_1, arg_68_2, arg_68_3)
	local var_68_0 = preyWindow["slot" .. arg_68_3 + 1]

	if not var_68_0 then
		return
	end

	local var_68_1 = math.max(var_0_3[arg_68_3], arg_68_1)

	if var_68_1 + var_0_6[arg_68_3] - 1 > var_0_4[arg_68_3] then
		var_68_1 = var_0_4[arg_68_3] - var_0_6[arg_68_3] + 1
	end

	for iter_68_0, iter_68_1 in ipairs(var_0_8[arg_68_3]) do
		local var_68_2 = arg_68_1 > 0 and var_68_1 + iter_68_0 - 1 or var_68_1 + iter_68_0
		local var_68_3 = var_0_9[arg_68_3][var_68_2]
		local var_68_4 = var_68_2 % 2 == 0 and "#484848" or "#414141"

		iter_68_1:setBackgroundColor(var_68_4)

		iter_68_1.background = var_68_4

		iter_68_1:setId(var_68_3)
		iter_68_1:setColor("#c0c0c0")

		local var_68_5 = var_0_1[var_68_3]

		if var_68_5 then
			iter_68_1:setText(string.capitalize(var_68_5[1]))
		end

		if var_0_12[arg_68_3] == var_68_3 then
			var_68_0.wildcard.monsterList:focusChild(iter_68_1)
			iter_68_1:setBackgroundColor("#585858")
			iter_68_1:setColor("#f4f4f4")

			var_0_11[arg_68_3] = iter_68_1
		end

		iter_68_1.icon:setVisible(false)
		iter_68_1:setTextOffset("0 0")
	end
end

function updateWildCardWindow()
	for iter_69_0 = 0, 2 do
		local var_69_0 = preyWindow["slot" .. iter_69_0 + 1]

		if not var_69_0 or not var_69_0.wildcard:isVisible() then
			-- block empty
		else
			table.sort(var_0_9[iter_69_0], function(arg_70_0, arg_70_1)
				local var_70_0 = var_0_1[arg_70_0]
				local var_70_1 = var_0_1[arg_70_1]

				return var_70_0[1] < var_70_1[1]
			end)

			var_0_8[iter_69_0] = {}

			var_69_0.wildcard.monsterList:destroyChildren()

			local var_69_1 = 0

			for iter_69_1 = 1, var_0_7[iter_69_0] do
				local var_69_2 = var_0_9[iter_69_0][iter_69_1]

				if var_69_2 == nil then
					break
				end

				local var_69_3 = g_ui.createWidget("WildcardLabel", var_69_0.wildcard.monsterList)

				var_69_3:setId(var_69_2)
				var_69_3:setActionId(iter_69_0 + 1)
				var_69_3:setTextAlign(AlignLeft)

				var_69_1 = var_69_1 + 1

				local var_69_4 = var_69_1 % 2 == 0 and "#484848" or "#414141"

				var_69_3:setBackgroundColor(var_69_4)

				var_69_3.background = var_69_4

				local var_69_5 = var_0_1[var_69_2]

				if var_69_5 then
					var_69_3:setText(string.capitalize(var_69_5[1]))
				end

				var_69_3:setTextOffset("0 0")

				function var_69_3.onHoverChange(arg_71_0, arg_71_1)
					onSpecialHover("selectionList", bonusType, bonusValue)
				end

				table.insert(var_0_8[iter_69_0], var_69_3)
			end

			var_69_0.wildcard:recursiveGetChildById("monsterListScrollBar"):setValue(0)

			var_0_6[iter_69_0] = math.floor(var_69_0.wildcard.monsterList:getHeight() / var_0_5[iter_69_0])

			local var_69_6 = var_69_0.wildcard:recursiveGetChildById("monsterListScrollBar")

			var_69_6:setMinimum(var_0_3[iter_69_0])
			var_69_6:setMaximum(var_0_4[iter_69_0])

			function var_69_6.onValueChange(arg_72_0, arg_72_1, arg_72_2)
				var_0_40(arg_72_0, arg_72_1, arg_72_2, iter_69_0)
			end
		end
	end
end

function onPreyWildcard(arg_73_0, arg_73_1, arg_73_2, arg_73_3, arg_73_4, arg_73_5, arg_73_6)
	local var_73_0 = preyWindow["slot" .. arg_73_0 + 1]

	if not var_73_0 then
		return
	end

	var_0_3[arg_73_0] = 0
	var_0_4[arg_73_0] = #arg_73_1
	var_0_9[arg_73_0] = arg_73_1
	var_0_10[arg_73_0] = {}
	var_0_5[arg_73_0] = var_0_35
	var_0_6[arg_73_0] = 0
	var_0_7[arg_73_0] = var_0_36
	var_0_8[arg_73_0] = {}

	var_73_0.title:setText("Select your prey creature")
	var_73_0.inactive:hide()
	var_73_0.active:hide()
	var_73_0.locked:hide()
	var_73_0.select:hide()
	var_73_0.wildcard:show()
	var_73_0.wildcard.monsterList:focusChild(nil)
	var_73_0.wildcard.monsterList:destroyChildren()

	local var_73_1 = 0

	for iter_73_0 = 1, var_0_7[arg_73_0] do
		g_ui.createWidget("WildcardLabel", var_73_0.wildcard.monsterList)
		table.insert(var_0_8[arg_73_0], monster)
	end

	var_0_6[arg_73_0] = math.floor(var_73_0.wildcard.monsterList:getHeight() / var_0_5[arg_73_0])

	local var_73_2 = var_73_0.wildcard:recursiveGetChildById("monsterListScrollBar")

	var_73_2:setMinimum(var_0_3[arg_73_0])
	var_73_2:setMaximum(var_0_4[arg_73_0])

	function var_73_2.onValueChange(arg_74_0, arg_74_1, arg_74_2)
		var_0_40(arg_74_0, arg_74_1, arg_74_2, arg_73_0)
	end

	var_73_0.wildcard:recursiveGetChildById("searchText"):clearText(true)

	function var_73_0.wildcard.monsterList.onChildFocusChange(arg_75_0, arg_75_1, arg_75_2)
		onWildcardChange(var_73_0, arg_75_1, arg_75_2, arg_73_0)
	end

	function var_73_0.wildcard.panel.onHoverChange()
		onSpecialHover("selectionList", arg_73_4, arg_73_5)
	end

	monsterList = var_73_0.wildcard.monsterList

	var_73_0.wildcard.choose.button.choosePreyButton:setActionId(arg_73_0 + 1)

	function var_73_0.wildcard.choose.button.choosePreyButton.onClick()
		return g_game.preyAction(arg_73_0, 4, var_0_12[arg_73_0])
	end

	var_73_0.lockType = arg_73_3
	var_73_0.bonusValue = arg_73_5
	var_73_0.bonusType = arg_73_4

	setUnsupportedSettings()
	updatePreyWidget(arg_73_0, var_0_34)
	updateWildCardWindow()
end

function onPreyLocked(arg_78_0)
	local var_78_0 = preyWindow["slot" .. arg_78_0 + 1]

	if not var_78_0 then
		return
	end

	var_78_0.title:setText("Locked")
	var_78_0.inactive:hide()
	var_78_0.active:hide()
	var_78_0.select:hide()
	var_78_0.locked:show()
	setUnsupportedSettings()
	updatePreyWidget(arg_78_0, var_0_30)
end

function onPreyInactive(arg_79_0, arg_79_1, arg_79_2)
	local var_79_0 = preyWindow["slot" .. arg_79_0 + 1]

	if not var_79_0 then
		return
	end

	var_79_0.title:setText("Inactive")
	setTimeUntilFreeReroll(arg_79_0, arg_79_1)
	var_79_0.active:hide()
	var_79_0.locked:hide()
	var_79_0.wildcard:hide()
	var_79_0.select:hide()
	var_79_0.inactive:show()

	function var_79_0.inactive.buttonsPanel.reroll.button.rerollButton.onClick()
		if not var_79_0.inactive.buttonsPanel.reroll.button.rerollButton:isOn() then
			return
		end

		onRerollButtonAction(arg_79_0, arg_79_1 <= 0)
	end

	setUnsupportedSettings()

	var_79_0.lockType = arg_79_2

	updatePreyWidget(arg_79_0, var_0_31)
end

function storeRedirect(arg_81_0)
	g_client.setInputLockWidget(nil)
	preyWindow:hide()
	g_game.openStore()
	g_game.requestStoreOffers(3, "", arg_81_0)
end

function focusPrevWildcardLabel(arg_82_0)
	local var_82_0 = arg_82_0:getFocusedChild()

	if not var_82_0 then
		return
	end

	local var_82_1 = arg_82_0:getChildIndex(var_82_0)

	if var_82_1 > 1 then
		arg_82_0:focusPreviousChild(KeyboardFocusReason)
	else
		local var_82_2 = arg_82_0:getParent():recursiveGetChildById("monsterListScrollBar")

		var_82_2:setValue(var_82_2:getValue() - 1)

		if var_82_1 == 1 then
			arg_82_0:focusPreviousChild(KeyboardFocusReason)
		end
	end
end

function focusNextWildcardLabel(arg_83_0)
	local var_83_0 = arg_83_0:getFocusedChild()
	local var_83_1 = arg_83_0:getChildIndex(var_83_0)
	local var_83_2 = arg_83_0:getChildCount()

	if var_83_1 < var_83_2 then
		arg_83_0:focusNextChild(KeyboardFocusReason)
	else
		local var_83_3 = arg_83_0:getParent():recursiveGetChildById("monsterListScrollBar")

		var_83_3:setValue(var_83_3:getValue() + 1)

		if var_83_1 == var_83_2 then
			arg_83_0:focusNextChild(KeyboardFocusReason)
		end
	end
end

function updateRerollTime()
	if not g_game.isOnline() or not preyWindow:isVisible() then
		removeEvent(var_0_13)

		var_0_13 = nil

		return
	end

	for iter_84_0, iter_84_1 in pairs(var_0_0) do
		local var_84_0 = iter_84_1.startTime
		local var_84_1 = os.time() - var_84_0
		local var_84_2 = math.round(var_84_1 / 60)

		if var_84_2 > 0 then
			setTimeUntilFreeReroll(iter_84_0, math.max(0, iter_84_1.minutesLeft - var_84_2))
		end
	end
end

function updateTrackerHeight(arg_85_0)
	if not preyTracker then
		return
	end

	local var_85_0 = 200
	local var_85_1 = isThirdSlotLocked()

	if var_85_1 and not arg_85_0 then
		var_85_0 = 280
	elseif var_85_1 and arg_85_0 then
		var_85_0 = 340
	elseif not var_85_1 and not arg_85_0 then
		var_85_0 = 305
	elseif not var_85_1 and arg_85_0 then
		var_85_0 = 365
	end

	preyTracker:setContentMaximumHeight(var_85_0)
end
