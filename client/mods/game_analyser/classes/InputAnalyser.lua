if not InputAnalyser then
	InputAnalyser = {
		sourceVisible = true,
		typesVisible = true,
		graphVisible = true,
		monsterName = "",
		maxDPS = 0,
		total = 0,
		session = 0,
		launchTime = 0,
		inputValues = {},
		damageTicks = {},
		damageEffect = {}
	}
	InputAnalyser.__index = InputAnalyser
end

local var_0_0 = "/images/game/cyclopedia/icons/monster-icon-%s-resist"
local var_0_1 = {
	[0] = "physical",
	"fire",
	"earth",
	"energy",
	"ice",
	"holy",
	"death",
	"healing",
	"drowning",
	"lifedrain",
	"manadrain",
	"agony",
	"agony"
}

local function var_0_2(arg_1_0)
	local var_1_0 = 0
	local var_1_1 = 0
	local var_1_2 = g_clock.millis()

	if #arg_1_0 > 0 then
		local var_1_3 = 0

		for iter_1_0, iter_1_1 in ipairs(arg_1_0) do
			if var_1_2 - iter_1_1.tick <= 3000 then
				if var_1_1 == 0 then
					var_1_1 = iter_1_1.tick
				end

				var_1_0 = var_1_0 + iter_1_1.amount
			else
				var_1_3 = var_1_3 + 1
			end
		end

		for iter_1_2 = 1, var_1_3 do
			table.remove(arg_1_0, 1)
		end
	end

	if var_1_1 == 0 or var_1_0 == 0 then
		return 0
	end

	local var_1_4 = math.max((var_1_2 - var_1_1) / 1000, 0.5)

	return math.ceil(var_1_0 / var_1_4)
end

function InputAnalyser.create(arg_2_0)
	InputAnalyser.window = openedWindows.damageButton
	InputAnalyser.launchTime = g_clock.millis()
	InputAnalyser.session = 0
	InputAnalyser.total = 0
	InputAnalyser.maxDPS = 0
	InputAnalyser.monsterName = ""
	InputAnalyser.inputValues = {}
	InputAnalyser.damageEffect = {}
	InputAnalyser.damageTicks = {}
end

function InputAnalyser.reset(arg_3_0)
	InputAnalyser.launchTime = g_clock.millis()
	InputAnalyser.session = 0
	InputAnalyser.total = 0
	InputAnalyser.maxDPS = 0
	InputAnalyser.monsterName = ""
	InputAnalyser.inputValues = {}
	InputAnalyser.damageEffect = {}
	InputAnalyser.damageTicks = {}

	InputAnalyser.window.contentsPanel.graphPanel:clear()
	InputAnalyser.window.contentsPanel.graphPanel:addValue(0)
	InputAnalyser:toggleDamageSource(false)
	InputAnalyser:updateWindow()

	local var_3_0 = InputAnalyser.window.contentsPanel

	var_3_0.dmgTypes:destroyChildren()
	g_ui.createWidget("NoDataLabel", var_3_0.dmgTypes):setId("nodata")
	var_3_0.dmgTypes:setHeight(15)
	var_3_0.dmgSrc:destroyChildren()
	g_ui.createWidget("NoDataLabel", var_3_0.dmgSrc):setId("nodata")
	var_3_0.dmgSrc:setHeight(15)
end

