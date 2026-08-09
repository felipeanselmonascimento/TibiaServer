dailyRewardWindow = nil
confirmRewardWindow = nil
selectRewardWindow = nil

local var_0_0
local var_0_1
local var_0_2 = 0
local var_0_3 = 0
local var_0_4 = 0
local var_0_5
local var_0_6

function init()
	dailyRewardWindow = g_ui.displayUI("dailyreward")

	dailyRewardWindow:hide()
	g_ui.importStyle("selectreward")
	connect(g_game, {
		onGameEnd = offline,
		onDailyReward = onDailyReward,
		onOpenRewardWall = onOpenRewardWall,
		onDailyRewardHistory = onDailyRewardHistory,
		onResourceBalance = onResourceBalance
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
		onDailyRewardHistory = onDailyRewardHistory,
		onResourceBalance = onResourceBalance
	})
	disconnect(LocalPlayer, {
		onFreeCapacityChange = onFreeCapacityChange
	})
	dailyRewardWindow:destroy()

	if dailyRewardHistory then
		dailyRewardHistory:destroy()

		dailyRewardHistory = nil
	end

	if selectRewardWindow then
		g_client.setInputLockWidget(nil)
		selectRewardWindow:destroy()

		selectRewardWindow = nil
	end

	if confirmRewardWindow then
		g_client.setInputLockWidget(nil)
		confirmRewardWindow:destroy()

		confirmRewardWindow = nil
	end
end

function closeSelectReward()
	g_client.setInputLockWidget(nil)
	selectRewardWindow:destroy()

	selectRewardWindow = nil

	dailyRewardWindow:show(true)
	g_client.setInputLockWidget(dailyRewardWindow)
end

function closeDaily()
	dailyRewardWindow:hide()
	g_client.setInputLockWidget(nil)
	modules.game_sidebuttons.setButtonVisible("rewardWallDialog", false)

	if selectRewardWindow then
		selectRewardWindow:hide()
		g_client.setInputLockWidget(nil)
	end

	if confirmRewardWindow then
		confirmRewardWindow:hide()
	end

	if dailyRewardHistory then
		dailyRewardHistory:destroy()

		dailyRewardHistory = nil
	end

	modules.game_console.getConsole():recursiveFocus(ActiveFocusReason)
end

function show()
	g_game.openDailyReward()
	g_client.setInputLockWidget(dailyRewardWindow)
end

function requestHistory()
	closeDaily()
	g_game.dailyRewardHistory()
end

function offline()
	dailyRewardWindow:hide()
	g_client.setInputLockWidget(nil)

	if confirmRewardWindow then
		confirmRewardWindow:destroy()

		confirmRewardWindow = nil
	end

	if selectRewardWindow then
		selectRewardWindow:destroy()

		selectRewardWindow = nil
	end
end

function onDailyReward(arg_8_0, arg_8_1, arg_8_2)
	DailyReward:onDailyReward(arg_8_0, arg_8_1, arg_8_2)
end

