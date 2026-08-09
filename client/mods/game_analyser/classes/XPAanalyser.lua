if not XPAnalyser then
	XPAnalyser = {
		target = 0,
		level = 0,
		rawXpHour = 0,
		xpHour = 0,
		xpGain = 0,
		rawXPGain = 0,
		startExp = 0,
		session = 0,
		launchTime = 0
	}
	XPAnalyser.__index = XPAnalyser
end

local var_0_0 = 142

function expForLevel(arg_1_0)
	return math.floor(50 * arg_1_0 * arg_1_0 * arg_1_0 / 3 - 100 * arg_1_0 * arg_1_0 + 850 * arg_1_0 / 3 - 200)
end

function expToAdvance(arg_2_0, arg_2_1)
	return expForLevel(arg_2_0 + 1) - arg_2_1
end

function XPAnalyser.create()
	XPAnalyser.window = openedWindows.xpButton
	XPAnalyser.launchTime = g_clock.millis()
	XPAnalyser.session = 0
	XPAnalyser.startExp = 0
	XPAnalyser.rawXPGain = 0
	XPAnalyser.xpGain = 0
	XPAnalyser.xpHour = 0
	XPAnalyser.rawXpHour = 0
	XPAnalyser.level = 0
	XPAnalyser.target = 0
end

function XPAnalyser.reset(arg_4_0, arg_4_1, arg_4_2)
	XPAnalyser.launchTime = g_clock.millis()
	XPAnalyser.session = 0
	XPAnalyser.startExp = 0
	XPAnalyser.rawXPGain = 0
	XPAnalyser.xpGain = 0
	XPAnalyser.xpHour = 0
	XPAnalyser.rawXpHour = 0
	XPAnalyser.level = 0
	XPAnalyser.target = 0

	XPAnalyser.window.contentsPanel.graphPanel:clear()
	XPAnalyser.window.contentsPanel.graphPanel:addValue(0)
	XPAnalyser:updateWindow()
	g_game.resetExperienceData()
end

function XPAnalyser.updateWindow(arg_5_0, arg_5_1)
	if not XPAnalyser.window:isVisible() and not arg_5_1 then
		return
	end

	local var_5_0 = XPAnalyser.window.contentsPanel

	var_5_0.xpGain:setText(formatMoney(XPAnalyser.xpGain, ","))
	var_5_0.rawXpGain:setText(formatMoney(XPAnalyser.rawXPGain, ","))

	if XPAnalyser.target == 0 and XPAnalyser.xpHour == 0 then
		XPAnalyser.window.contentsPanel.xpBG.xpArrow:setMarginLeft(var_0_0 / 2)
	else
		local var_5_1 = math.max(1, XPAnalyser.target or 1)
		local var_5_2 = XPAnalyser.xpHour * 71 / var_5_1

		XPAnalyser.window.contentsPanel.xpBG.xpArrow:setMarginLeft(math.min(var_0_0, math.ceil(var_5_2)))
	end

	XPAnalyser:updateTooltip()
end

function XPAnalyser.setupStartExp(arg_6_0, arg_6_1)
	if XPAnalyser.startExp == 0 then
		XPAnalyser.launchTime = g_clock.millis()
		XPAnalyser.startExp = arg_6_1
	end
end

function XPAnalyser.setupLevel(arg_7_0, arg_7_1, arg_7_2)
	XPAnalyser.level = arg_7_1

	XPAnalyser.window.contentsPanel.percent:setPercent(math.floor(arg_7_2))
	XPAnalyser.window.contentsPanel.nextLevel:setText("-")
end

function XPAnalyser.updateNextLevel(arg_8_0, arg_8_1, arg_8_2)
	local var_8_0 = "-"

	if XPAnalyser.xpHour == 0 then
		XPAnalyser.window.contentsPanel.nextLevel:setText(var_8_0)

		return
	end

	if arg_8_1 > 0 then
		var_8_0 = tr("%dh %dmin", arg_8_1, arg_8_2)
	elseif arg_8_2 > 0 then
		var_8_0 = tr("%d minutes", arg_8_2)
	else
		var_8_0 = tr("1 minute")
	end

	XPAnalyser.window.contentsPanel.nextLevel:setText(var_8_0)
