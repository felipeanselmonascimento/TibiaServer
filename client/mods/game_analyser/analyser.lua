analyserMiniWindow = nil

if not configPopupWindow then
	configPopupWindow = {}
end

openedWindows = {}

local var_0_0 = {
	dropButton = "styles/droptracker",
	bossButton = "styles/boss",
	xpButton = "styles/xp",
	miscButton = "styles/misc",
	damageButton = "styles/input",
	impactButton = "styles/impact",
	supplyButton = "styles/supply",
	lootButton = "styles/loot",
	huntingButton = "styles/hunting",
	partyButton = "styles/partyhunt"
}

function init()
	analyserMiniWindow = g_ui.loadUI("analyser", m_interface.getRightPanel())

	analyserMiniWindow:disableResize()
	analyserMiniWindow:close()
	analyserMiniWindow:setup()

	configPopupWindow.lootButton = g_ui.displayUI("styles/lootTarget")

	configPopupWindow.lootButton:hide()

	configPopupWindow.impactButton = g_ui.displayUI("styles/dpshpsTarget")

	configPopupWindow.impactButton:hide()

	configPopupWindow.xpButton = g_ui.displayUI("styles/xpTarget")

	configPopupWindow.xpButton:hide()

	configPopupWindow.dropButton = g_ui.displayUI("styles/dropTarget")

	configPopupWindow.dropButton:hide()

	huntingButton = analyserMiniWindow:recursiveGetChildById("huntingButton")
	lootButton = analyserMiniWindow:recursiveGetChildById("lootButton")
	supplyButton = analyserMiniWindow:recursiveGetChildById("supplyButton")
	impactButton = analyserMiniWindow:recursiveGetChildById("impactButton")
	damageButton = analyserMiniWindow:recursiveGetChildById("damageButton")
	xpButton = analyserMiniWindow:recursiveGetChildById("xpButton")
	dropButton = analyserMiniWindow:recursiveGetChildById("dropButton")
	partyButton = analyserMiniWindow:recursiveGetChildById("partyButton")
	bossButton = analyserMiniWindow:recursiveGetChildById("bossButton")
	miscButton = analyserMiniWindow:recursiveGetChildById("miscButton")

	for iter_1_0, iter_1_1 in pairs(var_0_0) do
		openedWindows[iter_1_0] = g_ui.loadUI(iter_1_1, m_interface.getRightPanel())

		if openedWindows[iter_1_0] then
			openedWindows[iter_1_0]:setup()

			openedWindows[iter_1_0].closeButton.onClick = function()
				toggleAnalysers(iter_1_0)
			end

			openedWindows[iter_1_0]:close()
			openedWindows[iter_1_0]:getChildById("miniwindowScrollBar"):mergeStyle({
				["$!on"] = {}
			})
		end
	end

	HuntingAnalyser:create()
	HuntingAnalyser:updateWindow()
	LootAnalyser:create()
	LootAnalyser:updateWindow()
	SupplyAnalyser:create()
	SupplyAnalyser:updateWindow()
	ImpactAnalyser:create()
	ImpactAnalyser:updateWindow()
	InputAnalyser:create()
	InputAnalyser:updateWindow()
	XPAnalyser:create()
	XPAnalyser:updateWindow()
	DropTrackerAnalyser:create()
	DropTrackerAnalyser:updateWindow()
	PartyHuntAnalyser:create()
	PartyHuntAnalyser:updateWindow()
	BossCooldown:create()
	BossCooldown:updateWindow()
	MiscAnalyzer:create()
	MiscAnalyzer:updateWindow()
	connect(g_game, {
		onGameStart = onlineAnalyser,
		onGameEnd = offlineAnalyser,
		onSupplyTracker = onSupplyTracker,
		onLootStats = onLootStats,
		onImpactTracker = onImpactTracker,
		onKillTracker = onKillTracker,
		onPartyAnalyzer = onPartyAnalyzer,
		onBossCooldown = onBossCooldown,
		onUpdateExperience = onUpdateExperience,
		onCharmActivated = onCharmActivated,
		onImbuementActivated = onImbuementActivated,
		onSpecialSkillActivated = onSpecialSkillActivated
	})
	connect(LocalPlayer, {
		onExperienceChange = onExperienceChange,
		onLevelChange = onLevelChange,
		onPartyMembersChange = onPartyMembersChange
	})
	connect(Creature, {
		onShieldChange = onShieldChange
	})