function onOpenRewardWall(arg_9_0, arg_9_1, arg_9_2, arg_9_3, arg_9_4, arg_9_5, arg_9_6, arg_9_7)
	local var_9_0 = g_game.getLocalPlayer()

	if not var_9_0 then
		return
	end

	dailyRewardWindow:focus()
	g_client.setInputLockWidget(dailyRewardWindow)
	dailyRewardWindow.miniWindowBonuses.jokerInfo.streakWidget:setText(arg_9_7)
	dailyRewardWindow.miniWindowBonuses.jokerInfo.timerStreakPanel.timerStreakProgress:setVisible(false)
	dailyRewardWindow.miniWindowBonuses.jokerInfo.timerStreakPanel.timerStreakLabel:setText("")
	dailyRewardWindow.miniWindowBonuses.jokerInfo.timerStreakPanel.timerStreakCheck:setVisible(true)

	local var_9_1 = var_9_0:getResourceValue(ResourceJokerReward)
	local var_9_2 = arg_9_5 > 3 and ">3" or arg_9_5

	dailyRewardWindow.miniWindowBonuses.jokerInfo.jokers.jokerInfoLabel:setText(var_9_2)

	local var_9_3 = var_9_1 < arg_9_5 and "#d33c3c" or "#c0c0c0"

	dailyRewardWindow.miniWindowBonuses.jokerInfo.jokers.jokerInfoLabel:setColor(var_9_3)
	dailyRewardWindow.jokers.jokersLabel:setText(math.min(3, var_9_1))

	if arg_9_4 == 0 then
		dailyRewardWindow.miniWindowBonuses.bonusLabel:setText("You already claimed your daily reward.")
	elseif arg_9_4 == 1 then
		dailyRewardWindow.miniWindowBonuses.bonusLabel:setText("You did not claim your daily reward in time.\nToo bad, you do not have enough Daily Reward Jokers.")
	elseif arg_9_4 == 2 then
		dailyRewardWindow.miniWindowBonuses.bonusLabel:setRichText("Claim your daily reward before server save.\n If you don't claim your reward now, your [color=#d33c3c]streak will be reset[/color].")
	end

	var_0_5 = arg_9_3

	function dailyRewardWindow.miniWindowBonuses.bonusLabel.onHoverChange(arg_10_0, arg_10_1)
		setupBonusLabelDesc(arg_10_1, arg_9_4, arg_9_5)
	end

	for iter_9_0 = 0, 6 do
		local var_9_4 = dailyRewardWindow.miniWindowDailyReward.dailyReward:recursiveGetChildById("dailyButton_" .. iter_9_0)

		if var_9_4 and iter_9_0 ~= arg_9_2 then
			var_9_4:setImageSource("/images/dailyreward/nextbg")
			var_9_4.blocked:setImageSource("/images/ui/ditherpattern64")
			var_9_4.blocked:setMargin(1)

			local var_9_5 = {
				["$pressed"] = {
					["image-clip"] = "0 0 66 66"
				}
			}

			var_9_4:mergeStyle(var_9_5)

			function var_9_4.onClick()
				return
			end
		elseif var_9_4 and arg_9_4 ~= 0 then
			var_9_4:setImageSource("/images/dailyreward/buttonbg")

			local var_9_6 = {
				["$pressed"] = {
					["icon-offset"] = "1 1",
					["image-clip"] = "0 66 66 66"
				}
			}

			var_9_4:mergeStyle(var_9_6)

			var_9_4.onClick = onClaimReward

			var_9_4.blocked:setImageSource("")
		elseif var_9_4 then
			var_9_4.blocked:setImageSource("")
			var_9_4:setImageSource("/images/dailyreward/nextbg")

			local var_9_7 = {
				["$pressed"] = {
					["image-clip"] = "0 0 66 66"
				}
			}

			var_9_4:mergeStyle(var_9_7)

			function var_9_4.onClick()
				return
			end
		end

		var_0_6 = arg_9_0

		local var_9_8 = dailyRewardWindow.miniWindowDailyReward.dailyReward:recursiveGetChildById("dailyPanel_" .. iter_9_0)

		var_9_8.dailyPanelProgress:setVisible(false)

		if var_9_8 and iter_9_0 < arg_9_2 then
			var_9_8.dailyBlocked:setVisible(false)
			var_9_8.dailyPanelLabel:setVisible(true)
			var_9_8.dailyPanelLabel:setText(" ")
			var_9_8.dailyPanelLabel:setIcon("/images/dailyreward/icon-checkmark")
			var_9_8.dailyIconLabel:setVisible(false)
		elseif var_9_8 and arg_9_2 < iter_9_0 then
			var_9_8.dailyBlocked:setVisible(true)
			var_9_8.dailyPanelLabel:setVisible(false)
			var_9_8.dailyIconLabel:setVisible(false)
		elseif var_9_8 and arg_9_4 == 0 then
			var_9_8.dailyBlocked:setVisible(false)
			var_9_8.dailyPanelLabel:setIcon("")
			var_9_8.dailyPanelLabel:setText("")
			var_9_8.dailyPanelLabel:setVisible(true)
			var_9_8.dailyIconLabel:setVisible(false)
			var_9_8.dailyPanelProgress:setVisible(true)

			local var_9_9 = arg_9_1 - os.time()
			local var_9_10 = math.floor(var_9_9 / 3600)
			local var_9_11 = math.floor(var_9_9 % 3600 / 60)
			local var_9_12 = string.format("%02d:%02d", var_9_10, var_9_11)

			var_9_8.dailyPanelProgress:setText(var_9_12)

			local var_9_13 = arg_9_1 - 86400

			var_9_8.dailyPanelProgress:setValue(os.time(), 0, arg_9_1)
			var_9_8.dailyPanelProgress:setMinimum(var_9_13)
			var_9_8.dailyPanelProgress:updateBackground()
		elseif var_9_8 and arg_9_4 == 1 then
			var_9_8.dailyBlocked:setVisible(false)
			var_9_8.dailyPanelLabel:setIcon("")
			var_9_8.dailyPanelLabel:setText(var_0_6 and "0" or "1")
			var_9_8.dailyIconLabel:setVisible(true)
			var_9_8.dailyPanelProgress:setVisible(false)
			dailyRewardWindow.miniWindowBonuses.jokerInfo.timerStreakPanel.timerStreakLabel:setText("expired")
			dailyRewardWindow.miniWindowBonuses.jokerInfo.timerStreakPanel.timerStreakCheck:setVisible(false)
		elseif var_9_8 and arg_9_4 == 2 then
			var_9_8.dailyBlocked:setVisible(false)
			var_9_8.dailyPanelLabel:setIcon("")
			var_9_8.dailyPanelLabel:setVisible(true)
			var_9_8.dailyPanelLabel:setText(var_0_6 and "0" or "1")
			var_9_8.dailyIconLabel:setVisible(true)
			var_9_8.dailyPanelProgress:setVisible(false)

			local var_9_14 = arg_9_6 - os.time()
			local var_9_15 = math.floor(var_9_14 / 3600)
			local var_9_16 = math.floor(var_9_14 % 3600 / 60)
			local var_9_17 = string.format("%02d:%02d", var_9_15, var_9_16)

			var_9_8.dailyPanelProgress:setText(var_9_17)

			local var_9_18 = arg_9_6 - 86400

			var_9_8.dailyPanelProgress:setValue(os.time(), 0, arg_9_6)
			var_9_8.dailyPanelProgress:setMinimum(var_9_18)
			var_9_8.dailyPanelProgress:updateBackground()
			dailyRewardWindow.miniWindowBonuses.jokerInfo.timerStreakPanel.timerStreakProgress:setVisible(true)
			dailyRewardWindow.miniWindowBonuses.jokerInfo.timerStreakPanel.timerStreakProgress:setText(var_9_17)
			dailyRewardWindow.miniWindowBonuses.jokerInfo.timerStreakPanel.timerStreakProgress:setValue(os.time(), 0, arg_9_6)
			dailyRewardWindow.miniWindowBonuses.jokerInfo.timerStreakPanel.timerStreakProgress:setMinimum(var_9_18)
			dailyRewardWindow.miniWindowBonuses.jokerInfo.timerStreakPanel.timerStreakProgress:updateBackground()
			dailyRewardWindow.miniWindowBonuses.jokerInfo.timerStreakPanel.timerStreakLabel:setText("")
			dailyRewardWindow.miniWindowBonuses.jokerInfo.timerStreakPanel.timerStreakLabel:setVisible(false)
			dailyRewardWindow.miniWindowBonuses.jokerInfo.timerStreakPanel.timerStreakCheck:setVisible(false)
		end

		local var_9_19 = dailyRewardWindow.miniWindowDailyReward.dailyReward:recursiveGetChildById("processArrow_" .. iter_9_0)

		if var_9_19 and iter_9_0 < arg_9_2 then
			var_9_19:setText(" ")
			var_9_19:setIcon("/images/dailyreward/icon-rewardarrow-active")
		end
	end

	dailyRewardWindow:show(true)