end

function XPAnalyser.checkExpHour(arg_9_0)
	local var_9_0 = g_game.getLocalPlayer()

	if not var_9_0 then
		return
	end

	local var_9_1 = XPAnalyser.window.contentsPanel
	local var_9_2 = XPAnalyser.xpGain

	XPAnalyser.xpHour = g_game.getAnalyserHourExperience()

	if var_9_2 == 0 then
		XPAnalyser.xpHour = 0

		var_9_1.xpHour:setText(0)
	else
		var_9_1.xpHour:setText(formatMoney(XPAnalyser.xpHour, ","))
	end

	local var_9_3 = (modules.game_skills.expForLevel(var_9_0:getLevel() + 1) - var_9_0:getExperience()) / XPAnalyser.xpHour
	local var_9_4 = math.floor((var_9_3 - math.floor(var_9_3)) * 60)
	local var_9_5 = math.floor(var_9_3)

	XPAnalyser:updateNextLevel(var_9_5, var_9_4)

	local var_9_6 = XPAnalyser.rawXPGain

	XPAnalyser.rawXpHour = g_game.getAnalyserHourRawExperience()

	if var_9_6 == 0 then
		XPAnalyser.rawXpHour = 0

		var_9_1.rawXpHour:setText(0)
	else
		var_9_1.rawXpHour:setText(formatMoney(XPAnalyser.rawXpHour, ","))
	end

	XPAnalyser.window.contentsPanel.graphPanel:addValue(math.max(0, XPAnalyser.xpHour))

	local var_9_7 = g_game.getLocalPlayer()

	if var_9_7 then
		var_9_1.percent:setPercent(math.floor(var_9_7:getLevelPercent()))
	else
		var_9_1.percent:setPercent(0)
	end

	XPAnalyser:updateTooltip()
end

function XPAnalyser.addRawXPGain(arg_10_0, arg_10_1)
	XPAnalyser.rawXPGain = XPAnalyser.rawXPGain + arg_10_1

	XPAnalyser:updateWindow()
end

function XPAnalyser.addXpGain(arg_11_0, arg_11_1)
	XPAnalyser.xpGain = XPAnalyser.xpGain + arg_11_1

	XPAnalyser:updateWindow()
end

function XPAnalyser.updateTooltip(arg_12_0)
	local var_12_0 = g_game.getLocalPlayer()

	if not var_12_0 then
		return
	end

	local var_12_1 = (((((("Raw XP Gain: " .. formatMoney(XPAnalyser.rawXPGain, ",")) .. "\nXP Gain: " .. formatMoney(XPAnalyser.xpGain, ",")) .. "\nCurrent Raw XP Per Hour: " .. formatMoney(XPAnalyser.rawXpHour, ",")) .. "\nCurrent XP Per Hour: " .. formatMoney(XPAnalyser.xpHour, ",")) .. "\nTarget XP Per Hour: " .. (XPAnalyser.target and formatMoney(XPAnalyser.target, ",") or "0")) .. "\n" .. formatMoney(expToAdvance(var_12_0:getLevel(), var_12_0:getExperience()), ",") .. " XP until next level.") .. "\nYou have " .. 100 - var_12_0:getLevelPercent() .. " percent to go."

	XPAnalyser.window:setTooltip(var_12_1)
end

