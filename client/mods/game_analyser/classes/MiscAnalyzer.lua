if not MiscAnalyzer then
	MiscAnalyzer = {
		session = 0,
		launchTime = 0,
		currentOverView = "none",
		charmEffects = {},
		ImbuementData = {},
		SpecialSkillData = {}
	}
	MiscAnalyzer.__index = MiscAnalyzer
end

local var_0_0 = {
	{
		name = "Critical Hit",
		icon = "critical"
	},
	{
		icon = "mana-leech",
		placeholder = "Mana Gain",
		name = "Mana Leech",
		shortLenght = 5,
		healing = "mana points"
	},
	{
		icon = "life-leech",
		placeholder = "Life Gain",
		name = "Life Leech",
		shortLenght = 6,
		healing = "health points"
	}
}
local var_0_1 = {
	{
		name = "Onslaught"
	},
	{
		name = "Ruse"
	},
	{
		name = "Momentum"
	},
	{
		name = "Transcendence"
	}
}

function MiscAnalyzer.create(arg_1_0)
	MiscAnalyzer.launchTime = 0
	MiscAnalyzer.session = 0
	MiscAnalyzer.charmEffects = {}
	MiscAnalyzer.ImbuementData = {}
	MiscAnalyzer.SpecialSkillData = {}
	MiscAnalyzer.currentOverView = "none"
	MiscAnalyzer.window = openedWindows.miscButton
end

function MiscAnalyzer.reset(arg_2_0)
	MiscAnalyzer.launchTime = g_clock.millis()
	MiscAnalyzer.session = 0
	MiscAnalyzer.charmEffects = {}
	MiscAnalyzer.ImbuementData = {}
	MiscAnalyzer.SpecialSkillData = {}
	MiscAnalyzer.currentOverView = "none"

	MiscAnalyzer:updateWindow(true)
end

function MiscAnalyzer.getPerHourValue(arg_3_0, arg_3_1)
	local var_3_0 = MiscAnalyzer.session

	if var_3_0 == 0 then
		return 0
	end

	local var_3_1 = math.max(1, os.time() - var_3_0)

	if var_3_1 <= 0 then
		return 0
	end

	local var_3_2 = arg_3_1 / var_3_1 * 3600

	return format_thousand(math.floor(var_3_2 + 0.5))
end

function MiscAnalyzer.updateWindow(arg_4_0, arg_4_1, arg_4_2)
	if not MiscAnalyzer.window:isVisible() and not arg_4_2 then
		return
	end

	if not g_game.getLocalPlayer() then
		return
	end

	local var_4_0 = {}
	local var_4_1 = MiscAnalyzer.window.contentsPanel
	local var_4_2 = MiscAnalyzer.session

	if var_4_2 == 0 then
		var_4_1.session:setText("00:00h")
	else
		local var_4_3 = math.max(1, os.time() - var_4_2)
		local var_4_4 = math.floor(var_4_3 / 3600)
		local var_4_5 = math.floor(var_4_3 % 3600 / 60)
		local var_4_6 = string.format("%02d:%02dh", var_4_4, var_4_5)

		if var_4_6 ~= var_4_1.session:getText() then
			var_4_1.session:setText(var_4_6)
		end
	end

	MiscAnalyzer:updateCharms(var_4_1)
	MiscAnalyzer:updateImbuements(var_4_1)
	MiscAnalyzer:updateSpecialSkills(var_4_1)
end