end

function setupBonusLabelDesc(arg_13_0, arg_13_1, arg_13_2)
	if not arg_13_0 then
		dailyRewardWindow.Description.tooltipTodo:setText("")

		return
	end

	local var_13_0 = ""

	if arg_13_1 == 0 then
		var_13_0 = "Congratulations! You claimed your daily reward in time. Come back after\nthe next regular server save for more rewards.\nRaise your reward streak to benefit from bonuses in resting areas."
	elseif arg_13_1 == 1 then
		var_13_0 = string.format("Oh no! You are too late! You did not claim your daily reward before server\nsave. Your reward streak will be reset to 1 as you do not have at least %s\nDaily Reward Jokers to keep the streak going.\nRaise your reward streak to benefit from bonuses in resting areas.", arg_13_2)
	elseif arg_13_1 == 2 then
		if arg_13_2 > 0 then
			var_13_0 = string.format("Hurry! Claim your daily reward before the next regular server save to raise\nyour reward streak by one.\nTo prevent a reset of your reward streak, %d Daily Reward Jokers will be used.\nRaise your reward streak to benefit from bonuses in resting areas.", arg_13_2)
		else
			var_13_0 = "Hurry! Claim your daily reward before the next regular server save to raise\nyour reward streak by one.\nTo prevent a reset of your reward streak.\nRaise your reward streak to benefit from bonuses in resting areas."
		end
	end

	dailyRewardWindow.Description.tooltipTodo:setText(var_13_0)