function onXPExtra(arg_13_0)
	if cancelNextRelease then
		cancelNextRelease = false

		return false
	end

	local var_13_0 = XPAnalyser.window.contentsPanel.rawXpLabel:isVisible()
	local var_13_1 = XPAnalyser.window.contentsPanel.xpBG:isVisible()
	local var_13_2 = XPAnalyser.window.contentsPanel.xpGraphBG:isVisible()
	local var_13_3 = g_ui.createWidget("PopupMenu")

	var_13_3:setGameMenu(true)
	var_13_3:addOption(tr("Reset Data"), function()
		XPAnalyser:reset()
	end)
	var_13_3:addSeparator()
	var_13_3:addCheckBoxOption(tr("Show Raw XP"), function()
		XPAnalyser:setRawXPVisible(not var_13_0)
	end, "", var_13_0)
	var_13_3:addSeparator()
	var_13_3:addOption(tr("Set XP Per Hour Target"), function()
		XPAnalyser:openTargetConfig()
	end)
	var_13_3:addCheckBoxOption(tr("XP Per Hour Gauge"), function()
		XPAnalyser:setGaugeVisible(not var_13_1)
	end, "", var_13_1)
	var_13_3:addCheckBoxOption(tr("XP Per Hour Graph"), function()
		XPAnalyser:setGraphVisible(not var_13_2)
	end, "", var_13_2)
	var_13_3:display(arg_13_0)

	return true
end

function XPAnalyser.checkAnchos(arg_19_0)
	if XPAnalyser.window.contentsPanel.rawXpLabel:isVisible() then
		XPAnalyser.window.contentsPanel.xpLabel:setMarginTop(2)
		XPAnalyser.window.contentsPanel.xpLabel:addAnchor(AnchorTop, "rawXpLabel", AnchorBottom)
		XPAnalyser.window.contentsPanel.xpGain:addAnchor(AnchorTop, "rawXpGain", AnchorBottom)
	else
		XPAnalyser.window.contentsPanel.xpLabel:setMarginTop(0)
		XPAnalyser.window.contentsPanel.xpLabel:addAnchor(AnchorTop, "topParent", AnchorBottom)
		XPAnalyser.window.contentsPanel.xpGain:addAnchor(AnchorTop, "topParent", AnchorBottom)
	end

	if XPAnalyser.window.contentsPanel.rawXpHourLabel:isVisible() then
		XPAnalyser.window.contentsPanel.xpHourLabel:setMarginTop(2)
		XPAnalyser.window.contentsPanel.xpHour:setMarginTop(2)
		XPAnalyser.window.contentsPanel.xpHourLabel:addAnchor(AnchorTop, "rawXpHourLabel", AnchorBottom)
		XPAnalyser.window.contentsPanel.xpHour:addAnchor(AnchorTop, "xpHourLabel", AnchorTop)
	else
		XPAnalyser.window.contentsPanel.xpHourLabel:setMarginTop(2)
		XPAnalyser.window.contentsPanel.xpHour:setMarginTop(2)
		XPAnalyser.window.contentsPanel.xpHourLabel:addAnchor(AnchorTop, "xpLabel", AnchorBottom)
		XPAnalyser.window.contentsPanel.xpHour:addAnchor(AnchorTop, "xpHourLabel", AnchorTop)
	end

	if XPAnalyser.window.contentsPanel.xpBG:isVisible() then
		XPAnalyser.window.contentsPanel.xpGraphBG:addAnchor(AnchorTop, "separatorGauge", AnchorBottom)
	else
		XPAnalyser.window.contentsPanel.xpGraphBG:addAnchor(AnchorTop, "separatorPercent", AnchorBottom)
	end
end

function XPAnalyser.setRawXPVisible(arg_20_0, arg_20_1)
	XPAnalyser.window.contentsPanel.rawXpLabel:setVisible(arg_20_1)
	XPAnalyser.window.contentsPanel.rawXpGain:setVisible(arg_20_1)
	XPAnalyser.window.contentsPanel.rawXpHourLabel:setVisible(arg_20_1)
	XPAnalyser.window.contentsPanel.rawXpHour:setVisible(arg_20_1)

	XPAnalyser.rawXpVisible = arg_20_1

	XPAnalyser:checkAnchos()
end

function XPAnalyser.setGaugeVisible(arg_21_0, arg_21_1)
	XPAnalyser.window.contentsPanel.xpBG:setVisible(arg_21_1)
	XPAnalyser.window.contentsPanel.separatorGauge:setVisible(arg_21_1)

	XPAnalyser.gaugeVisible = arg_21_1

	XPAnalyser:checkAnchos()
end