function MiscAnalyzer.updateCharms(arg_5_0, arg_5_1)
	local var_5_0 = {}
	local var_5_1 = arg_5_1.charmTypes
	local var_5_2 = modules.game_cyclopedia.Charm
	local var_5_3 = MiscAnalyzer.charmEffects

	for iter_5_0, iter_5_1 in pairs(var_5_1:getChildren()) do
		iter_5_1.toBeRemoved = true
	end

	if table.empty(var_5_3) then
		if var_5_1:getChildCount() > 0 then
			var_5_1:destroyChildren()
			g_ui.createWidget("EmptyData", var_5_1)
		end
	else
		for iter_5_2, iter_5_3 in pairs(var_5_3) do
			local var_5_4 = var_5_1:getChildById("CharmEffects_" .. iter_5_2)
			local var_5_5 = var_5_2:getCharmById(iter_5_2)
			local var_5_6 = var_5_5 and var_5_5.name or "Unknown"

			if not var_5_4 then
				var_5_4 = g_ui.createWidget("MiscTracker", var_5_1)

				var_5_4:setId("CharmEffects_" .. iter_5_2)
			end

			var_5_4.effects:setImageSource(string.format("/images/game/analyzer/charm_runes/charm_%d", iter_5_2))
			var_5_4.name:setText(var_5_6)
			var_5_4.total:setText(iter_5_3)
			var_5_4.tooltip:setTooltip(string.format("Charm: %s\nActive: %d", var_5_6, iter_5_3))

			var_5_4.toBeRemoved = false

			table.insert(var_5_0, {
				id = iter_5_2,
				widget = var_5_4
			})
		end
	end

	for iter_5_4, iter_5_5 in pairs(var_5_1:getChildren()) do
		if iter_5_5.toBeRemoved then
			iter_5_5:destroy()
		end
	end

	table.sort(var_5_0, function(arg_6_0, arg_6_1)
		return arg_6_0.id < arg_6_1.id
	end)

	for iter_5_6, iter_5_7 in ipairs(var_5_0) do
		var_5_1:moveChildToIndex(iter_5_7.widget, iter_5_6)
	end
end

function MiscAnalyzer.updateImbuements(arg_7_0, arg_7_1)
	local var_7_0 = {}
	local var_7_1 = arg_7_1.imbuementTypes
	local var_7_2 = MiscAnalyzer.ImbuementData

	for iter_7_0, iter_7_1 in pairs(var_7_1:getChildren()) do
		iter_7_1.toBeRemoved = true
	end

	if table.empty(var_7_2) then
		if var_7_1:getChildCount() > 0 then
			var_7_1:destroyChildren()
			g_ui.createWidget("EmptyData", var_7_1)
		end
	else
		for iter_7_2, iter_7_3 in pairs(var_7_2) do
			local var_7_3 = var_7_1:getChildById("imbuement_" .. iter_7_2)

			if not var_7_3 then
				var_7_3 = g_ui.createWidget("MiscTracker", var_7_1)

				var_7_3:setId("imbuement_" .. iter_7_2)
			end

			local var_7_4 = var_0_0[iter_7_2]

			var_7_3.effects:setImageSource(string.format("/images/game/analyzer/misc/%s", var_7_4.icon))

			if iter_7_2 > 1 then
				local var_7_5 = numberToStr(iter_7_3)

				var_7_3.total:setText(numberToStr(iter_7_3))
				var_7_3.tooltip:setTooltip(string.format("Your %s has healead you a total of %s %s\n\nYou're healing %s %s per hour", var_7_4.name:lower(), format_thousand(iter_7_3), var_7_4.healing, MiscAnalyzer:getPerHourValue(iter_7_3), var_7_4.healing))
				var_7_3.name:setText(var_7_4.placeholder)

				if #var_7_5 > var_7_4.shortLenght then
					var_7_3.name:setText(short_text(var_7_4.placeholder, 7))
				end
			else
				var_7_3.name:setText(var_7_4.name)
				var_7_3.total:setText(format_thousand(iter_7_3))
				var_7_3.tooltip:setTooltip(string.format("Your %s has activated %s times\n\nCurrently activating %s times per hour", var_7_4.name:lower(), format_thousand(iter_7_3), MiscAnalyzer:getPerHourValue(iter_7_3)))
			end

			function var_7_3.tooltip.onClick()
				local var_8_0 = arg_7_1.overviewPanel

				if MiscAnalyzer.currentOverView == var_7_4.name then
					var_8_0:setVisible(not var_8_0:isVisible())
				else
					var_8_0:setVisible(true)
				end

				MiscAnalyzer.currentOverView = var_7_4.name

				var_8_0:recursiveGetChildById("description"):setText(var_7_3.tooltip:getTooltip())
			end

			var_7_3.toBeRemoved = false

			table.insert(var_7_0, {
				id = iter_7_2,
				widget = var_7_3
			})

			local var_7_6 = arg_7_1.overviewPanel
			local var_7_7 = MiscAnalyzer.currentOverView

			if MiscAnalyzer.currentOverView == var_7_4.name and var_7_6:isVisible() then
				var_7_6:recursiveGetChildById("description"):setText(var_7_3.tooltip:getTooltip())
			end
		end
	end

	for iter_7_4, iter_7_5 in pairs(var_7_1:getChildren()) do
		if iter_7_5.toBeRemoved then
			iter_7_5:destroy()
		end
	end

	if not table.empty(var_7_2) then
		table.sort(var_7_0, function(arg_9_0, arg_9_1)
			return arg_9_0.id < arg_9_1.id
		end)

		for iter_7_6, iter_7_7 in ipairs(var_7_0) do
			var_7_1:moveChildToIndex(iter_7_7.widget, iter_7_6)
		end
	end