function InputAnalyser.updateWindow(arg_4_0, arg_4_1)
	if not InputAnalyser.window then
		return
	end

	if not InputAnalyser.window:isVisible() and not arg_4_1 then
		return
	end

	InputAnalyser:checkAnchos()

	local var_4_0 = InputAnalyser.window.contentsPanel
	local var_4_1 = tonumber(InputAnalyser.maxDPS) or 1

	var_4_0.rcvDmg:setText(formatMoney(InputAnalyser.total, ","))
	var_4_0.maxDps:setText(formatMoney(var_4_1, ","))

	local var_4_2 = 1
	local var_4_3 = {}

	for iter_4_0, iter_4_1 in pairs(InputAnalyser.damageEffect) do
		local var_4_4 = var_4_0.dmgTypes:recursiveGetChildById(tostring(iter_4_0)) or g_ui.createWidget("DamagePanel", var_4_0.dmgTypes)
		local var_4_5 = iter_4_1 * 100 / InputAnalyser.total

		var_4_4:setId(iter_4_0)
		var_4_4.icon:setImageSource(string.format(var_0_0, var_0_1[iter_4_0]))
		var_4_4.icon:setTooltip(getCombatName(iter_4_0))
		var_4_4.desc:setText(formatMoney(iter_4_1, ",") .. " (" .. string.format("%.1f", var_4_5) .. "%)")

		var_4_2 = var_4_2 + 1

		table.insert(var_4_3, {
			widget = var_4_4,
			percent = var_4_5
		})
	end

	table.sort(var_4_3, function(arg_5_0, arg_5_1)
		return arg_5_0.percent > arg_5_1.percent
	end)

	for iter_4_2, iter_4_3 in ipairs(var_4_3) do
		var_4_0.dmgTypes:moveChildToIndex(iter_4_3.widget, iter_4_2)
	end

	var_4_0.dmgTypes:setHeight(15 * var_4_2)

	if var_4_2 > 1 then
		local var_4_6 = var_4_0.dmgTypes:recursiveGetChildById("nodata")

		if var_4_6 then
			var_4_6:destroy()
		end
	end

	local var_4_7 = 1
	local var_4_8 = {}

	for iter_4_4, iter_4_5 in pairs(InputAnalyser.inputValues) do
		local var_4_9 = 0

		for iter_4_6, iter_4_7 in pairs(iter_4_5) do
			var_4_9 = var_4_9 + iter_4_7
		end

		local var_4_10 = var_4_0.dmgSrc:recursiveGetChildById(iter_4_4) or g_ui.createWidget("DamageSourcePanel", var_4_0.dmgSrc)

		var_4_7 = var_4_7 + 1

		var_4_10:setId(iter_4_4)
		var_4_10.name:setText(short_text(string.capitalize(iter_4_4), 11))
		var_4_10:setTooltip(string.capitalize(iter_4_4))

		local var_4_11 = var_4_9 * 100 / InputAnalyser.total

		var_4_10.desc:setText(string.format("%.1f", var_4_11) .. "%")

		function var_4_10.onClick()
			if InputAnalyser.monsterName == iter_4_4 then
				InputAnalyser.monsterName = ""

				InputAnalyser:toggleDamageSource(false)
			else
				InputAnalyser.monsterName = iter_4_4

				InputAnalyser:toggleDamageSource(true)
			end
		end

		table.insert(var_4_8, {
			widget = var_4_10,
			percent = var_4_11
		})
	end

	table.sort(var_4_8, function(arg_7_0, arg_7_1)
		return arg_7_0.percent > arg_7_1.percent
	end)

	for iter_4_8, iter_4_9 in ipairs(var_4_8) do
		var_4_0.dmgSrc:moveChildToIndex(iter_4_9.widget, iter_4_8)
	end

	var_4_0.dmgSrc:setHeight(15 + 10 * var_4_7)

	if var_4_7 > 1 then
		local var_4_12 = var_4_0.dmgSrc:recursiveGetChildById("nodata")

		if var_4_12 then
			var_4_12:destroy()
		end
	end

	var_4_0.dmgSourceTypes:destroyChildren()

	if InputAnalyser.inputValues[InputAnalyser.monsterName] then
		local var_4_13 = 1

		for iter_4_10, iter_4_11 in pairs(InputAnalyser.inputValues[InputAnalyser.monsterName]) do
			local var_4_14 = g_ui.createWidget("DamagePanel", var_4_0.dmgSourceTypes)

			var_4_13 = var_4_13 + 1

			var_4_14.icon:setImageSource(string.format(var_0_0, var_0_1[iter_4_10]))
			var_4_14.icon:setTooltip(getCombatName(iter_4_10))

			local var_4_15 = iter_4_11 * 100 / InputAnalyser.total

			var_4_14.desc:setText(formatMoney(iter_4_11, ",") .. " (" .. string.format("%.1f", var_4_15) .. "%)")
		end

		var_4_0.dmgSourceTypes:setHeight(15 * var_4_13)
	elseif table.empty(InputAnalyser.inputValues) then
		local var_4_16 = g_ui.createWidget("NoDataLabel", var_4_0.dmgSourceTypes)

		var_4_0.dmgSourceTypes:setHeight(15)
	end