function XPAnalyser.setGraphVisible(arg_22_0, arg_22_1)
	XPAnalyser.window.contentsPanel.xpGraphBG:setVisible(arg_22_1)
	XPAnalyser.window.contentsPanel.graphPanel:setVisible(arg_22_1)
	XPAnalyser.window.contentsPanel.graphHorizontal:setVisible(arg_22_1)

	XPAnalyser.graphVisible = arg_22_1

	XPAnalyser:checkAnchos()
end

function XPAnalyser.openTargetConfig(arg_23_0)
	local var_23_0 = configPopupWindow.xpButton

	var_23_0:show()
	var_23_0:setText("Set XP Per Hour Target")
	var_23_0.contentPanel.text:setImageSource("/images/game/analyzer/labels/xp")

	function var_23_0.onEnter()
		local var_24_0 = var_23_0.contentPanel.xpTarget:getText()

		XPAnalyser.target = tonumber(var_24_0)

		var_23_0:hide()
	end

	var_23_0.contentPanel.xpTarget:setText(tonumber(XPAnalyser.target) or "0")

	function var_23_0.contentPanel.ok.onClick()
		local var_25_0 = var_23_0.contentPanel.xpTarget:getText()

		XPAnalyser.target = tonumber(var_25_0)

		var_23_0:hide()
	end

	function var_23_0.contentPanel.cancel.onClick()
		var_23_0:hide()
	end
end

function XPAnalyser.gaugeIsVisible(arg_27_0)
	return XPAnalyser.gaugeVisible
end

function XPAnalyser.graphIsVisible(arg_28_0)
	return XPAnalyser.graphVisible
end

function XPAnalyser.rawXPIsVisible(arg_29_0)
	return XPAnalyser.rawXpVisible
end

function XPAnalyser.getTarget(arg_30_0)
	return XPAnalyser.target
end

function XPAnalyser.loadConfigJson(arg_31_0)
	local var_31_0 = {
		showBaseXp = false,
		experienceGaugeTargetValue = 0,
		desiredXPGraphVisible = true,
		desiredExperienceGaugeVisible = true
	}
	local var_31_1 = g_game.getLocalPlayer()
	local var_31_2 = "/characterdata/" .. var_31_1:getId() .. "/xpanalyser.json"

	if g_resources.fileExists(var_31_2) then
		local var_31_3, var_31_4 = pcall(function()
			return json.decode(g_resources.readFileContents(var_31_2))
		end)

		if not var_31_3 then
			return g_logger.error("Error while reading characterdata file. Details: " .. var_31_4)
		end

		var_31_0 = var_31_4
	end

	XPAnalyser:setRawXPVisible(var_31_0.showBaseXp)
	XPAnalyser:setGaugeVisible(var_31_0.desiredExperienceGaugeVisible)
	XPAnalyser:setGraphVisible(var_31_0.desiredXPGraphVisible)

	XPAnalyser.target = var_31_0.experienceGaugeTargetValue

	XPAnalyser:checkAnchos()
end

function XPAnalyser.saveConfigJson(arg_33_0)
	local var_33_0 = {
		desiredExperienceGaugeVisible = XPAnalyser:gaugeIsVisible(),
		desiredXPGraphVisible = XPAnalyser:graphIsVisible(),
		experienceGaugeTargetValue = XPAnalyser:getTarget(),
		showBaseXp = XPAnalyser:rawXPIsVisible()
	}

	if not LoadedPlayer:isLoaded() then
		return
	end

	local var_33_1 = "/characterdata/" .. LoadedPlayer:getId() .. "/xpanalyser.json"
	local var_33_2, var_33_3 = pcall(function()
		return json.encode(var_33_0, 2)
	end)

	if not var_33_2 then
		return g_logger.error("Error while saving profile XP Analyzer data. Data won't be saved. Details: " .. var_33_3)
	end

	if var_33_3:len() > 104857600 then
		return g_logger.error("Something went wrong, file is above 100MB, won't be saved")
	end

	g_resources.writeFileContents(var_33_1, var_33_3)
end