end

function terminate()
	if analyserMiniWindow then
		analyserMiniWindow:destroy()

		analyserMiniWindow = nil
	end

	for iter_3_0, iter_3_1 in pairs(openedWindows) do
		iter_3_1:destroy()
	end

	openedWindows = {}

	for iter_3_2, iter_3_3 in pairs(configPopupWindow) do
		iter_3_3:destroy()
	end

	configPopupWindow = {}

	disconnect(g_game, {
		onGameStart = onlineAnalyser,
		onGameEnd = offlineAnalyser,
		onSupplyTracker = onSupplyTracker,
		onLootStats = onLootStats,
		onImpactTracker = onImpactTracker,
		onKillTracker = onKillTracker,
		onPartyAnalyzer = onPartyAnalyzer,
		onBossCooldown = onBossCooldown,
		onUpdateExperience = onUpdateExperience,
		onCharmActivated = onCharmActivated,
		onImbuementActivated = onImbuementActivated,
		onSpecialSkillActivated = onSpecialSkillActivated
	})
	disconnect(LocalPlayer, {
		onExperienceChange = onExperienceChange,
		onLevelChange = onLevelChange,
		onPartyMembersChange = onPartyMembersChange
	})
	disconnect(Creature, {
		onShieldChange = onShieldChange
	})
end

function startNewSession(arg_4_0)
	HuntingAnalyser:reset()

	if arg_4_0 then
		HuntingAnalyser:loadConfigJson()
	end

	HuntingAnalyser:updateWindow(true)
	LootAnalyser:reset()
	LootAnalyser:updateWindow(true, true)
	SupplyAnalyser:reset()
	SupplyAnalyser:updateWindow(true, true)
	ImpactAnalyser:reset()

	if arg_4_0 then
		ImpactAnalyser:loadConfigJson()
	end

	ImpactAnalyser:updateWindow(true)
	InputAnalyser:reset()

	if arg_4_0 then
		InputAnalyser:loadConfigJson()
	end

	InputAnalyser:updateWindow(true)
	XPAnalyser:reset()

	if arg_4_0 then
		XPAnalyser:loadConfigJson()
	end

	XPAnalyser:updateWindow(true)
	DropTrackerAnalyser:reset(arg_4_0)

	if arg_4_0 then
		DropTrackerAnalyser:loadConfigJson()
	end

	DropTrackerAnalyser:updateWindow(true)
	MiscAnalyzer:reset()
	MiscAnalyzer:resetSessionData()
	MiscAnalyzer:updateWindow(true)
	PartyHuntAnalyser:reset()
	PartyHuntAnalyser:updateWindow(true, true)
	PartyHuntAnalyser:startEvent()
	ControllerAnalyser:startEvent()
end

function onlineAnalyser()
	startNewSession(true)
	loadGainAndWastConfigJson()
end

function offlineAnalyser()
	HuntingAnalyser:saveConfigJson()
	ImpactAnalyser:saveConfigJson()
	InputAnalyser:saveConfigJson()
	XPAnalyser:saveConfigJson()
	DropTrackerAnalyser:saveConfigJson()
	saveGainAndWastConfigJson()

	BossCooldown.cooldown = {}
end