end

function InputAnalyser.checkDPS(arg_8_0)
	local var_8_0 = var_0_2(InputAnalyser.damageTicks)
	local var_8_1 = tonumber(var_8_0)

	if not var_8_1 or var_8_1 ~= var_8_1 or var_8_1 == math.huge or var_8_1 < 0 then
		var_8_1 = 0
	end

	InputAnalyser.curDPS = var_8_1

	local var_8_2 = tonumber(InputAnalyser.maxDPS) or 0

	if var_8_2 ~= var_8_2 or var_8_2 == math.huge then
		var_8_2 = 0
	end

	InputAnalyser.maxDPS = math.max(var_8_2, var_8_1)

	InputAnalyser.window.contentsPanel.maxDps:setText(formatMoney(InputAnalyser.maxDPS, ","))
	InputAnalyser.window.contentsPanel.graphPanel:addValue(InputAnalyser.curDPS)
end

function InputAnalyser.addInputDamage(arg_9_0, arg_9_1, arg_9_2, arg_9_3)
	if not InputAnalyser.inputValues[arg_9_3] then
		InputAnalyser.inputValues[arg_9_3] = {}
	end

	if not InputAnalyser.inputValues[arg_9_3][arg_9_2] then
		InputAnalyser.inputValues[arg_9_3][arg_9_2] = 0
	end

	InputAnalyser.inputValues[arg_9_3][arg_9_2] = InputAnalyser.inputValues[arg_9_3][arg_9_2] + arg_9_1
	InputAnalyser.total = InputAnalyser.total + arg_9_1
	InputAnalyser.damageTicks[#InputAnalyser.damageTicks + 1] = {
		amount = arg_9_1,
		tick = g_clock.millis()
	}

	if not InputAnalyser.damageEffect[arg_9_2] then
		InputAnalyser.damageEffect[arg_9_2] = 0
	end

	InputAnalyser.damageEffect[arg_9_2] = InputAnalyser.damageEffect[arg_9_2] + arg_9_1
end

function InputAnalyser.toggleDamageSource(arg_10_0, arg_10_1)
	InputAnalyser.window.contentsPanel.separatorDmgSrc:setVisible(arg_10_1)
	InputAnalyser.window.contentsPanel.damageSourceName:setVisible(arg_10_1)
	InputAnalyser.window.contentsPanel.dmgSourceTypes:setVisible(arg_10_1)
	InputAnalyser.window.contentsPanel.damageSourceName:setText(string.capitalize(InputAnalyser.monsterName))
	InputAnalyser.window.contentsPanel.dmgSourceTypes:destroyChildren()

	if InputAnalyser.inputValues[InputAnalyser.monsterName] then
		local var_10_0 = 1

		for iter_10_0, iter_10_1 in pairs(InputAnalyser.inputValues[InputAnalyser.monsterName]) do
			local var_10_1 = g_ui.createWidget("DamagePanel", InputAnalyser.window.contentsPanel.dmgSourceTypes)

			var_10_0 = var_10_0 + 1

			var_10_1.icon:setImageSource(string.format(var_0_0, var_0_1[iter_10_0]))
			var_10_1.icon:setTooltip(getCombatName(iter_10_0))

			local var_10_2 = iter_10_1 * 100 / InputAnalyser.total

			var_10_1.desc:setText(formatMoney(iter_10_1, ",") .. " (" .. string.format("%.1f", var_10_2) .. "%)")
		end

		InputAnalyser.window.contentsPanel.dmgSourceTypes:setHeight(15 * var_10_0)
	elseif table.empty(InputAnalyser.inputValues) then
		local var_10_3 = g_ui.createWidget("NoDataLabel", InputAnalyser.window.contentsPanel.dmgSourceTypes)

		InputAnalyser.window.contentsPanel.dmgSourceTypes:setHeight(15)
	end
end