end

function MiscAnalyzer.updateSpecialSkills(arg_10_0, arg_10_1)
	local var_10_0 = {}
	local var_10_1 = arg_10_1.specialTypes
	local var_10_2 = MiscAnalyzer.SpecialSkillData

	for iter_10_0, iter_10_1 in pairs(var_10_1:getChildren()) do
		iter_10_1.toBeRemoved = true
	end

	if table.empty(var_10_2) then
		if var_10_1:getChildCount() > 0 then
			var_10_1:destroyChildren()
			g_ui.createWidget("EmptyData", var_10_1)
		end
	else
		for iter_10_2, iter_10_3 in pairs(var_10_2) do
			local var_10_3 = var_10_1:getChildById("special_" .. iter_10_2)

			if not var_10_3 then
				var_10_3 = g_ui.createWidget("MiscTracker", var_10_1)

				var_10_3:setId("special_" .. iter_10_2)
			end

			local var_10_4 = var_0_1[iter_10_2]

			var_10_3.effects:setImageSource(string.format("/images/game/analyzer/misc/%s", var_10_4.name:lower()))
			var_10_3.name:setText(var_10_4.name)
			var_10_3.total:setText(iter_10_3)
			var_10_3.tooltip:setTooltip(string.format("Your %s has activated %s times\n\nCurrently activating %s times per hour", var_10_4.name:lower(), format_thousand(iter_10_3), MiscAnalyzer:getPerHourValue(iter_10_3)))

			function var_10_3.tooltip.onClick()
				local var_11_0 = arg_10_1.overviewPanel

				if MiscAnalyzer.currentOverView == var_10_4.name then
					var_11_0:setVisible(not var_11_0:isVisible())
				else
					var_11_0:setVisible(true)
				end

				MiscAnalyzer.currentOverView = var_10_4.name

				var_11_0:recursiveGetChildById("description"):setText(var_10_3.tooltip:getTooltip())
			end

			var_10_3.toBeRemoved = false

			table.insert(var_10_0, {
				id = iter_10_2,
				widget = var_10_3
			})

			local var_10_5 = arg_10_1.overviewPanel
			local var_10_6 = MiscAnalyzer.currentOverView

			if MiscAnalyzer.currentOverView == var_10_4.name and var_10_5:isVisible() then
				var_10_5:recursiveGetChildById("description"):setText(var_10_3.tooltip:getTooltip())
			end
		end
	end

	for iter_10_4, iter_10_5 in pairs(var_10_1:getChildren()) do
		if iter_10_5.toBeRemoved then
			iter_10_5:destroy()
		end
	end

	if not table.empty(var_10_2) then
		table.sort(var_10_0, function(arg_12_0, arg_12_1)
			return arg_12_0.id < arg_12_1.id
		end)

		for iter_10_6, iter_10_7 in ipairs(var_10_0) do
			var_10_1:moveChildToIndex(iter_10_7.widget, iter_10_6)
		end
	end
end

function MiscAnalyzer.onCharmActivated(arg_13_0, arg_13_1)
	local var_13_0 = modules.game_cyclopedia.Charm:getCharmById(arg_13_1)

	if var_13_0 then
		local var_13_1 = MiscAnalyzer.charmEffects[var_13_0.id] or 0

		MiscAnalyzer.charmEffects[var_13_0.id] = var_13_1 + 1
	end
end

function MiscAnalyzer.onImbuementActivated(arg_14_0, arg_14_1, arg_14_2)
	if not var_0_0[arg_14_1] then
		return
	end

	if arg_14_1 > 1 then
		local var_14_0 = MiscAnalyzer.ImbuementData[arg_14_1] or 0

		MiscAnalyzer.ImbuementData[arg_14_1] = var_14_0 + arg_14_2
	else
		local var_14_1 = MiscAnalyzer.ImbuementData[arg_14_1] or 0

		MiscAnalyzer.ImbuementData[arg_14_1] = var_14_1 + 1
	end
