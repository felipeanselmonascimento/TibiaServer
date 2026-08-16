buttonsWindow = nil
battleButton = nil
skillsbutton = nil
vipButton = nil
rewardWall = nil
highscore = nil
battlePassButton = nil
isHiddenMenuActive = false
currentOpenWidget = nil

local var_0_0
local var_0_1
local var_0_2 = {
	"weaponProficiency",
	"taskBoard"
}
local var_0_3 = {
	"skillsButton",
	"battleButton",
	"partyList",
	"vipButton",
	"spellList",
	"wheel",
	"questLog",
	"questTracker",
	"unjustPoints",
	"preyDialog",
	"preyWindow",
	"rewardWall",
	"analytics",
	"compendium",
	"cyclopedia",
	"bosstiaryDialog",
	"bossSlots",
	"bosstiaryTracker",
	"bestiary",
	"imbueTracker",
	"exaltationForge",
	"socialDialog",
	"lenshelpFunction",
	"highscore",
	"helper",
	"weaponProficiency",
	"manageShortcuts",
	"taskBoard"
}
local var_0_4 = {
	"skillsWidget",
	"battleListWidget",
	"vipWidget",
	"questTrackerWidget",
	"unjustifiedPoinsWidget",
	"imbuementTrackerWidget",
	"partyWidget",
	"bosstiaryTrackerWidget",
	"bestiaryTrackerWidget",
	"preyWidget",
	"analyticsSelectorWidget",
	"spellListWidget",
	"lenshelpFunction",
	"helperDialog"
}

function getControlButtonTooltip(arg_1_0)
	local var_1_0 = ControlButtonTooltips[arg_1_0]

	if not var_1_0 then
		return "%s Unkown"
	end

	return var_1_0
end

function init()
	buttonsWindow = g_ui.loadUI("sidebuttons", m_interface.getRightPanel())

	local var_2_0 = Options.getActiveWidgets()
	local var_2_1 = Options.getInactiveWidgets()
	local var_2_2 = buttonsWindow:recursiveGetChildById("buttons")
	local var_2_3 = buttonsWindow:recursiveGetChildById("storeBorder")

	battlePassButton = buttonsWindow:recursiveGetChildById("battlepassButton")
	var_0_0 = buttonsWindow:recursiveGetChildById("bPassSlot")

	function var_0_0.onClick()
		local var_3_0 = g_game.getLocalPlayer()

		if not var_3_0 then
			return
		end

		local var_3_1 = var_3_0:getInventoryItem(InventorySlotBattlePass)

		if var_3_1 then
			g_game.use(var_3_1)
		end
	end

	local var_2_4 = buttonsWindow:recursiveGetChildById("t_button")

	if var_2_4 then
		var_2_4:setVisible(false)
		var_2_4:setEnabled(false)
	end

	var_2_3:setImageShader("text_staff")
	connect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onBestiaryHighlight = onBestiaryHighlight,
		onBosstiaryHighlight = onBosstiaryHighlight,
		onResourceBalance = onResourceBalance,
		onOpenRewardWall = onOpenRewardWall,
		onProficiencyHighlight = onProficiencyHighlight
	})
	connect(Container, {
		onOpen = onBattlePassContainerOpen,
		onClose = onBattlePassContainerClose
	})
end

function setButtonVisible(arg_4_0, arg_4_1)
	local var_4_0 = getButtonById(arg_4_0)

	if var_4_0 then
		var_4_0.button:setChecked(arg_4_1)
	end
end

function isButtonVisible(arg_5_0)
	local var_5_0 = getButtonById(arg_5_0)

	return var_5_0 and var_5_0.button:isChecked() or false
end

function getButtonById(arg_6_0)
	if not buttonsWindow then
		return nil
	end

	local var_6_0 = buttonsWindow:recursiveGetChildById("buttons")

	return var_6_0 and var_6_0:recursiveGetChildById(arg_6_0)
end

function updateSideButtons()
	local var_7_0 = Options.getActiveWidgets()
	local var_7_1 = Options.getInactiveWidgets()
	local var_7_2 = buttonsWindow:recursiveGetChildById("buttons")

	for iter_7_0, iter_7_1 in pairs(var_0_2) do
		if not table.find(var_7_0, iter_7_1) and not table.find(var_7_1, iter_7_1) then
			table.insert(var_7_0, iter_7_1)
		end
	end

	var_7_2:destroyChildren()

	for iter_7_2, iter_7_3 in pairs(var_7_0) do
		local var_7_3 = g_ui.createWidget("UISideButton", var_7_2)

		var_7_3.button:setImageSource(tr("/images/topbuttons/%s.png", iter_7_3))
		var_7_3:setId(iter_7_3)

		function var_7_3.button.onClick()
			handleButtonClick(var_7_3.button)
		end

		var_7_3.button:setTooltip(tr(getControlButtonTooltip(iter_7_3), "Open"))
	end

	local var_7_4 = battlePassButton:isVisible() and 80 or 52
	local var_7_5 = math.ceil(var_7_2:getChildCount() / 5)
	local var_7_6 = math.min(6, var_7_5)

	buttonsWindow:setHeight(var_7_4 + (var_7_6 - 1) * 22)