function onInputExtra(arg_11_0)
	if cancelNextRelease then
		cancelNextRelease = false

		return false
	end

	local var_11_0 = InputAnalyser.window.contentsPanel.dpsGraphBG:isVisible()
	local var_11_1 = InputAnalyser.window.contentsPanel.damageTypeLabel:isVisible()
	local var_11_2 = InputAnalyser.window.contentsPanel.damageSource:isVisible()
	local var_11_3 = g_ui.createWidget("PopupMenu")

	var_11_3:setGameMenu(true)
	var_11_3:addOption(tr("Reset Data"), function()
		InputAnalyser:reset()
	end)
	var_11_3:addSeparator()
	var_11_3:addCheckBoxOption(tr("Show Damage Graph"), function()
		InputAnalyser:setDamageGraph(not var_11_0, true)
	end, "", var_11_0)
	var_11_3:addCheckBoxOption(tr("Show Damage Types"), function()
		InputAnalyser:setDamageTypes(not var_11_1, true)
	end, "", var_11_1)
	var_11_3:addCheckBoxOption(tr("Show Damage Sources"), function()
		InputAnalyser:setDamageSource(not var_11_2, true)
	end, "", var_11_2)
	var_11_3:addSeparator()
	var_11_3:addOption(tr("Copy to Clipboard"), function()
		InputAnalyser:clipboardData()
	end)
	var_11_3:display(arg_11_0)

	return true
end

function InputAnalyser.checkAnchos(arg_17_0)
	if InputAnalyser.window.contentsPanel.dpsGraphBG:isVisible() then
		InputAnalyser.window.contentsPanel.damageTypeLabel:addAnchor(AnchorTop, "separatorGraph", AnchorBottom)
	else
		InputAnalyser.window.contentsPanel.damageTypeLabel:addAnchor(AnchorTop, "separatorMaxDps", AnchorBottom)
	end

	if InputAnalyser.window.contentsPanel.damageTypeLabel:isVisible() then
		InputAnalyser.window.contentsPanel.damageSource:addAnchor(AnchorTop, "separatorDmgType", AnchorBottom)
	elseif InputAnalyser.window.contentsPanel.dpsGraphBG:isVisible() then
		InputAnalyser.window.contentsPanel.damageSource:addAnchor(AnchorTop, "separatorGraph", AnchorBottom)
	else
		InputAnalyser.window.contentsPanel.damageSource:addAnchor(AnchorTop, "separatorMaxDps", AnchorBottom)
	end
end

function InputAnalyser.setDamageGraph(arg_18_0, arg_18_1, arg_18_2)
	InputAnalyser.window.contentsPanel.dpsGraphBG:setVisible(arg_18_1)
	InputAnalyser.window.contentsPanel.graphPanel:setVisible(arg_18_1)
	InputAnalyser.window.contentsPanel.horizontalGraph:setVisible(arg_18_1)
	InputAnalyser.window.contentsPanel.separatorGraph:setVisible(arg_18_1)

	InputAnalyser.graphVisible = arg_18_1

	if arg_18_2 then
		InputAnalyser:checkAnchos()
	end
end

function InputAnalyser.setDamageTypes(arg_19_0, arg_19_1, arg_19_2)
	InputAnalyser.window.contentsPanel.damageTypeLabel:setVisible(arg_19_1)
	InputAnalyser.window.contentsPanel.dmgTypes:setVisible(arg_19_1)
	InputAnalyser.window.contentsPanel.separatorDmgType:setVisible(arg_19_1)

	InputAnalyser.typesVisible = arg_19_1

	if arg_19_2 then
		InputAnalyser:checkAnchos()
	end
end

function InputAnalyser.setDamageSource(arg_20_0, arg_20_1, arg_20_2)
	InputAnalyser.window.contentsPanel.damageSource:setVisible(arg_20_1)
	InputAnalyser.window.contentsPanel.dmgSrc:setVisible(arg_20_1)

	InputAnalyser.sourceVisible = arg_20_1

	InputAnalyser:toggleDamageSource(arg_20_1)

	if arg_20_2 then
		InputAnalyser:checkAnchos()
	end
end