function toggle()
	if analyserMiniWindow:isVisible() then
		analyserMiniWindow:close()
		modules.game_sidebuttons.setButtonVisible("analyticsSelectorWidget", false)

		analyserMiniWindow.isOpen = false
	else
		analyserMiniWindow:open()

		if m_interface.addToPanels(analyserMiniWindow) then
			analyserMiniWindow:getParent():moveChildToIndex(analyserMiniWindow, #analyserMiniWindow:getParent():getChildren())
			modules.game_sidebuttons.setButtonVisible("analyticsSelectorWidget", true)

			analyserMiniWindow.isOpen = true
		end
	end
end

function hide()
	analyserMiniWindow:close()

	analyserMiniWindow.isOpen = false

	modules.game_sidebuttons.setButtonVisible("analyticsSelectorWidget", false)
end

function onOpen()
	analyserMiniWindow:setHeight(247)

	analyserMiniWindow.isOpen = true
end

function show()
	analyserMiniWindow:open()

	analyserMiniWindow.isOpen = true

	modules.game_sidebuttons.setButtonVisible("analyticsSelectorWidget", true)
end

function toggleAnalysers(arg_11_0)
	local var_11_0 = analyserMiniWindow:recursiveGetChildById(arg_11_0)
	local var_11_1 = openedWindows[arg_11_0]

	if not var_11_1 then
		return
	end

	if var_11_1:isVisible() then
		var_11_1:close()

		var_11_1.isOpen = false

		var_11_0:setOn(false)

		if arg_11_0 == "bossButton" then
			toggleBossCDFocus(false)
		end
	else
		var_11_1.isOpen = true

		var_11_1:open()

		if arg_11_0 == "impactButton" then
			ImpactAnalyser:checkAnchos()
		elseif arg_11_0 == "damageButton" then
			InputAnalyser:checkAnchos()
		elseif arg_11_0 == "xpButton" then
			XPAnalyser:checkAnchos()
		elseif arg_11_0 == "bossButton" then
			toggleBossCDFocus(false)
			var_11_1:focus()
		elseif arg_11_0 == "xpAnalyser" then
			XPAnalyser:checkAnchos()
		end

		if m_interface.addToPanels(var_11_1) then
			var_11_1:getParent():moveChildToIndex(var_11_1, #var_11_1:getParent():getChildren())
			var_11_0:setOn(true)
		end
	end
end

function onExperienceChange(arg_12_0, arg_12_1)
	HuntingAnalyser:setupStartExp(arg_12_1)
	XPAnalyser:setupStartExp(arg_12_1)
end

function onUpdateExperience(arg_13_0, arg_13_1)
	HuntingAnalyser:addRawXPGain(arg_13_0)
	HuntingAnalyser:addXpGain(arg_13_1)
	XPAnalyser:addRawXPGain(arg_13_0)
	XPAnalyser:addXpGain(arg_13_1)
end

function onLootStats(arg_14_0, arg_14_1)
	HuntingAnalyser:addLootedItems(arg_14_0, arg_14_1)
	LootAnalyser:addLootedItems(arg_14_0, arg_14_1)
end

function onSupplyTracker(arg_15_0)
	HuntingAnalyser:addSuppliesItems(arg_15_0)
	SupplyAnalyser:addSuppliesItems(arg_15_0)
end

function onImpactTracker(arg_16_0, arg_16_1, arg_16_2, arg_16_3)
	if arg_16_0 == ANALYZER_HEAL then
		HuntingAnalyser:addHealing(arg_16_1)
		ImpactAnalyser:addHealing(arg_16_1)
	elseif arg_16_0 == ANALYZER_DAMAGE_DEALT then
		HuntingAnalyser:addDealDamage(arg_16_1)
		ImpactAnalyser:addDealDamage(arg_16_1, arg_16_2)
	elseif arg_16_0 == ANALYZER_DAMAGE_RECEIVED then
		InputAnalyser:addInputDamage(arg_16_1, arg_16_2, arg_16_3)
	end
end

function onKillTracker(arg_17_0, arg_17_1, arg_17_2)
	HuntingAnalyser:addMonsterKilled(arg_17_0)
	DropTrackerAnalyser:checkMonsterKilled(arg_17_0, arg_17_1, arg_17_2)
end

function loadGainAndWastConfigJson()
	local var_18_0 = {
		gainGaugeTarget = 0,
		wasteGraphVisible = true,
		wasteGaugeVisible = true,
		wasteGaugeTarget = 0,
		gainGraphVisible = true,
		gainGaugeVisible = true
	}

	if not LoadedPlayer:isLoaded() then
		return
	end

	local var_18_1 = "/characterdata/" .. LoadedPlayer:getId() .. "/gainandwaste.json"

	if g_resources.fileExists(var_18_1) then
		local var_18_2, var_18_3 = pcall(function()
			return json.decode(g_resources.readFileContents(var_18_1))
		end)

		if not var_18_2 then
			return g_logger.error("Error while reading characterdata file. Details: " .. var_18_3)
		end

		var_18_0 = var_18_3
	end

	LootAnalyser:setLootPerHourGauge(var_18_0.gainGaugeVisible)
	LootAnalyser:setLootPerHourGraph(var_18_0.gainGraphVisible)
	LootAnalyser:setTarget(var_18_0.gainGaugeTarget)
	SupplyAnalyser:setSupplyPerHourGauge(var_18_0.wasteGaugeVisible)
	SupplyAnalyser:setSupplyPerHourGraph(var_18_0.wasteGraphVisible)
	SupplyAnalyser:setTarget(var_18_0.wasteGaugeTarget)
end

function saveGainAndWastConfigJson()
	if not LoadedPlayer:isLoaded() then
		return
	end

	local var_20_0 = {
		gainGaugeTarget = LootAnalyser:getTarget(),
		gainGaugeVisible = LootAnalyser:gaugeIsVisible(),
		gainGraphVisible = LootAnalyser:graphIsVisible(),
		wasteGaugeTarget = SupplyAnalyser:getTarget(),
		wasteGaugeVisible = SupplyAnalyser:gaugeIsVisible(),
		wasteGraphVisible = SupplyAnalyser:graphIsVisible()
	}
	local var_20_1 = "/characterdata/" .. LoadedPlayer:getId() .. "/gainandwaste.json"
	local var_20_2, var_20_3 = pcall(function()
		return json.encode(var_20_0, 2)
	end)

	if not var_20_2 then
		return g_logger.error("Error while saving profile Analyzer data. Data won't be saved. Details: " .. var_20_3)
	end

	if var_20_3:len() > 104857600 then
		return g_logger.error("Something went wrong, file is above 100MB, won't be saved")
	end

	g_resources.writeFileContents(var_20_1, var_20_3)
end

function checkNumber(arg_22_0, arg_22_1)
	local var_22_0 = tonumber(arg_22_1)

	if (not var_22_0 or var_22_0 < 0) and #arg_22_1 > 1 then
		arg_22_0:setText("0", false)
	end
end

function onLevelChange(arg_23_0, arg_23_1, arg_23_2)
	XPAnalyser:setupLevel(arg_23_1, arg_23_2)
end

function managerDropTracker(arg_24_0, arg_24_1)
	DropTrackerAnalyser:managerDropItem(arg_24_0, arg_24_1)
end

function isInDropTracker(arg_25_0)
	return DropTrackerAnalyser:isInDropTracker(arg_25_0)
end

function onPartyAnalyzer(arg_26_0, arg_26_1, arg_26_2, arg_26_3, arg_26_4)
	PartyHuntAnalyser:onPartyAnalyzer(arg_26_0, arg_26_1, arg_26_2, arg_26_3, arg_26_4)
end

-- Ponte do 0xBD (2026-08-27): o nosso C++ entrega so' {bossRaceId, cooldownTime}
-- e a tela espera posicional {bossId, cooldown, name, outfit} (no client oficial
-- e no do RubinOT o C++ resolve nome+outfit). Semantica do widget oficial: a
-- lista do 0xBD JA E' "bosses que voce matou pelo menos uma vez" (o kv
-- boss.cooldown fica mesmo expirado -> "No Cooldown"), e os 4 Nemesis especiais
-- aparecem sempre. Nome/outfit vem do staticdata (g_things.getMonsterList).
-- "Ferumbras Mortal Shell" no staticdata 15.25 da CipSoft chama "Ascending
-- Ferumbras" (raceId 1204); 1969 e' o Goshnar's Megalomania (o datapack do
-- Canary poe 1969 no ferumbras_mortal_shell.lua por engano, herdado do upstream)
local BOSS_COOLDOWN_NEMESIS = {
	["ascending ferumbras"] = true,
	["goshnar's megalomania"] = true,
	["the last lore keeper"] = true,
	["world devourer"] = true
}