end

function onClaimReward(arg_14_0)
	if not g_game.getLocalPlayer() then
		return
	end

	if selectRewardWindow then
		selectRewardWindow:destroy()

		selectRewardWindow = nil
	end

	selectedAmount = 0
	selectItems = {}

	local var_14_0 = g_game.getLocalPlayer():isPremium() and arg_14_0.premiumRewards or arg_14_0.freeRewards

	if var_14_0.type == 1 then
		dailyRewardWindow:hide()
		g_client.setInputLockWidget(nil)

		selectRewardWindow = g_ui.createWidget("MainWindowSelect", m_interface.getRootPanel())

		g_client.setInputLockWidget(selectRewardWindow)

		for iter_14_0, iter_14_1 in pairs(var_14_0.items) do
			local var_14_1 = g_ui.createWidget("RewardSelectLabel", selectRewardWindow.itemPanel)

			if var_14_1 then
				var_14_1.item:setItemId(iter_14_1.item)
				var_14_1.name:setText(iter_14_1.name)
				var_14_1.oz:setText("0.00 oz")

				var_14_1.ozNumber = iter_14_1.oz
				var_14_1.leftSkipPlus.onClick = onClickAmount
				var_14_1.leftSkip.onClick = onClickAmount
				var_14_1.rightSkip.onClick = onClickAmount
				var_14_1.rightSkipPlus.onClick = onClickAmount
				var_14_1.leftSkipPlus.window = var_14_1
				var_14_1.leftSkip.window = var_14_1
				var_14_1.rightSkip.window = var_14_1
				var_14_1.rightSkipPlus.window = var_14_1

				var_14_1:setBackgroundColor(iter_14_0 % 2 ~= 0 and "#484848" or "#414141")
			end
		end

		selectRewardWindow.freeCapacityLabel:setText(string.format("Free Capacity: %d oz", var_0_4))

		local var_14_2 = {}

		setStringColor(var_14_2, "You have selected ", "#C0C0C0")
		setStringColor(var_14_2, "0", "#F75F5F")

		var_0_3 = 0
		var_0_2 = var_14_0.amount

		setStringColor(var_14_2, string.format(" of %d reward items.", var_14_0.amount), "#C0C0C0")
		selectRewardWindow.selectLabel:setColoredText(var_14_2)

		function selectRewardWindow.closeButton.onClick()
			g_client.setInputLockWidget(nil)
			selectRewardWindow:destroy()
			dailyRewardWindow:show(true)
			g_client.setInputLockWidget(dailyRewardWindow)
		end
	else
		onClickConfirm(arg_14_0)
	end