function InputAnalyser.clipboardData(arg_21_0)
	local var_21_0 = (("Received Damage" .. "\nTotal: " .. formatMoney(InputAnalyser.total, ",")) .. "\nMax-DPS: " .. formatMoney(InputAnalyser.maxDPS, ",")) .. "\nDamage Types"

	if table.empty(InputAnalyser.inputValues) then
		var_21_0 = var_21_0 .. "\n\tNo Data"
	else
		local var_21_1 = 1

		for iter_21_0, iter_21_1 in pairs(InputAnalyser.damageEffect) do
			local var_21_2 = iter_21_1 * 100 / InputAnalyser.total

			var_21_0 = var_21_0 .. "\n\t" .. getCombatName(iter_21_0) .. " " .. formatMoney(iter_21_1, ",") .. " (" .. string.format("%.1f", var_21_2) .. "%)"
		end
	end

	local var_21_3 = var_21_0 .. "\nDamage Sources"

	if table.empty(InputAnalyser.inputValues) then
		var_21_3 = var_21_3 .. "\n\tNo Data"
	else
		for iter_21_2, iter_21_3 in pairs(InputAnalyser.inputValues) do
			local var_21_4 = 0

			for iter_21_4, iter_21_5 in pairs(iter_21_3) do
				var_21_4 = var_21_4 + iter_21_5
			end

			local var_21_5 = var_21_4 * 100 / InputAnalyser.total

			var_21_3 = var_21_3 .. "\n\t" .. string.capitalize(iter_21_2) .. " " .. formatMoney(var_21_4, ",") .. " (" .. string.format("%.1f", var_21_5) .. "%)"
		end
	end

	if InputAnalyser.inputValues[InputAnalyser.monsterName] and InputAnalyser.window.contentsPanel.separatorDmgSrc:isVisible() then
		var_21_3 = var_21_3 .. "\n" .. string.capitalize(InputAnalyser.monsterName)

		for iter_21_6, iter_21_7 in pairs(InputAnalyser.inputValues[InputAnalyser.monsterName]) do
			local var_21_6 = iter_21_7 * 100 / InputAnalyser.total

			var_21_3 = var_21_3 .. "\n\t" .. getCombatName(iter_21_6) .. " " .. formatMoney(iter_21_7, ",") .. " (" .. string.format("%.1f", var_21_6) .. "%)"
		end
	end

	g_window.setClipboardText(var_21_3)
end

function InputAnalyser.damageGraphIsVisible(arg_22_0)
	return InputAnalyser.graphVisible
end

function InputAnalyser.damageTypesIsVisible(arg_23_0)
	return InputAnalyser.typesVisible
end

function InputAnalyser.damageSourceIsVisible(arg_24_0)
	return InputAnalyser.sourceVisible
end

function InputAnalyser.loadConfigJson(arg_25_0)
	local var_25_0 = {
		showDamageTypes = true,
		showDamageSources = true,
		showDamageGraph = true,
		showSessionValues = false
	}
	local var_25_1 = g_game.getLocalPlayer()

	if not var_25_1 then
		return
	end

	local var_25_2 = "/characterdata/" .. var_25_1:getId() .. "/damageinputanalyser.json"

	if g_resources.fileExists(var_25_2) then
		local var_25_3, var_25_4 = pcall(function()
			return json.decode(g_resources.readFileContents(var_25_2))
		end)

		if not var_25_3 then
			return g_logger.error("Error while reading characterdata file. Details: " .. var_25_4)
		end

		var_25_0 = var_25_4
	end

	InputAnalyser:setDamageGraph(var_25_0.showDamageGraph, false)
	InputAnalyser:setDamageSource(var_25_0.showDamageSources, false)
	InputAnalyser:setDamageTypes(var_25_0.showDamageTypes, false)
	InputAnalyser:checkAnchos()
end

function InputAnalyser.saveConfigJson(arg_27_0)
	if not LoadedPlayer:isLoaded() then
		return
	end

	local var_27_0 = {
		showSessionValues = false,
		showDamageGraph = InputAnalyser:damageGraphIsVisible(),
		showDamageSources = InputAnalyser:damageSourceIsVisible(),
		showDamageTypes = InputAnalyser:damageTypesIsVisible()
	}
	local var_27_1 = "/characterdata/" .. LoadedPlayer:getId() .. "/damageinputanalyser.json"
	local var_27_2, var_27_3 = pcall(function()
		return json.encode(var_27_0, 2)
	end)

	if not var_27_2 then
		return g_logger.error("Error while saving profile itemsData. Data won't be saved. Details: " .. var_27_3)
	end

	if var_27_3:len() > 104857600 then
		return g_logger.error("Something went wrong, file is above 100MB, won't be saved")
	end

	g_resources.writeFileContents(var_27_1, var_27_3)
end