function onBossCooldown(arg_27_0)
	local var_27_0 = g_things.getMonsterList()
	local var_27_1 = {}

	for iter_27_0, iter_27_1 in ipairs(arg_27_0 or {}) do
		local var_27_2 = iter_27_1.bossRaceId or iter_27_1[1]
		local var_27_3 = iter_27_1.cooldownTime or iter_27_1[2]

		if var_27_2 then
			var_27_1[var_27_2] = var_27_3
		end
	end

	-- os 4 Nemesis fixos entram mesmo sem kill (cooldown 0 = "No Cooldown")
	for iter_27_2, iter_27_3 in pairs(var_27_0) do
		if BOSS_COOLDOWN_NEMESIS[tostring(iter_27_3[1]):lower()] and not var_27_1[iter_27_2] then
			var_27_1[iter_27_2] = 0
		end
	end

	local var_27_4 = {}

	for iter_27_4, iter_27_5 in pairs(var_27_1) do
		local var_27_6 = var_27_0[iter_27_4]

		if var_27_6 then
			var_27_4[#var_27_4 + 1] = {
				iter_27_4,
				iter_27_5,
				var_27_6[1],
				{
					type = var_27_6[2],
					auxType = var_27_6[3],
					head = var_27_6[4],
					body = var_27_6[5],
					legs = var_27_6[6],
					feet = var_27_6[7],
					addons = var_27_6[8]
				}
			}
		else
			g_logger.warning("[BossCooldown]: raceId " .. tostring(iter_27_4) .. " sem ficha no staticdata")
		end
	end

	BossCooldown:setupCooldown(var_27_4)
