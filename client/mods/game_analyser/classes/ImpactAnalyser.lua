if not ImpactAnalyser then
	ImpactAnalyser = {
		maxHPS = 0,
		healingTotal = 0,
		targetHPS = 1,
		damageTypeVisible = true,
		graphHPSVisible = true,
		gaugeHPSVisible = true,
		graphDPSVisible = true,
		gaugeDPSVisible = true,
		targetDPS = 1,
		allTimeHightHps = 0,
		allTimeHightDps = 0,
		maxDPS = 0,
		dps = 0,
		damageTotal = 0,
		session = 0,
		launchTime = 0,
		damageTicks = {},
		healingTicks = {},
		damageEffect = {}
	}
	ImpactAnalyser.__index = ImpactAnalyser
end

local var_0_0 = 142
local var_0_1 = "/images/game/cyclopedia/icons/monster-icon-%s-resist"
local var_0_2 = {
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

local function var_0_3(arg_1_0)
	local var_1_0 = 0
	local var_1_1 = 0
	local var_1_2 = g_clock.millis()

	if #arg_1_0 > 0 then
		local var_1_3 = 0

		for iter_1_0, iter_1_1 in ipairs(arg_1_0) do
			if var_1_2 - iter_1_1.tick <= 10000 then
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

function ImpactAnalyser.create(arg_2_0)
	ImpactAnalyser.launchTime = 0
	ImpactAnalyser.session = 0
	ImpactAnalyser.damageTotal = 0
	ImpactAnalyser.dps = 0
	ImpactAnalyser.maxDPS = 0
	ImpactAnalyser.damageTicks = {}
	ImpactAnalyser.healingTicks = {}
	ImpactAnalyser.damageEffect = {}
	ImpactAnalyser.allTimeHightDps = 0
	ImpactAnalyser.allTimeHightHps = 0
	ImpactAnalyser.targetDPS = 1
	ImpactAnalyser.gaugeDPSVisible = true
	ImpactAnalyser.graphDPSVisible = true
	ImpactAnalyser.gaugeHPSVisible = true
	ImpactAnalyser.graphHPSVisible = true
	ImpactAnalyser.damageTypeVisible = true
	ImpactAnalyser.targetHPS = 1
	ImpactAnalyser.healingTotal = 0
	ImpactAnalyser.maxHPS = 0
	ImpactAnalyser.window = openedWindows.impactButton
end

function ImpactAnalyser.reset(arg_3_0, arg_3_1, arg_3_2)
	ImpactAnalyser.launchTime = g_clock.millis()
	ImpactAnalyser.session = 0
	ImpactAnalyser.damageTotal = 0
	ImpactAnalyser.dps = 0
	ImpactAnalyser.maxDPS = 0
	ImpactAnalyser.maxHPS = 0

	if arg_3_1 then
		ImpactAnalyser.allTimeHightDps = 0
	end

	if arg_3_2 then
		ImpactAnalyser.allTimeHightHps = 0
	end

	ImpactAnalyser.targetDPS = 1
	ImpactAnalyser.targetHPS = 1
	ImpactAnalyser.damageTicks = {}
	ImpactAnalyser.healingTicks = {}
	ImpactAnalyser.damageEffect = {}
	ImpactAnalyser.healingTotal = 0

	ImpactAnalyser.window.contentsPanel.graphDpsPanel:clear()
	ImpactAnalyser.window.contentsPanel.graphDpsPanel:addValue(0)
	ImpactAnalyser.window.contentsPanel.graphHealPanel:clear()
	ImpactAnalyser.window.contentsPanel.graphHealPanel:addValue(0)
	ImpactAnalyser:updateWindow()
end

function ImpactAnalyser.updateWindow(arg_4_0, arg_4_1)
	if not ImpactAnalyser.window:isVisible() and not arg_4_1 then
		return
	end

	ImpactAnalyser:checkAnchos()

	local var_4_0 = ImpactAnalyser.window.contentsPanel

	var_4_0.dmg:setText(formatMoney(ImpactAnalyser.damageTotal, ","))
	var_4_0.allTimeHigh:setText(formatMoney(ImpactAnalyser.allTimeHightDps, ","))

	local var_4_1 = var_0_3(ImpactAnalyser.damageTicks)

	if var_4_1 ~= var_4_1 or var_4_1 == math.huge or var_4_1 < 0 then
		var_4_1 = 0
	end

	ImpactAnalyser.maxDPS = math.max(tonumber(ImpactAnalyser.maxDPS) or 0, var_4_1)

	var_4_0.maxDps:setText(formatMoney(ImpactAnalyser.maxDPS, ","))
	var_4_0.dps:setText(formatMoney(var_4_1, ","))
	var_4_0.targetDps:setText(formatMoney(ImpactAnalyser.targetDPS, ","))
	var_4_0.graphDpsPanel:addValue(var_4_1)

	if ImpactAnalyser.targetDPS == 1 and ImpactAnalyser.curHPS == 0 then
		ImpactAnalyser.window.contentsPanel.dpsBG.dpsArrow:setMarginLeft(var_0_0 / 2)
	else
		local var_4_2 = math.max(1, ImpactAnalyser.targetDPS)
		local var_4_3 = var_4_1 * 71 / var_4_2

		ImpactAnalyser.window.contentsPanel.dpsBG.dpsArrow:setMarginLeft(math.min(var_0_0, math.ceil(var_4_3)))
	end

	ImpactAnalyser.window.contentsPanel.dpsBG:setTooltip(string.format("Current: %d\nTarget: %d", var_4_1, ImpactAnalyser.targetDPS))

	for iter_4_0, iter_4_1 in pairs(var_4_0.dmgTypes:getChildren()) do
		iter_4_1.toBeRemoved = true
	end

	if table.empty(ImpactAnalyser.damageEffect) then
		if var_4_0.dmgTypes:getChildCount() > 0 then
			var_4_0.dmgTypes:destroyChildren()
		end

		g_ui.createWidget("NoDataLabel", var_4_0.dmgTypes)
	else
		for iter_4_2, iter_4_3 in pairs(ImpactAnalyser.damageEffect) do
			local var_4_4 = var_4_0.dmgTypes:getChildById("DamageEffect_" .. iter_4_2)

			if not var_4_4 then
				var_4_4 = g_ui.createWidget("DamagePanel", var_4_0.dmgTypes)

				var_4_4:setId("DamageEffect_" .. iter_4_2)
				var_4_4.icon:setImageSource(string.format(var_0_1, var_0_2[iter_4_2]))
				var_4_4.icon:setTooltip(getCombatName(iter_4_2))
			end

			local var_4_5 = iter_4_3 * 100 / ImpactAnalyser.damageTotal

			var_4_4.desc:setText(formatMoney(iter_4_3, ",") .. " (" .. string.format("%.1f", var_4_5) .. "%)")

			var_4_4.toBeRemoved = false
		end
	end

	for iter_4_4, iter_4_5 in pairs(var_4_0.dmgTypes:getChildren()) do
		if iter_4_5.toBeRemoved then
			iter_4_5:destroy()
		end
	end

	var_4_0.hpsTotal:setText(formatMoney(ImpactAnalyser.healingTotal, ","))
	var_4_0.allTimeHighHealing:setText(formatMoney(ImpactAnalyser.allTimeHightHps, ","))

	local var_4_6 = var_0_3(ImpactAnalyser.healingTicks)

	if var_4_6 ~= var_4_6 or var_4_6 == math.huge or var_4_6 < 0 then
		var_4_6 = 0
	end

	ImpactAnalyser.maxHPS = math.max(tonumber(ImpactAnalyser.maxHPS) or 0, var_4_6)

	var_4_0.maxHps:setText(formatMoney(ImpactAnalyser.maxHPS, ","))
	var_4_0.hps:setText(formatMoney(var_4_6, ","))
	var_4_0.targetHps:setText(formatMoney(ImpactAnalyser.targetHPS, ","))
	var_4_0.graphHealPanel:addValue(var_4_6)

	if ImpactAnalyser.targetHPS == 1 and ImpactAnalyser.curHPS == 0 then
		ImpactAnalyser.window.contentsPanel.hpsBG.hpsArrow:setMarginLeft(var_0_0 / 2)
	else
		local var_4_7 = math.max(1, ImpactAnalyser.targetHPS)
		local var_4_8 = var_4_6 * 71 / var_4_7

		ImpactAnalyser.window.contentsPanel.hpsBG.hpsArrow:setMarginLeft(math.min(var_0_0, math.ceil(var_4_8)))
	end

	ImpactAnalyser.window.contentsPanel.hpsBG:setTooltip(string.format("Current: %d\nTarget: %d", var_4_6, ImpactAnalyser.targetHPS))
end

function ImpactAnalyser.updateGraphics(arg_5_0)
	return
end

function ImpactAnalyser.addDealDamage(arg_6_0, arg_6_1, arg_6_2)
	if arg_6_1 > ImpactAnalyser.allTimeHightDps then
		ImpactAnalyser.allTimeHightDps = arg_6_1
	end

	ImpactAnalyser.damageTotal = ImpactAnalyser.damageTotal + arg_6_1
	ImpactAnalyser.damageTicks[#ImpactAnalyser.damageTicks + 1] = {
		amount = arg_6_1,
		tick = g_clock.millis()
	}

	if not ImpactAnalyser.damageEffect[arg_6_2] then
		ImpactAnalyser.damageEffect[arg_6_2] = 0
	end

	ImpactAnalyser.damageEffect[arg_6_2] = ImpactAnalyser.damageEffect[arg_6_2] + arg_6_1
end

function ImpactAnalyser.addHealing(arg_7_0, arg_7_1)
	if arg_7_1 > ImpactAnalyser.allTimeHightHps then
		ImpactAnalyser.allTimeHightHps = arg_7_1
	end

	ImpactAnalyser.healingTotal = ImpactAnalyser.healingTotal + arg_7_1
	ImpactAnalyser.healingTicks[#ImpactAnalyser.healingTicks + 1] = {
		amount = arg_7_1,
		tick = g_clock.millis()
	}
end

function onImpactExtra(arg_8_0)
	if cancelNextRelease then
		cancelNextRelease = false

		return false
	end

	local var_8_0 = g_ui.createWidget("PopupMenu")

	var_8_0:setGameMenu(true)
	var_8_0:addOption(tr("Reset Data"), function()
		ImpactAnalyser:reset(false)
	end)
	var_8_0:addOption(tr("Reset All-Time High"), function()
		ImpactAnalyser:setAllTimeHightDps(0)
		ImpactAnalyser:setAllTimeHightHps(0)
	end)
	var_8_0:addOption(tr("Show Session Values"), function()
		return
	end)
	var_8_0:addSeparator()
	var_8_0:addOption(tr("Set DPS target"), function()
		ImpactAnalyser:openTargetConfig(true)
	end)
	var_8_0:addCheckBoxOption(tr("DPS gauge"), function()
		ImpactAnalyser:setDPSGauge(not ImpactAnalyser.window.contentsPanel.targetDpsLabel:isVisible(), true)
	end, "", ImpactAnalyser.window.contentsPanel.targetDpsLabel:isVisible())
	var_8_0:addCheckBoxOption(tr("DPS graph"), function()
		ImpactAnalyser:setDPSGraph(not ImpactAnalyser.window.contentsPanel.dpsGraphBG:isVisible(), true)
	end, "", ImpactAnalyser.window.contentsPanel.dpsGraphBG:isVisible())
	var_8_0:addSeparator()
	var_8_0:addCheckBoxOption(tr("Damage Types"), function()
		ImpactAnalyser:setDamageType(not ImpactAnalyser.window.contentsPanel.damageTypeLabel:isVisible(), true)
	end, "", ImpactAnalyser.window.contentsPanel.damageTypeLabel:isVisible())
	var_8_0:addSeparator()
	var_8_0:addOption(tr("Set HPS target"), function()
		ImpactAnalyser:openTargetConfig(false)
	end)
	var_8_0:addCheckBoxOption(tr("HPS gauge"), function()
		ImpactAnalyser:setHPSGauge(not ImpactAnalyser.window.contentsPanel.targetHpsLabel:isVisible(), true)
	end, "", ImpactAnalyser.window.contentsPanel.targetHpsLabel:isVisible())
	var_8_0:addCheckBoxOption(tr("HPS graph"), function()
		ImpactAnalyser:setHPSGraph(not ImpactAnalyser.window.contentsPanel.hpsGraphBG:isVisible(), true)
	end, "", ImpactAnalyser.window.contentsPanel.hpsGraphBG:isVisible())
	var_8_0:display(arg_8_0)

	return true
end

function ImpactAnalyser.openTargetConfig(arg_19_0, arg_19_1)
	local var_19_0 = configPopupWindow.impactButton

	var_19_0:show()
	var_19_0:setText("Set " .. (arg_19_1 and "DPS" or "HPS") .. " Target")
	var_19_0.contentPanel.dps.target:setText(ImpactAnalyser.targetDPS)
	var_19_0.contentPanel.hps.target:setText(ImpactAnalyser.targetHPS)
	var_19_0.contentPanel.dps:setVisible(arg_19_1)
	var_19_0.contentPanel.hps:setVisible(not arg_19_1)

	function var_19_0.onEnter()
		if arg_19_1 then
			local var_20_0 = var_19_0.contentPanel.dps.target:getText()

			if not var_20_0 or var_20_0 == "" then
				var_20_0 = "1"
			end

			ImpactAnalyser.targetDPS = tonumber(var_20_0)
		else
			local var_20_1 = var_19_0.contentPanel.hps.target:getText()

			if not var_20_1 or var_20_1 == "" then
				var_20_1 = "1"
			end

			ImpactAnalyser.targetHPS = tonumber(var_20_1)
		end

		var_19_0:hide()
	end

	function var_19_0.contentPanel.ok.onClick()
		if arg_19_1 then
			local var_21_0 = var_19_0.contentPanel.dps.target:getText()

			if not var_21_0 or var_21_0 == "" then
				var_21_0 = "1"
			end

			ImpactAnalyser.targetDPS = tonumber(var_21_0)
		else
			local var_21_1 = var_19_0.contentPanel.hps.target:getText()

			if not var_21_1 or var_21_1 == "" then
				var_21_1 = "1"
			end

			ImpactAnalyser.targetHPS = tonumber(var_21_1)
		end

		var_19_0:hide()
	end

	function var_19_0.contentPanel.cancel.onClick()
		var_19_0:hide()
	end
end

function ImpactAnalyser.setDPSGauge(arg_23_0, arg_23_1, arg_23_2)
	ImpactAnalyser.window.contentsPanel.targetDpsLabel:setVisible(arg_23_1)
	ImpactAnalyser.window.contentsPanel.targetDps:setVisible(arg_23_1)
	ImpactAnalyser.window.contentsPanel.dpsBG:setVisible(arg_23_1)
	ImpactAnalyser.window.contentsPanel.dpsLabel:setVisible(arg_23_1)
	ImpactAnalyser.window.contentsPanel.dps:setVisible(arg_23_1)
	ImpactAnalyser.window.contentsPanel.separatorDps:setVisible(arg_23_1)

	ImpactAnalyser.gaugeDPSVisible = arg_23_1

	if arg_23_2 then
		ImpactAnalyser:checkAnchos()
	end
end

function ImpactAnalyser.setDPSGraph(arg_24_0, arg_24_1, arg_24_2)
	ImpactAnalyser.window.contentsPanel.dpsGraphBG:setVisible(arg_24_1)
	ImpactAnalyser.window.contentsPanel.graphDpsPanel:setVisible(arg_24_1)
	ImpactAnalyser.window.contentsPanel.graphHorizontal:setVisible(arg_24_1)
	ImpactAnalyser.window.contentsPanel.separatorGraphHorizontalDps:setVisible(arg_24_1)

	ImpactAnalyser.graphDPSVisible = arg_24_1

	if arg_24_2 then
		ImpactAnalyser:checkAnchos()
	end
end

function ImpactAnalyser.setDamageType(arg_25_0, arg_25_1, arg_25_2)
	ImpactAnalyser.window.contentsPanel.damageTypeLabel:setVisible(arg_25_1)
	ImpactAnalyser.window.contentsPanel.dmgTypes:setVisible(arg_25_1)
	ImpactAnalyser.window.contentsPanel.separatorDmgType:setVisible(arg_25_1)

	ImpactAnalyser.damageTypeVisible = arg_25_1

	if arg_25_2 then
		ImpactAnalyser:checkAnchos()
	end
end

function ImpactAnalyser.setHPSGauge(arg_26_0, arg_26_1, arg_26_2)
	ImpactAnalyser.window.contentsPanel.targetHpsLabel:setVisible(arg_26_1)
	ImpactAnalyser.window.contentsPanel.targetHps:setVisible(arg_26_1)
	ImpactAnalyser.window.contentsPanel.hpsBG:setVisible(arg_26_1)
	ImpactAnalyser.window.contentsPanel.hpsLabelGauge:setVisible(arg_26_1)
	ImpactAnalyser.window.contentsPanel.hps:setVisible(arg_26_1)
	ImpactAnalyser.window.contentsPanel.separatorHps:setVisible(arg_26_1)

	ImpactAnalyser.gaugeHPSVisible = arg_26_1

	if arg_26_2 then
		ImpactAnalyser:checkAnchos()
	end
end

function ImpactAnalyser.setHPSGraph(arg_27_0, arg_27_1, arg_27_2)
	ImpactAnalyser.window.contentsPanel.hpsGraphBG:setVisible(arg_27_1)
	ImpactAnalyser.window.contentsPanel.graphHealPanel:setVisible(arg_27_1)
	ImpactAnalyser.window.contentsPanel.graphHPSHorizontal:setVisible(arg_27_1)

	ImpactAnalyser.graphHPSVisible = arg_27_1

	if arg_27_2 then
		ImpactAnalyser:checkAnchos()
	end
end

function ImpactAnalyser.checkAnchos(arg_28_0)
	if ImpactAnalyser.window.contentsPanel.targetDpsLabel:isVisible() then
		ImpactAnalyser.window.contentsPanel.dpsGraphBG:addAnchor(AnchorTop, "separatorDps", AnchorBottom)
	else
		ImpactAnalyser.window.contentsPanel.dpsGraphBG:addAnchor(AnchorTop, "separatorAllTimeHigh", AnchorBottom)
	end

	if ImpactAnalyser.window.contentsPanel.dpsGraphBG:isVisible() then
		ImpactAnalyser.window.contentsPanel.damageTypeLabel:addAnchor(AnchorTop, "separatorGraphHorizontalDps", AnchorBottom)
	elseif ImpactAnalyser.window.contentsPanel.targetDpsLabel:isVisible() then
		ImpactAnalyser.window.contentsPanel.damageTypeLabel:addAnchor(AnchorTop, "separatorDps", AnchorBottom)
	else
		ImpactAnalyser.window.contentsPanel.damageTypeLabel:addAnchor(AnchorTop, "separatorAllTimeHigh", AnchorBottom)
	end

	if ImpactAnalyser.window.contentsPanel.damageTypeLabel:isVisible() then
		ImpactAnalyser.window.contentsPanel.healingLabel:addAnchor(AnchorTop, "separatorDmgType", AnchorBottom)
	elseif ImpactAnalyser.window.contentsPanel.dpsGraphBG:isVisible() then
		ImpactAnalyser.window.contentsPanel.healingLabel:addAnchor(AnchorTop, "separatorGraphHorizontalDps", AnchorBottom)
	elseif ImpactAnalyser.window.contentsPanel.targetDpsLabel:isVisible() then
		ImpactAnalyser.window.contentsPanel.healingLabel:addAnchor(AnchorTop, "separatorDps", AnchorBottom)
	else
		ImpactAnalyser.window.contentsPanel.healingLabel:addAnchor(AnchorTop, "separatorAllTimeHigh", AnchorBottom)
	end

	if ImpactAnalyser.window.contentsPanel.targetHpsLabel:isVisible() then
		ImpactAnalyser.window.contentsPanel.hpsGraphBG:addAnchor(AnchorTop, "separatorHps", AnchorBottom)
	else
		ImpactAnalyser.window.contentsPanel.hpsGraphBG:addAnchor(AnchorTop, "separatorAllTimeHighHealing", AnchorBottom)
	end
end

function ImpactAnalyser.getAllTimeHightDps(arg_29_0)
	return ImpactAnalyser.allTimeHightDps
end

function ImpactAnalyser.gaugeDPSIsVisible(arg_30_0)
	return ImpactAnalyser.gaugeDPSVisible
end

function ImpactAnalyser.graphDPSIsVisible(arg_31_0)
	return ImpactAnalyser.graphDPSVisible
end

function ImpactAnalyser.gaugeHPSIsVisible(arg_32_0)
	return ImpactAnalyser.gaugeHPSVisible
end

function ImpactAnalyser.graphHPSIsVisible(arg_33_0)
	return ImpactAnalyser.graphHPSVisible
end

function ImpactAnalyser.damageTypeIsVisible(arg_34_0)
	return ImpactAnalyser.damageTypeVisible
end

function ImpactAnalyser.setAllTimeHightDps(arg_35_0, arg_35_1)
	ImpactAnalyser.allTimeHightDps = arg_35_1
end

function ImpactAnalyser.setAllTimeHightHps(arg_36_0, arg_36_1)
	ImpactAnalyser.allTimeHightHps = arg_36_1
end

function ImpactAnalyser.loadConfigJson(arg_37_0)
	local var_37_0 = {
		maxDamageImpact = 0,
		hpsGaugeTargetValue = 1,
		dpsGaugeTargetValue = 1,
		desiredHpsGraphVisible = true,
		desiredHpsGaugeVisible = true,
		desiredDpsGraphVisible = true,
		desiredDpsGaugeVisible = true,
		desiredDamageTypesVisible = true,
		showSessionValues = true,
		maxHealingImpact = 0
	}
	local var_37_1 = g_game.getLocalPlayer()
	local var_37_2 = "/characterdata/" .. var_37_1:getId() .. "/impactanalyser.json"

	if g_resources.fileExists(var_37_2) then
		local var_37_3, var_37_4 = pcall(function()
			return json.decode(g_resources.readFileContents(var_37_2))
		end)

		if not var_37_3 then
			return g_logger.error("Error while reading characterdata file. Details: " .. var_37_4)
		end

		var_37_0 = var_37_4
	end

	ImpactAnalyser:setDPSGauge(var_37_0.desiredDpsGaugeVisible, false)
	ImpactAnalyser:setDPSGraph(var_37_0.desiredDpsGraphVisible, false)
	ImpactAnalyser:setDamageType(var_37_0.desiredDamageTypesVisible, false)
	ImpactAnalyser:setHPSGauge(var_37_0.desiredHpsGaugeVisible, false)
	ImpactAnalyser:setHPSGraph(var_37_0.desiredHpsGraphVisible, false)

	ImpactAnalyser.allTimeHightDps = var_37_0.maxDamageImpact
	ImpactAnalyser.allTimeHightHps = var_37_0.maxHealingImpact
	ImpactAnalyser.targetDPS = var_37_0.dpsGaugeTargetValue or 1
	ImpactAnalyser.targetHPS = var_37_0.hpsGaugeTargetValue or 1

	ImpactAnalyser:checkAnchos()
end

function ImpactAnalyser.saveConfigJson(arg_39_0)
	local function var_39_0(arg_40_0)
		if arg_40_0 == math.huge or arg_40_0 == -math.huge or type(arg_40_0) ~= "number" then
			return 0
		end

		return arg_40_0
	end

	local var_39_1 = {
		showSessionValues = true,
		desiredDamageTypesVisible = ImpactAnalyser:damageTypeIsVisible(),
		desiredDpsGaugeVisible = ImpactAnalyser:gaugeDPSIsVisible(),
		desiredDpsGraphVisible = ImpactAnalyser:graphDPSIsVisible(),
		desiredHpsGaugeVisible = ImpactAnalyser:gaugeHPSIsVisible(),
		desiredHpsGraphVisible = ImpactAnalyser:graphHPSIsVisible(),
		dpsGaugeTargetValue = var_39_0(ImpactAnalyser.targetDPS),
		hpsGaugeTargetValue = var_39_0(ImpactAnalyser.targetHPS),
		maxDamageImpact = var_39_0(ImpactAnalyser.allTimeHightDps),
		maxHealingImpact = var_39_0(ImpactAnalyser.allTimeHightHps)
	}

	if not LoadedPlayer:isLoaded() then
		return
	end

	local var_39_2 = "/characterdata/" .. LoadedPlayer:getId() .. "/impactanalyser.json"
	local var_39_3, var_39_4 = pcall(function()
		return json.encode(var_39_1, 2)
	end)

	if not var_39_3 then
		return g_logger.error("Error while saving profile ImpactAnalyzer data. Data won't be saved. Details: " .. var_39_4)
	end

	if var_39_4:len() > 104857600 then
		return g_logger.error("Something went wrong, file is above 100MB, won't be saved")
	end

	g_resources.writeFileContents(var_39_2, var_39_4)
end