end

function terminate()
	buttonsWindow:destroy()
	disconnect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onBestiaryHighlight = onBestiaryHighlight,
		onBosstiaryHighlight = onBosstiaryHighlight,
		onResourceBalance = onResourceBalance,
		onOpenRewardWall = onOpenRewardWall,
		onProficiencyHighlight = onProficiencyHighlight
	})
	disconnect(Container, {
		onOpen = onBattlePassContainerOpen,
		onClose = onBattlePassContainerClose
	})
end

function offline()
	currentOpenWidget = nil
	var_0_1 = nil

	if var_0_0 then
		var_0_0:setOn(false)
	end
end

function onBattlePassContainerOpen(arg_11_0)
	if not var_0_0 then
		return
	end

	if arg_11_0:getName():lower():find("battle pass") then
		var_0_1 = arg_11_0:getId()

		var_0_0:setOn(true)
	end
end

function onBattlePassContainerClose(arg_12_0)
	if not var_0_0 then
		return
	end

	if var_0_1 and arg_12_0:getId() == var_0_1 then
		var_0_1 = nil

		var_0_0:setOn(false)
	end
end

function online()
	m_interface.addToPanels(buttonsWindow)
	clearHighlight()
	updateSideButtons()
end

function clearHighlight()
	local var_14_0 = {
		"cyclopediaDialog",
		"bosstiaryDialog",
		"skillWheelDialog",
		"exaltationForgeDialog"
	}

	for iter_14_0, iter_14_1 in pairs(var_14_0) do
		local var_14_1 = getButtonById(iter_14_1)

		if var_14_1 then
			var_14_1.button:setActionId(0)
			var_14_1.highlight:setVisible(false)
			var_14_1.brightButton:setVisible(false)
		end
	end
end

function onBestiaryHighlight(arg_15_0)
	local var_15_0 = getButtonById("cyclopediaDialog")

	if var_15_0 then
		var_15_0.button:setActionId(arg_15_0)
		var_15_0.highlight:setVisible(true)
		var_15_0.brightButton:setVisible(true)
	end
end

function onBosstiaryHighlight(arg_16_0)
	local var_16_0 = getButtonById("bosstiaryDialog")

	if var_16_0 then
		var_16_0.button:setActionId(arg_16_0)
		var_16_0.highlight:setVisible(true)
		var_16_0.brightButton:setVisible(true)
	end
end

function onProficiencyHighlight(arg_17_0)
	local var_17_0 = getButtonById("weaponProficiency")

	if var_17_0 then
		var_17_0.highlight:setVisible(arg_17_0)
		var_17_0.brightButton:setVisible(arg_17_0)
	end
end

-- Assinatura do NOSSO parseOpenRewardWall: (bonusShrine, nextRewardTime,
-- dayStreakDay, wasDailyRewardTaken, errorMessage, tokens, timeLeft,
-- dayStreakLevel). O 4o argumento aqui e' "ja coletou" (1) -- no protocolo do
-- RubinOT era um codigo de estado onde 0 e' que significava coletado, entao a
-- regra veio invertida: acendia o botao justamente quando nao havia o que pegar.
function onOpenRewardWall(arg_18_0, arg_18_1, arg_18_2, wasDailyRewardTaken, arg_18_4, arg_18_5, arg_18_6, arg_18_7)
	local var_18_0 = getButtonById("rewardWallDialog")

	if var_18_0 then
		local pending = wasDailyRewardTaken == 0

		var_18_0.highlight:setVisible(pending)
		var_18_0.brightButton:setVisible(pending)
	end
end

function onResourceBalance(arg_19_0, arg_19_1)
	if arg_19_0 == ResourceWheelPoints then
		local var_19_0 = getButtonById("skillWheelDialog")

		if var_19_0 then
			var_19_0.highlight:setVisible(arg_19_1 > 0)
			var_19_0.brightButton:setVisible(arg_19_1 > 0)
		end
	end

	if arg_19_0 == ResourceForgeDust then
		local var_19_1 = getButtonById("exaltationForgeDialog")

		if var_19_1 then
			var_19_1.highlight:setVisible(arg_19_1 == modules.game_forge.ForgeSystem.maxPlayerDust)
			var_19_1.brightButton:setVisible(arg_19_1 == modules.game_forge.ForgeSystem.maxPlayerDust)
		end
	end