end

function MiscAnalyzer.onSpecialSkillActivated(arg_15_0, arg_15_1)
	if not var_0_1[arg_15_1 + 1] then
		return
	end

	local var_15_0 = MiscAnalyzer.SpecialSkillData[arg_15_1 + 1] or 0

	MiscAnalyzer.SpecialSkillData[arg_15_1 + 1] = var_15_0 + 1
end

function MiscAnalyzer.resetSessionData(arg_16_0)
	MiscAnalyzer.charmEffects = {}
	MiscAnalyzer.ImbuementData = {}
	MiscAnalyzer.SpecialSkillData = {}
	MiscAnalyzer.session = os.time()

	MiscAnalyzer.window:recursiveGetChildById("overviewPanel"):setVisible(false)
	MiscAnalyzer:updateWindow()
end

function MiscAnalyzer.resetCharmData(arg_17_0)
	MiscAnalyzer.charmEffects = {}

	MiscAnalyzer.window:recursiveGetChildById("overviewPanel"):setVisible(false)
	MiscAnalyzer:updateWindow()
end

function MiscAnalyzer.resetImbuementData(arg_18_0)
	MiscAnalyzer.ImbuementData = {}

	MiscAnalyzer.window:recursiveGetChildById("overviewPanel"):setVisible(false)
	MiscAnalyzer:updateWindow()
end

function MiscAnalyzer.resetSpecialData(arg_19_0)
	MiscAnalyzer.SpecialSkillData = {}

	MiscAnalyzer.window:recursiveGetChildById("overviewPanel"):setVisible(false)
	MiscAnalyzer:updateWindow()
end

function MiscAnalyzer.clipboardData(arg_20_0)
	local var_20_0 = MiscAnalyzer.window.contentsPanel
	local var_20_1 = ("- Session: " .. var_20_0.session:getText() .. "\n\n") .. "\nCharm Data:\n"

	for iter_20_0, iter_20_1 in pairs(var_20_0.charmTypes:getChildren()) do
		if iter_20_1.total then
			var_20_1 = var_20_1 .. "- " .. iter_20_1.name:getText() .. ": " .. iter_20_1.total:getText() .. "\n"
		end
	end

	local var_20_2 = var_20_1 .. "\nImbuement Data:\n"

	for iter_20_2, iter_20_3 in pairs(var_20_0.imbuementTypes:getChildren()) do
		if iter_20_3.total then
			var_20_2 = var_20_2 .. "- " .. iter_20_3.name:getText() .. ": " .. iter_20_3.total:getText() .. "\n"
		end
	end

	local var_20_3 = var_20_2 .. "\nItem Upgrade:\n"

	for iter_20_4, iter_20_5 in pairs(var_20_0.specialTypes:getChildren()) do
		if iter_20_5.total then
			var_20_3 = var_20_3 .. "- " .. iter_20_5.name:getText() .. ": " .. iter_20_5.total:getText() .. "\n"
		end
	end

	g_window.setClipboardText(var_20_3)
end

function onMiscAnalyzerExtra(arg_21_0)
	if cancelNextRelease then
		cancelNextRelease = false

		return false
	end

	local var_21_0 = g_ui.createWidget("PopupMenu")

	var_21_0:setGameMenu(true)
	var_21_0:addOption(tr("Reset Session Data"), function()
		MiscAnalyzer:resetSessionData()
	end)
	var_21_0:addSeparator()
	var_21_0:addOption(tr("Reset Charm Data"), function()
		MiscAnalyzer:resetCharmData()
	end)
	var_21_0:addOption(tr("Reset Imbuement Data"), function()
		MiscAnalyzer:resetImbuementData()
	end)
	var_21_0:addOption(tr("Reset Item Upgrade"), function()
		MiscAnalyzer:resetSpecialData()
	end)
	var_21_0:addSeparator()
	var_21_0:addOption(tr("Copy to Clipboard"), function()
		MiscAnalyzer:clipboardData()
	end)
	var_21_0:display(arg_21_0)

	return true
end