end

function onFreeCapacityChange(arg_16_0, arg_16_1)
	var_0_4 = arg_16_1
end

function onClickAmount(arg_17_0)
	local var_17_0 = arg_17_0:getId()
	local var_17_1 = arg_17_0.window.countEdit:getText()

	if not tonumber(var_17_1) then
		var_17_1 = 0
	end

	if var_17_0 == "leftSkipPlus" then
		selectedAmount = math.max(0, selectedAmount - var_17_1)

		arg_17_0.window.countEdit:setText("0")
	elseif var_17_0 == "leftSkip" then
		selectedAmount = math.max(0, selectedAmount - var_17_1)

		arg_17_0.window.countEdit:setText(tostring(math.max(0, var_17_1 - 1)))
	elseif var_17_0 == "rightSkip" then
		selectedAmount = selectedAmount + 1

		if selectedAmount > var_0_2 then
			selectedAmount = selectedAmount - 1
		else
			arg_17_0.window.countEdit:setText(var_17_1 + 1)
		end
	elseif var_17_0 == "rightSkipPlus" and selectedAmount < var_0_2 then
		selectedAmount = var_0_2 - selectedAmount

		if selectedAmount > var_0_2 then
			selectedAmount = selectedAmount - 1
		else
			arg_17_0.window.countEdit:setText(selectedAmount)
		end
	end

	local var_17_2 = tonumber(arg_17_0.window.countEdit:getText()) or 0

	var_0_3 = var_17_2 * arg_17_0.window.ozNumber

	arg_17_0.window.oz:setText(string.format("%.2f oz", arg_17_0.window.ozNumber * var_17_2 / 100))
	selectRewardWindow.totalWeightLabel:setText(string.format("Total Weight:        %.2f oz", var_0_3 / 100))

	if selectedAmount < var_0_2 then
		for iter_17_0, iter_17_1 in pairs(selectRewardWindow.itemPanel:getChildren()) do
			iter_17_1.rightSkipPlus:setIcon("/images/dailyreward/icon-arrowskipright")
			iter_17_1.rightSkip:setIcon("/images/dailyreward/icon-arrowright")
		end
	else
		for iter_17_2, iter_17_3 in pairs(selectRewardWindow.itemPanel:getChildren()) do
			iter_17_3.rightSkipPlus:setIcon("/images/dailyreward/icon-arrowskipright-disabled")
			iter_17_3.rightSkip:setIcon("/images/dailyreward/icon-arrowright-disabled")
		end
	end

	for iter_17_4, iter_17_5 in pairs(selectRewardWindow.itemPanel:getChildren()) do
		if tonumber(iter_17_5.countEdit:getText()) > 0 then
			iter_17_5.leftSkipPlus:setIcon("/images/dailyreward/icon-arrowskip")
			iter_17_5.leftSkip:setIcon("/images/dailyreward/icon-arrow")
		else
			iter_17_5.leftSkipPlus:setIcon("/images/dailyreward/icon-arrowskip-disabled")
			iter_17_5.leftSkip:setIcon("/images/dailyreward/icon-arrow-disabled")
		end
	end

	local var_17_3 = {}

	setStringColor(var_17_3, "You have selected ", "#C0C0C0")

	if selectedAmount < var_0_2 then
		setStringColor(var_17_3, string.format("%d", selectedAmount), "#F75F5F")
	else
		setStringColor(var_17_3, string.format("%d", selectedAmount), "#0B8A0A")
	end

	setStringColor(var_17_3, string.format(" of %d reward items.", var_0_2), "#C0C0C0")
	selectRewardWindow.selectLabel:setColoredText(var_17_3)

	if selectedAmount == var_0_2 then
		selectRewardWindow.ok:setEnabled(true)

		selectRewardWindow.ok.onClick = onClickConfirm
	else
		selectRewardWindow.ok:setEnabled(false)
	end