end

function handleButtonClick(arg_20_0)
	local var_20_0 = arg_20_0:getParent():getId()

	if isToggleButton(var_20_0) then
		local var_20_1 = arg_20_0:isChecked()

		arg_20_0:setImageClip(torect(var_20_1 and "0 0 20 20" or "0 20 20 20"))
		arg_20_0:setChecked(not var_20_1)
		arg_20_0:setTooltip(tr(getControlButtonTooltip(var_20_0), var_20_1 and "Open" or "Close"))
	else
		arg_20_0:setChecked(true)
		scheduleEvent(function()
			arg_20_0:setChecked(false)
		end, 100)

		if currentOpenWidget then
			forceCloseButton(currentOpenWidget)
		end

		currentOpenWidget = arg_20_0
	end

	executeButtonFunctionality(arg_20_0)
end

function isToggleButton(arg_22_0)
	return table.find(var_0_4, arg_22_0) ~= nil
end

function executeButtonFunctionality(arg_23_0)
	local var_23_0 = arg_23_0:getParent():getId()

	if var_23_0 == "skillsWidget" then
		if arg_23_0:isChecked(true) then
			modules.game_skills:open()
		else
			modules.game_skills:close()
			arg_23_0:setChecked(false)
		end
	elseif var_23_0 == "battleListWidget" then
		if arg_23_0:isChecked(true) then
			modules.game_battle:open()
			arg_23_0:setChecked(true)
		else
			modules.game_battle:close()
			arg_23_0:setChecked(false)
		end
	elseif var_23_0 == "partyWidget" then
		modules.game_party_list.toggle()
	elseif var_23_0 == "vipWidget" then
		if arg_23_0:isChecked(true) then
			modules.game_viplist.toggle()
		else
			modules.game_viplist:close()
			arg_23_0:setChecked(false)
		end
	elseif var_23_0 == "spellListWidget" then
		modules.game_spells.toggle()
	elseif var_23_0 == "skillWheelDialog" then
		modules.game_wheel:toggle()
	elseif var_23_0 == "questDialog" then
		g_game.requestQuestLog()
		modules.game_questlog:toggle()
	elseif var_23_0 == "questTrackerWidget" then
		modules.game_questlog:toggleTracker()
	elseif var_23_0 == "unjustifiedPoinsWidget" then
		modules.game_unjustifiedpoints:toggle()
	elseif var_23_0 == "preyDialog" then
		modules.game_prey.show()
	elseif var_23_0 == "preyWidget" then
		modules.game_prey:toggleTracker()
	elseif var_23_0 == "rewardWallDialog" then
		-- g_game.openDailyReward e' o nome do bind DELES: aqui cai no auto-stub
		-- silencioso do rubinot_compat e o botao nao fazia nada. O nosso pacote
		-- e' o sendOpenRewardWall, que o modulo dispara no show().
		modules.game_dailyreward.toggle()
	elseif var_23_0 == "analyticsSelectorWidget" then
		modules.game_analyser:toggle()
	elseif var_23_0 == "compendiumDialog" then
		modules.game_compendium:show(true)
	elseif var_23_0 == "cyclopediaDialog" then
		local var_23_1 = arg_23_0:getActionId()

		if var_23_1 ~= 0 then
			modules.game_cyclopedia.toggleRedirect("Bestiary", var_23_1)
			arg_23_0:setActionId(0)

			local var_23_2 = arg_23_0:getParent()

			var_23_2.highlight:setVisible(false)
			var_23_2.brightButton:setVisible(false)
		else
			modules.game_cyclopedia:toggle()
		end
	elseif var_23_0 == "bosstiaryDialog" then
		local var_23_3 = arg_23_0:getActionId()

		if var_23_3 ~= 0 then
			modules.game_cyclopedia.toggleRedirect("Bosstiary", var_23_3)
			arg_23_0:setActionId(0)

			local var_23_4 = arg_23_0:getParent()

			var_23_4.highlight:setVisible(false)
			var_23_4.brightButton:setVisible(false)
		else
			modules.game_cyclopedia.Bosstiary.onSideButtonRedirect()
		end
	elseif var_23_0 == "bossslotsDialog" then
		modules.game_cyclopedia.BosstiarySlot.onSideButtonRedirect()
	elseif var_23_0 == "bosstiaryTrackerWidget" then
		modules.game_trackers.toggleBossTracker()
	elseif var_23_0 == "bestiaryTrackerWidget" then
		modules.game_trackers.toggleBestiaryTracker()
	elseif var_23_0 == "imbuementTrackerWidget" then
		modules.game_trackers.toggleImbuementTracker()
	elseif var_23_0 == "exaltationForgeDialog" then
		modules.game_forge:toggle()
	elseif var_23_0 == "friendsDialog" then
		displayErrorBox(tr("For Your Information"), tr("Content Under Development..."))
	elseif var_23_0 == "lenshelpFunction" then
		modules.game_minimap:toggle()

		local var_23_5 = arg_23_0:getParent()

		if arg_23_0:isChecked(true) then
			arg_23_0:setChecked(true)
			var_23_5.highlight:setVisible(false)
			var_23_5.brightButton:setVisible(true)
		else
			arg_23_0:setChecked(false)
			var_23_5.highlight:setVisible(true)
		end
	elseif var_23_0 == "highscoresDialog" then
		modules.game_highscores:show(true)
	elseif var_23_0 == "helperDialog" then
		if arg_23_0:isChecked(true) then
			modules.game_helper:showTerms()
		elseif modules.game_helper.hide then
			modules.game_helper:hide()
		end
	elseif var_23_0 == "weaponProficiency" then
		modules.game_proficiency.requestOpenWindow()
	elseif var_23_0 == "manageShortcuts" then
		m_settings.toggleShortcuts()
	elseif var_23_0 == "taskBoard" then
		-- o bind deles (sendTaskBoardRequestBounty) e' C++; o nosso Task Board
		-- e' o mod game_taskboard (opcode 115)
		if modules.game_taskboard then
			modules.game_taskboard.TaskBoard.toggle()
		end

		local var_23_6 = getButtonById(var_23_0)

		if var_23_6 then
			var_23_6.highlight:setVisible(false)
			var_23_6.brightButton:setVisible(false)
		end
	end