end

function onCloseMiniWindow(arg_28_0)
	arg_28_0.isOpen = false
end

function onPlayerLoad()
	return
end

function onPlayerUnload()
	return
end

function moveAnalyser(arg_31_0, arg_31_1, arg_31_2)
	analyserMiniWindow:setParent(arg_31_0)
	analyserMiniWindow:open()

	if arg_31_2 then
		analyserMiniWindow:setHeight(arg_31_1)
		analyserMiniWindow:minimize()
	else
		if arg_31_1 < 247 then
			arg_31_1 = 247
		end

		analyserMiniWindow:maximize()
		analyserMiniWindow:setHeight(arg_31_1)
	end

	return analyserMiniWindow
end

function moveChildAnalyser(arg_32_0, arg_32_1, arg_32_2, arg_32_3)
	local var_32_0 = {
		xpAnalyser = "xpButton",
		miscAnalyzer = "miscButton",
		wasteAnalyser = "supplyButton",
		partyHuntAnalyser = "partyButton",
		lootAnalyser = "lootButton",
		impactAnalyser = "impactButton",
		huntingSessionAnalyser = "huntingButton",
		lootTracker = "dropButton",
		damageInputAnalyser = "damageButton",
		bossCooldowns = "bossButton"
	}
	local var_32_1 = openedWindows[var_32_0[arg_32_0]]

	if var_32_1 then
		var_32_1:setParent(arg_32_1)
		var_32_1:open()

		if arg_32_3 then
			var_32_1:setHeight(arg_32_2)
			var_32_1:minimize()
		else
			var_32_1:maximize()
			var_32_1:setHeight(arg_32_2)
		end

		if arg_32_0 == "xpAnalyser" then
			XPAnalyser:checkAnchos()
		end

		local var_32_2 = analyserMiniWindow:recursiveGetChildById(var_32_0[arg_32_0])

		if var_32_2 then
			var_32_2:setOn(true)
		end
	end

	return var_32_1
end

function onCharmActivated(arg_33_0)
	MiscAnalyzer:onCharmActivated(arg_33_0)
end

function onImbuementActivated(arg_34_0, arg_34_1)
	MiscAnalyzer:onImbuementActivated(arg_34_0, arg_34_1)
end

function onSpecialSkillActivated(arg_35_0)
	MiscAnalyzer:onSpecialSkillActivated(arg_35_0)
end