end

function onClickConfirm(arg_18_0)
	if confirmRewardWindow then
		return
	end

	if selectRewardWindow then
		selectRewardWindow:hide()
		g_client.setInputLockWidget(nil)
	end

	dailyRewardWindow:hide()
	g_client.setInputLockWidget(nil)

	local function var_18_0()
		if confirmRewardWindow then
			confirmRewardWindow:destroy()

			confirmRewardWindow = nil

			dailyRewardWindow:show()
			g_client.setInputLockWidget(dailyRewardWindow)
		end

		local var_19_0 = {}
		local var_19_1 = 0

		if selectRewardWindow then
			local var_19_2 = selectRewardWindow.itemPanel:getChildren()

			for iter_19_0, iter_19_1 in pairs(var_19_2) do
				if iter_19_1 and iter_19_1.item and tonumber(iter_19_1.countEdit:getText()) and tonumber(iter_19_1.countEdit:getText()) > 0 then
					local var_19_3 = tonumber(iter_19_1.countEdit:getText())

					var_19_0[iter_19_1.item:getItemId()] = var_19_3
					var_19_1 = var_19_1 + var_19_3 * iter_19_1.ozNumber
				end
			end
		end

		if var_19_1 / 100 > freecap() then
			return
		end

		g_game.dailyRewardConfirm(not var_0_6, var_19_0)
	end

	local function var_18_1()
		if selectRewardWindow then
			selectRewardWindow:show(true)
			g_client.setInputLockWidget(selectRewardWindow)
		end

		confirmRewardWindow:destroy()

		confirmRewardWindow = nil

		dailyRewardWindow:show()
		g_client.setInputLockWidget(dailyRewardWindow)
	end

	if string.empty(var_0_5) then
		var_0_5 = "Are you sure you want to claim this reward?"
	end

	confirmRewardWindow = displayGeneralBox(tr("Warning"), tr(var_0_5), {
		{
			text = tr("Yes"),
			callback = var_18_0
		},
		{
			text = tr("No"),
			callback = var_18_1
		}
	}, var_18_0, var_18_1)

	g_keyboard.bindKeyPress("Y", var_18_0, confirmRewardWindow)
	g_keyboard.bindKeyPress("N", var_18_1, confirmRewardWindow)
end

function onTextChange(arg_21_0)
	local var_21_0 = arg_21_0:getText()

	if not tonumber(var_21_0) then
		arg_21_0:setText("0")

		return false
	end

	return true
end

function onResourceBalance(arg_22_0, arg_22_1)
	g_game.getLocalPlayer():setResourceInfo(arg_22_0, arg_22_1)

	if arg_22_0 == 20 then
		var_0_0 = arg_22_1

		dailyRewardWindow.instantAcess.instantLabel:setText(arg_22_1)
	end
end

function closeHistory()
	closeDaily()
end

function backHistory()
	closeDaily()
	dailyRewardWindow:show(true)
	g_client.setInputLockWidget(dailyRewardWindow)
end

function onDailyRewardHistory(arg_25_0)
	dailyRewardHistory = g_ui.displayUI("history")

	dailyRewardHistory:focus()
	g_client.setInputLockWidget(dailyRewardHistory)
	dailyRewardHistory.instantAcess.instantLabel:setText(var_0_0)
	dailyRewardHistory.jokers.jokersLabel:setText(var_0_1)

	for iter_25_0, iter_25_1 in pairs(arg_25_0) do
		local var_25_0 = g_ui.createWidget("HistoryDescription", dailyRewardHistory.historyPanel.historyListPanel)

		var_25_0.date:setText(os.date("%Y.%m.%d, %X", iter_25_1[1]))
		var_25_0.streak:setText(iter_25_1[4])
		var_25_0.description:setText(iter_25_1[3])
		var_25_0:setBackgroundColor(iter_25_0 % 2 == 0 and "#414141" or "#484848")
	end
end