end

function forceCloseButton(arg_24_0)
	if not arg_24_0 then
		currentOpenWidget = nil

		return
	end

	if not arg_24_0:getParent() then
		currentOpenWidget = nil

		return
	end

	local var_24_0 = arg_24_0:getParent():getId()

	pcall(function()
		if var_24_0 == "spellListWidget" then
			modules.game_spells.hide()
		elseif var_24_0 == "skillWheelDialog" then
			modules.game_wheel:hide()
		elseif var_24_0 == "questDialog" then
			modules.game_questlog:hide()
		elseif var_24_0 == "preyDialog" then
			modules.game_prey:hide()
		elseif var_24_0 == "rewardWallDialog" then
			modules.game_dailyreward:closeDaily()
		elseif var_24_0 == "compendiumDialog" then
			modules.game_compendium:hide()
		elseif var_24_0 == "cyclopediaDialog" then
			modules.game_cyclopedia:hide()
		elseif var_24_0 == "bosstiaryDialog" then
			modules.game_cyclopedia:hide()
		elseif var_24_0 == "bossslotsDialog" then
			modules.game_cyclopedia:hide()
		elseif var_24_0 == "exaltationForgeDialog" then
			modules.game_forge:hide()
		elseif var_24_0 == "friendsDialog" then
			-- block empty
		elseif var_24_0 == "lenshelpFunction" then
			modules.game_minimap:toggle()
		elseif var_24_0 == "highscoresDialog" then
			modules.game_highscores:hide()
		elseif var_24_0 == "helperDialog" then
			if modules.game_helper.hide then
				modules.game_helper:hide()
			end
		elseif var_24_0 == "manageShortcuts" then
			m_settings:hide()
		elseif var_24_0 == "taskBoard" then
			-- block empty
		end
	end)

	currentOpenWidget = nil
end

function toggleMainButtons()
	isHiddenMenuActive = not isHiddenMenuActive

	if not buttonsWindow then
		return
	end

	buttonsWindow.minimized = isHiddenMenuActive

	local var_26_0 = buttonsWindow:recursiveGetChildById("buttons")
	local var_26_1 = buttonsWindow:recursiveGetChildById("options")
	local var_26_2 = buttonsWindow:recursiveGetChildById("logout")
	local var_26_3 = buttonsWindow:recursiveGetChildById("sep")
	local var_26_4 = buttonsWindow:recursiveGetChildById("hiddenMenu")

	var_26_0:setVisible(not isHiddenMenuActive)
	var_26_1:setVisible(not isHiddenMenuActive)
	var_26_2:setVisible(not isHiddenMenuActive)
	var_26_3:setVisible(not isHiddenMenuActive)

	if isHiddenMenuActive then
		buttonsWindow:setHeight(27)
		var_26_4:setImageSource("/images/ui/hidden-menu-up")
	else
		updateSideButtons()
		var_26_4:setImageSource("/images/ui/hidden-menu-down")
	end
end

function move(arg_27_0, arg_27_1, arg_27_2)
	buttonsWindow:setParent(arg_27_0)
	buttonsWindow:open()

	if arg_27_2 then
		toggleMainButtons()
	end

	return buttonsWindow
end
