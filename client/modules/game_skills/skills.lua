skillsWindow = nil
storeXPButton = nil

local var_0_0
local var_0_1 = 0
local var_0_2
local var_0_3
local var_0_4
local var_0_5
local var_0_6

skillWidgetsOptions = {}

local var_0_7 = {
	[0] = "Fist",
	"Club",
	"Sword",
	"Axe",
	"Distance",
	"Shielding",
	"Fishing",
	"Critical Chance",
	"Critical Damage",
	"Life Leech Chance",
	"Life Leech Amount",
	"Mana Leech Chance",
	"Mana Leech Amount",
	"Magic Level"
}
local var_0_8 = {
	[0] = "Physical",
	"Fire",
	"Earth",
	"Energy",
	"Ice",
	"Holy",
	"Death",
	"Healing",
	"Drowning",
	"Life Drain",
	"Mana Drain",
	"Agony"
}
local var_0_9 = {
	EDOUBLE_EXP = 8,
	EWEAPON_PROFICIENCY = 7,
	EMANA_LEECH = 6,
	EEXTRA_SKILL = 5,
	EOVERLOAD_FORGE = 4,
	EDOUBLE_REGEN = 3,
	EDOUBLE_SKILL = 2,
	EEXP_BOOST = 1,
	ENONE = 0,
	EEXTRA_DEALLESSBUFF = 108,
	EEXTRA_HEALPOTIONS = 107,
	EEXTRA_GLOBAL_HEALPOTIONS = 106,
	EEXTRA_GLOBAL_BOSS_DEBUFF = 105,
	EEXTRA_GLOBAL_EXERCISE = 104,
	EEXTRA_GLOBAL_RAPID_RESPAWN = 103,
	EEXTRA_GLOBAL_EXALTATION = 102,
	EEXTRA_GLOBAL_REGEN = 101,
	EEXTRA_CRITICAL = 10,
	EEXTRA_LIFELEECH = 9,
	ELAST_PLAYER = EEXTRA_CRITICAL,
	ELAST = EEXTRA_DEALLESSBUFF
}
local var_0_10 = {
	[var_0_9.EDOUBLE_SKILL] = "Double Skill",
	[var_0_9.EDOUBLE_REGEN] = "Double Regeneration",
	[var_0_9.EEXTRA_DEALLESSBUFF] = "Deal %d%% more and take %d%% less damage from monsters.",
	[var_0_9.EOVERLOAD_FORGE] = "Exaltation Overload effect remains active.",
	[var_0_9.EEXTRA_SKILL] = "+%d extra skill %s fighting is active",
	[var_0_9.EEXTRA_GLOBAL_REGEN] = "Global Fast Regeneration bonus is active.",
	[var_0_9.EEXTRA_GLOBAL_EXALTATION] = "Global Exaltation Overload bonus is active.",
	[var_0_9.EEXTRA_GLOBAL_RAPID_RESPAWN] = "Global Fast Respawn bonus is active.",
	[var_0_9.EEXTRA_GLOBAL_BOSS_DEBUFF] = "Archon Crimsonevil debuff active.",
	[var_0_9.EEXTRA_GLOBAL_EXERCISE] = "Global Fast Exercise Weapon bonus is active.",
	[var_0_9.EEXTRA_GLOBAL_HEALPOTIONS] = "Health, mana and spirit potions heal you %d%% more.",
	[var_0_9.EEXTRA_HEALPOTIONS] = "Health, mana and spirit potions heal you %d%% more.",
	[var_0_9.EEXP_BOOST] = "Gain %d%% more experience from all monsters.",
	[var_0_9.EEXTRA_LIFELEECH] = "Life leech effects are 10% stronger.",
	[var_0_9.EEXTRA_CRITICAL] = "+10% critical hit chance and +10% critical hit damage.",
	[var_0_9.EMANA_LEECH] = "Mana leech and Life leech effects are 10% stronger.",
	[var_0_9.EWEAPON_PROFICIENCY] = "Weapon Proficiency experience is multiplied by 2",
	[var_0_9.EDOUBLE_EXP] = "Double Experience"
}
local var_0_11 = {
	TPLAYER_WEAPON_PROFICIENCY_EXP = 12,
	TPLAYER_GLOBAL_RAPID_RESPAWN = 11,
	TPLAYER_GLOBAL_EXALTATION = 10,
	TPLAYER_GLOBAL_REGEN = 9,
	TPLAYER_GREATER_EXPERIENCE_BOOST = 8,
	TPLAYER_CRITICAL_BOOST = 7,
	TPLAYER_LIFELEECH_BOOST = 6,
	TPLAYER_EXALTATION_OVERLOAD = 5,
	TPLAYER_MANALEECH_BOOST = 4,
	TPLAYER_EXPERIENCE_BOOST = 3,
	TPLAYER_STRENGHT_BOOST = 2,
	TPLAYER_POTION_BOOST = 1,
	TPLAYER_BONUS_NONE = 0,
	TPLAYER_BONUS_LAST = TPLAYER_WEAPON_PROFICIENCY_EXP
}
local var_0_12 = {
	[var_0_11.TPLAYER_EXPERIENCE_BOOST] = "15% bonus on all experience gained",
	[var_0_11.TPLAYER_WEAPON_PROFICIENCY_EXP] = "Weapon Proficiency experience is multiplied by 2",
	[var_0_11.TPLAYER_STRENGHT_BOOST] = "10% increased damage dealt and 10% reduced damage taken (monsters only)",
	[var_0_11.TPLAYER_MANALEECH_BOOST] = "10% bonus to mana leech when applied",
	[var_0_11.TPLAYER_EXALTATION_OVERLOAD] = "Exaltation Overload effect applied to your character"
}

function init()
	connect(LocalPlayer, {
		onExperienceChange = onExperienceChange,
		onLevelChange = onLevelChange,
		onHealthChange = onHealthChange,
		onManaChange = onManaChange,
		onSoulChange = onSoulChange,
		onFreeCapacityChange = onFreeCapacityChange,
		onTotalCapacityChange = onTotalCapacityChange,
		onBaseCapacityChange = onBaseCapacityChange,
		onStaminaChange = onStaminaChange,
		onOfflineTrainingChange = onOfflineTrainingChange,
		onRegenerationChange = onRegenerationChange,
		onSpeedChange = onSpeedChange,
		onBaseSpeedChange = onBaseSpeedChange,
		onMagicLevelChange = onMagicLevelChange,
		onBaseMagicLevelChange = onBaseMagicLevelChange,
		onSkillChange = onSkillChange,
		onBaseSkillChange = onBaseSkillChange,
		onUpdateGainRate = onUpdateGainRate,
		onExpBoostChange = onExpBoostChange,
		onUpdateOffenceStats = onUpdateOffenceStats,
		onUpdateDefenceStats = onUpdateDefenceStats,
		onUpdateMiscStats = onUpdateMiscStats,
		onTemporaryBonusChange = onTemporaryBonusChange,
		onBattlePassBonusChange = onBattlePassBonusChange,
		onEventBonusChange = onEventBonusChange,
		onMagicBoostChange = onMagicBoostChange
	})
	connect(g_game, {
		onGameStart = onGameStart,
		onGameEnd = offline
	})

	skillsWindow = g_ui.loadUI("skills")
	storeXPButton = skillsWindow:recursiveGetChildById("boostButton")
	skillsWindow.onMaximize = refreshMaxHeight

	skillsWindow:hide()
	skillsWindow:getChildById("miniwindowScrollBar"):mergeStyle({
		["$!on"] = {}
	})

	function skillsWindow.onMouseRelease(arg_2_0, arg_2_1, arg_2_2)
		if arg_2_2 == MouseRightButton then
			showSkillsPopUp(arg_2_1)
		end
	end

	refresh()
	skillsWindow:setup()
end

function terminate()
	if var_0_3 then
		removeEvent(var_0_3)

		var_0_3 = nil
	end

	if var_0_4 then
		removeEvent(var_0_4)

		var_0_4 = nil
	end

	if var_0_2 then
		removeEvent(var_0_2)

		var_0_2 = nil
	end

	disconnect(LocalPlayer, {
		onExperienceChange = onExperienceChange,
		onLevelChange = onLevelChange,
		onHealthChange = onHealthChange,
		onManaChange = onManaChange,
		onSoulChange = onSoulChange,
		onFreeCapacityChange = onFreeCapacityChange,
		onTotalCapacityChange = onTotalCapacityChange,
		onBaseCapacityChange = onBaseCapacityChange,
		onStaminaChange = onStaminaChange,
		onOfflineTrainingChange = onOfflineTrainingChange,
		onRegenerationChange = onRegenerationChange,
		onSpeedChange = onSpeedChange,
		onBaseSpeedChange = onBaseSpeedChange,
		onMagicLevelChange = onMagicLevelChange,
		onBaseMagicLevelChange = onBaseMagicLevelChange,
		onSkillChange = onSkillChange,
		onBaseSkillChange = onBaseSkillChange,
		onUpdateGainRate = onUpdateGainRate,
		onExpBoostChange = onExpBoostChange,
		onUpdateOffenceStats = onUpdateOffenceStats,
		onUpdateDefenceStats = onUpdateDefenceStats,
		onUpdateMiscStats = onUpdateMiscStats,
		onTemporaryBonusChange = onTemporaryBonusChange,
		onBattlePassBonusChange = onBattlePassBonusChange,
		onEventBonusChange = onEventBonusChange,
		onMagicBoostChange = onMagicBoostChange
	})
	disconnect(g_game, {
		onGameStart = onGameStart,
		onGameEnd = offline
	})
	skillsWindow:destroy()
end

function expForLevel(arg_4_0)
	return math.floor(50 * arg_4_0 * arg_4_0 * arg_4_0 / 3 - 100 * arg_4_0 * arg_4_0 + 850 * arg_4_0 / 3 - 200)
end

function expToAdvance(arg_5_0, arg_5_1)
	return expForLevel(arg_5_0 + 1) - arg_5_1
end

function resetSkillColor(arg_6_0)
	local var_6_0 = skillsWindow:recursiveGetChildById(arg_6_0)

	if not var_6_0 then
		return
	end

	var_6_0:getChildById("value"):setColor("#bbbbbb")
end

function toggleSkill(arg_7_0, arg_7_1)
	local var_7_0 = skillsWindow:recursiveGetChildById(arg_7_0)

	if not var_7_0 then
		return
	end

	var_7_0:setVisible(arg_7_1)
	refreshMaxHeight()
end

function showOrHidePercentBar(arg_8_0)
	if arg_8_0 then
		local var_8_0 = skillsWindow:recursiveGetChildById(arg_8_0)
		local var_8_1 = var_8_0:getChildById("percent")
		local var_8_2 = var_8_0:getChildById("skillIcon")
		local var_8_3 = not var_8_1:isVisible()

		var_8_1:setVisible(var_8_3)

		if var_8_3 then
			var_8_0:setHeight(21)

			for iter_8_0, iter_8_1 in pairs(skillWidgetsOptions.invisibleProgressBars) do
				if iter_8_1 == arg_8_0 then
					table.remove(skillWidgetsOptions.invisibleProgressBars, iter_8_0)

					break
				end
			end
		else
			var_8_0:setHeight(14)
			table.insert(skillWidgetsOptions.invisibleProgressBars, arg_8_0)
		end

		if var_8_2 then
			var_8_2:setVisible(var_8_3)
		end

		refreshMaxHeight()

		return
	end

	local var_8_4 = {
		"level",
		"stamina",
		"offlineTraining",
		"magiclevel"
	}

	for iter_8_2 = Skill.Fist, Skill.Fishing do
		table.insert(var_8_4, "skillId" .. iter_8_2)
	end

	local var_8_5 = #skillWidgetsOptions.invisibleProgressBars == 0

	for iter_8_3, iter_8_4 in pairs(var_8_4) do
		local var_8_6 = skillsWindow:recursiveGetChildById(iter_8_4)
		local var_8_7 = var_8_6:getChildById("percent")
		local var_8_8 = var_8_6:getChildById("skillIcon")

		if var_8_8 then
			var_8_8:setVisible(not var_8_5)
		end

		if var_8_5 then
			var_8_7:setVisible(false)
			var_8_6:setHeight(14)
			table.insert(skillWidgetsOptions.invisibleProgressBars, iter_8_4)
		else
			var_8_7:setVisible(true)
			var_8_6:setHeight(21)

			for iter_8_5, iter_8_6 in pairs(skillWidgetsOptions.invisibleProgressBars) do
				if iter_8_6 == iter_8_4 then
					table.remove(skillWidgetsOptions.invisibleProgressBars, iter_8_5)

					break
				end
			end
		end
	end

	refreshMaxHeight()
end

function updateVisblePercentBar()
	for iter_9_0 = Skill.Fist, Skill.Fishing do
		local var_9_0 = "skillId" .. iter_9_0
		local var_9_1 = skillsWindow:recursiveGetChildById(var_9_0)
		local var_9_2 = var_9_1:getChildById("percent")
		local var_9_3 = var_9_1:getChildById("skillIcon")

		if table.find(skillWidgetsOptions.invisibleProgressBars, var_9_0) == nil then
			var_9_2:setVisible(true)
			var_9_1:setHeight(21)

			if var_9_3 then
				var_9_3:setVisible(true)
			end
		else
			var_9_2:setVisible(false)
			var_9_1:setHeight(14)

			if var_9_3 then
				var_9_3:setVisible(false)
			end
		end
	end
end

function resetPercentVisibility()
	local var_10_0 = {
		"level",
		"stamina",
		"offlineTraining",
		"magiclevel"
	}

	for iter_10_0 = Skill.Fist, Skill.Fishing do
		table.insert(var_10_0, "skillId" .. iter_10_0)
	end

	for iter_10_1, iter_10_2 in pairs(var_10_0) do
		local var_10_1 = skillsWindow:recursiveGetChildById(iter_10_2)

		var_10_1:getChildById("percent"):setVisible(true)
		var_10_1:setHeight(21)
	end
end

function getContentPanelHeight()
	local var_11_0 = 0
	local var_11_1 = skillsWindow:recursiveGetChildById("contentsPanel")

	if not var_11_1 then
		return 0
	end

	for iter_11_0, iter_11_1 in pairs(var_11_1:getChildren()) do
		if iter_11_1:isVisible() then
			var_11_0 = var_11_0 + iter_11_1:getHeight()

			if iter_11_1:getMarginTop() > 0 then
				var_11_0 = var_11_0 + iter_11_1:getMarginTop()
			end

			if iter_11_1:getId() == "miscPanel" and iter_11_1:getMarginBottom() > 0 then
				var_11_0 = var_11_0 + iter_11_1:getMarginBottom() + 8
			end
		end
	end

	return var_11_0
end

function refreshMaxHeight()
	if var_0_2 then
		return
	end

	var_0_2 = addEvent(function()
		var_0_2 = nil

		local var_13_0 = skillsWindow:recursiveGetChildById("contentsPanel")

		if not var_13_0 or not var_13_0:isVisible() then
			return
		end

		skillsWindow:setContentMaximumHeight(math.max(125, getContentPanelHeight() + 6))
	end)
end

function showSkillsPopUp(arg_14_0)
	local var_14_0 = g_ui.createWidget("PopupMenu")

	var_14_0:setGameMenu(true)
	var_14_0:addOption(tr("Reset Experience Counter"), function()
		g_game.getLocalPlayer().expSpeed = 0
	end)
	var_14_0:addSeparator()
	var_14_0:addCheckBoxOption(tr("Level"), function()
		showOrHidePercentBar("level")
	end, "", table.find(skillWidgetsOptions.invisibleProgressBars, "level") == nil)
	var_14_0:addCheckBoxOption(tr("Stamina"), function()
		showOrHidePercentBar("stamina")
	end, "", table.find(skillWidgetsOptions.invisibleProgressBars, "stamina") == nil)
	var_14_0:addCheckBoxOption(tr("Offline Training"), function()
		showOrHidePercentBar("offlineTraining")
	end, "", table.find(skillWidgetsOptions.invisibleProgressBars, "offlineTraining") == nil)
	var_14_0:addCheckBoxOption(tr("Magic"), function()
		showOrHidePercentBar("magiclevel")
	end, "", table.find(skillWidgetsOptions.invisibleProgressBars, "magiclevel") == nil)

	for iter_14_0 = Skill.Fist, Skill.Fishing do
		local var_14_1 = var_0_7[iter_14_0]

		var_14_0:addCheckBoxOption(tr(var_14_1), function()
			showOrHidePercentBar("skillId" .. iter_14_0)
		end, "", table.find(skillWidgetsOptions.invisibleProgressBars, "skillId" .. iter_14_0) == nil)
	end

	var_14_0:addSeparator()
	var_14_0:addCheckBoxOption(tr("Offence Stats"), function()
		local var_21_0 = skillWidgetsOptions.offenceStatsVisible

		manageOffenceStats(not var_21_0)

		skillWidgetsOptions.offenceStatsVisible = not var_21_0
	end, "", skillWidgetsOptions.offenceStatsVisible)
	var_14_0:addCheckBoxOption(tr("Defence Stats"), function()
		local var_22_0 = skillWidgetsOptions.defenceStatsVisible

		manageDefenceStats(not var_22_0)

		skillWidgetsOptions.defenceStatsVisible = not var_22_0
	end, "", skillWidgetsOptions.defenceStatsVisible)
	var_14_0:addCheckBoxOption(tr("Misc. Stats"), function()
		local var_23_0 = skillWidgetsOptions.miscStatsVisible

		manageMiscStats(not var_23_0)

		skillWidgetsOptions.miscStatsVisible = not var_23_0
	end, "", skillWidgetsOptions.miscStatsVisible)
	var_14_0:addSeparator()
	var_14_0:addCheckBoxOption(tr("Show all Skill Bars"), function()
		showOrHidePercentBar(nil)
	end, "", #skillWidgetsOptions.invisibleProgressBars == 0)
	var_14_0:display(arg_14_0)
end

function setSkillBase(arg_25_0, arg_25_1, arg_25_2, arg_25_3)
	if arg_25_3 == nil then
		arg_25_3 = 0
	end

	local var_25_0 = skillsWindow:recursiveGetChildById(arg_25_0)

	if not var_25_0 then
		return
	end

	local var_25_1 = arg_25_0:gsub("%D", "")
	local var_25_2 = tonumber(var_25_1)

	if var_25_2 and var_25_2 >= 7 then
		return
	end

	local var_25_3 = var_25_0:getChildById("value")
	local var_25_4 = var_25_0:getChildById("percent")

	var_25_0:removeTooltip()
	var_25_3:setColor("#bbbbbb")

	local var_25_5 = ""

	if arg_25_0 == "magiclevel" then
		local var_25_6 = g_game.getLocalPlayer():getMagicBoosts()

		if table.size(var_25_6) > 0 then
			var_25_5 = tr("\n\nAdditional magic level modifiers:")

			for iter_25_0, iter_25_1 in pairs(var_25_6) do
				var_25_5 = var_25_5 .. string.format("\n%s magic level +%d", var_0_8[iter_25_0], iter_25_1)
			end
		end
	end

	if arg_25_2 <= 0 or arg_25_1 < 0 or arg_25_2 == arg_25_1 then
		if var_25_4 then
			local var_25_7 = ""

			if arg_25_3 > 0 then
				var_25_7 = tr("%s = %s (+%s Loyalty)\n", arg_25_2 + arg_25_3, arg_25_2, arg_25_3)
			end

			local var_25_8 = tr("%sYou have %s percent to go%s", var_25_7, convertSkillPercent(10000 - var_25_4:getPercent() * 100, false), var_25_5)

			var_25_4:setTooltip(var_25_8)
			var_25_0:setTooltip(var_25_8)
		end

		return
	end

	local var_25_9 = arg_25_2 + arg_25_3
	local var_25_10 = arg_25_1 + arg_25_3

	if arg_25_2 < arg_25_1 or arg_25_2 < var_25_9 then
		local var_25_11 = tr("%s = %s", var_25_10, arg_25_2)

		if arg_25_2 < arg_25_1 then
			var_25_11 = tr("%s +%s", var_25_11, arg_25_1 - arg_25_2)

			var_25_3:setColor("#44ad25")
		end

		if arg_25_3 > 0 then
			var_25_11 = tr("%s (+%s Loyalty)", var_25_11, arg_25_3)
		end

		local var_25_12 = var_25_0:getChildById("percent")

		if var_25_12 then
			local var_25_13 = tr("You have %s percent to go", convertSkillPercent(10000 - var_25_12:getPercent() * 100, false))

			var_25_11 = var_25_11 .. "\n" .. var_25_13

			var_25_12:setTooltip(var_25_11 .. var_25_5)
		end

		local var_25_14 = var_25_11 .. var_25_5

		var_25_0:setTooltip(var_25_14)
	elseif arg_25_1 < arg_25_2 then
		var_25_3:setColor("#c00000")
		var_25_0:setTooltip(arg_25_2 .. " " .. arg_25_1 - arg_25_2)
	else
		var_25_3:setColor("#bbbbbb")
		var_25_0:removeTooltip()
	end
end

function setSkillValue(arg_26_0, arg_26_1)
	local var_26_0 = skillsWindow:recursiveGetChildById(arg_26_0)

	if not var_26_0 then
		return
	end

	local var_26_1 = var_26_0:getChildById("value")

	if arg_26_1 == 0 then
		var_26_1:setColor("#bbbbbb")
	end

	if arg_26_0 == "capacity" then
		local var_26_2 = g_game.getLocalPlayer()

		if arg_26_1 == 0 then
			var_26_1:setColor("$var-text-cip-store-red")
		-- verde = cap com bonus (total > base); total/base 0 = "ainda nao veio no 0xA1"
		elseif var_26_2 and var_26_2:getTotalCapacity() > 0 and var_26_2:getBaseCapacity() > 0
			and var_26_2:getTotalCapacity() ~= var_26_2:getBaseCapacity() then
			var_26_1:setColor("#44ad25")
		else
			var_26_1:setColor("#bbbbbb")
		end

		arg_26_1 = math.floor(arg_26_1)
	end

	if arg_26_0 == "regenerationTime" then
		local var_26_3 = "You are hungry.\nEat something to regenerate your and mana over time"
		local var_26_4, var_26_5, var_26_6 = string.match(arg_26_1, "(%d%d):(%d%d):(%d%d)")

		if arg_26_1 ~= "00:00:00" then
			if tonumber(var_26_4) > 0 then
				var_26_3 = tr("You are regenerating hit points and mana for %s hours and %s minutes", var_26_4, var_26_5)
			else
				var_26_3 = tr("You are regenerating hit points and mana for %s minutes and %s seconds", var_26_5, var_26_6)
			end
		end

		arg_26_1 = var_26_4 .. ":" .. var_26_5

		var_26_0:setTooltip(var_26_3)
	end

	var_26_1:setText(arg_26_1)

	local var_26_7 = skillsWindow:recursiveGetChildById("expLabel")

	if arg_26_0 == "experience" then
		if var_26_1:getWidth() > 75 then
			var_26_7:setText("XP")
		else
			var_26_7:setText("Experience")
		end
	end
end

function setSkillColor(arg_27_0, arg_27_1)
	skillsWindow:recursiveGetChildById(arg_27_0):getChildById("value"):setColor(arg_27_1)
end

function setSkillTooltip(arg_28_0, arg_28_1)
	skillsWindow:recursiveGetChildById(arg_28_0):getChildById("value"):setTooltip(arg_28_1)
end

function setSkillPercent(arg_29_0, arg_29_1, arg_29_2, arg_29_3)
	local var_29_0 = skillsWindow:recursiveGetChildById(arg_29_0)

	if not var_29_0 then
		return
	end

	local var_29_1 = var_29_0:getChildById("percent")

	if var_29_1 then
		var_29_1:setPercent(arg_29_1)

		if table.contains({
			"offlineTraining",
			"stamina"
		}, arg_29_0) then
			var_29_1:setPercent(math.floor(arg_29_1))
		end

		if arg_29_0 == "offlineTraining" then
			var_29_1:setBackgroundColor("#c00000")
		end

		if arg_29_3 then
			var_29_1:setBackgroundColor(arg_29_3)
		end

		if not table.empty(skillWidgetsOptions) and table.contains(skillWidgetsOptions.invisibleProgressBars, arg_29_0) then
			var_29_1:setVisible(false)
		end
	end
end

function update()
	local var_30_0 = skillsWindow:recursiveGetChildById("offlineTraining")

	if not g_game.getFeature(GameOfflineTrainingTime) then
		var_30_0:hide()
	else
		var_30_0:show()
	end

	local var_30_1 = skillsWindow:recursiveGetChildById("regenerationTime")

	if not g_game.getFeature(GamePlayerRegenerationTime) then
		var_30_1:hide()
	else
		var_30_1:show()
	end

	refreshMaxHeight()
end

function onGameStart()
	refresh()
end

function refresh()
	local var_32_0 = g_game.getLocalPlayer()

	if not var_32_0 then
		return
	end

	skillWidgetsOptions = modules.game_sidebars.getSkillsWidgetConfig()

	if table.empty(skillWidgetsOptions) then
		skillWidgetsOptions = {
			miscStatsVisible = true,
			defenceStatsVisible = true,
			offenceStatsVisible = true,
			contentMaximized = true,
			contentHeight = 0,
			invisibleProgressBars = {}
		}
	end

	local var_32_1 = {
		"defenceStatsVisible",
		"miscStatsVisible",
		"offenceStatsVisible"
	}

	for iter_32_0, iter_32_1 in pairs(var_32_1) do
		if skillWidgetsOptions[iter_32_1] == nil then
			skillWidgetsOptions[iter_32_1] = true
		end
	end

	for iter_32_2 = Skill.Fist, Skill.Fishing do
		updateVisblePercentBar()
	end

	manageOffenceStats(skillWidgetsOptions.offenceStatsVisible)
	manageDefenceStats(skillWidgetsOptions.defenceStatsVisible)
	manageMiscStats(skillWidgetsOptions.miscStatsVisible)

	if expSpeedEvent then
		removeEvent(expSpeedEvent)
	end

	expSpeedEvent = cycleEvent(checkExpSpeed, 30000)

	onExperienceChange(var_32_0, var_32_0:getExperience())
	onLevelChange(var_32_0, var_32_0:getLevel(), var_32_0:getLevelPercent())
	onHealthChange(var_32_0, var_32_0:getHealth(), var_32_0:getMaxHealth())
	onManaChange(var_32_0, var_32_0:getMana(), var_32_0:getMaxMana())
	onSoulChange(var_32_0, var_32_0:getSoul())
	onFreeCapacityChange(var_32_0, var_32_0:getFreeCapacity())
	onTotalCapacityChange(var_32_0, var_32_0:getFreeCapacity())
	onBaseCapacityChange(var_32_0, var_32_0:getFreeCapacity())
	onStaminaChange(var_32_0, var_32_0:getStamina())
	onMagicLevelChange(var_32_0, var_32_0:getMagicLevel(), var_32_0:getMagicLevelPercent())
	onOfflineTrainingChange(var_32_0, var_32_0:getOfflineTrainingTime())
	onRegenerationChange(var_32_0, var_32_0:getRegenerationTime())
	onSpeedChange(var_32_0, var_32_0:getSpeed())
	onMagicBoostChange(var_32_0, var_32_0:getMagicBoosts())

	local var_32_2 = g_game.getFeature(GameAdditionalSkills)

	for iter_32_3 = Skill.Fist, Skill.Fishing do
		onSkillChange(var_32_0, iter_32_3, var_32_0:getSkillLevel(iter_32_3), var_32_0:getSkillLevelPercent(iter_32_3))
		onBaseSkillChange(var_32_0, iter_32_3, var_32_0:getSkillBaseLevel(iter_32_3))
	end

	update()
	skillsWindow:setContentMinimumHeight(44)

	if var_32_2 then
		skillsWindow:setContentMaximumHeight(680)
	else
		skillsWindow:setContentMaximumHeight(390)
	end
end

function offline()
	if var_0_3 then
		removeEvent(var_0_3)

		var_0_3 = nil
	end

	if var_0_4 then
		removeEvent(var_0_4)

		var_0_4 = nil
	end

	if expSpeedEvent then
		expSpeedEvent:cancel()

		expSpeedEvent = nil
	end

	rateHighlightEvent = nil

	resetPercentVisibility()
	skillsWindow:close()
	skillsWindow:setParent(nil)
end

function toggle()
	if modules.game_sidebuttons.isButtonVisible("skillsWidget") then
		skillsWindow:close()
		modules.game_sidebuttons.setButtonVisible("skillsWidget", false)
	else
		skillsWindow:open()

		if m_interface.addToPanels(skillsWindow) then
			skillsWindow:getParent():moveChildToIndex(skillsWindow, #skillsWindow:getParent():getChildren())
			modules.game_sidebuttons.setButtonVisible("skillsWidget", true)
			refreshMaxHeight()
		end
	end
end

function close()
	skillsWindow:close()
end

function open()
	skillsWindow:open()

	if m_interface.addToPanels(skillsWindow) then
		skillsWindow:getParent():moveChildToIndex(skillsWindow, #skillsWindow:getParent():getChildren())
		modules.game_sidebuttons.setButtonVisible("skillsWidget", true)
		refreshMaxHeight()
	else
		modules.game_sidebuttons.setButtonVisible("skillsWidget", false)
	end
end

function checkExpSpeed()
	local var_37_0 = g_game.getLocalPlayer()

	if not var_37_0 then
		return
	end

	local var_37_1 = var_37_0:getExperience()
	local var_37_2 = g_clock.seconds()

	if var_37_0.lastExps ~= nil then
		var_37_0.expSpeed = (var_37_1 - var_37_0.lastExps[1][1]) / (var_37_2 - var_37_0.lastExps[1][2])

		onLevelChange(var_37_0, var_37_0:getLevel(), var_37_0:getLevelPercent())
	else
		var_37_0.lastExps = {}
	end

	table.insert(var_37_0.lastExps, {
		var_37_1,
		var_37_2
	})

	if #var_37_0.lastExps > 30 then
		table.remove(var_37_0.lastExps, 1)
	end
end

function onMiniWindowClose()
	modules.game_sidebuttons.setButtonVisible("skillsWidget", false)
end

function onExperienceChange(arg_39_0, arg_39_1, arg_39_2)
	if arg_39_1 >= 1e+15 then
		setSkillValue("experience", "1kkkk+")
	else
		setSkillValue("experience", comma_value(arg_39_1))
	end
end

function onLevelChange(arg_40_0, arg_40_1, arg_40_2)
	setSkillValue("level", comma_value(arg_40_1))
	skillsWindow:recursiveGetChildById("level"):recursiveGetChildById("percent"):setTooltip(tr("You have %s percent to go", 100 - arg_40_2))

	local var_40_0 = tr("%s XP for next level", comma_value(expToAdvance(arg_40_0:getLevel(), arg_40_0:getExperience())))

	if arg_40_0.expSpeed ~= nil then
		local var_40_1 = math.floor(arg_40_0.expSpeed * 3600)

		if var_40_1 > 0 then
			local var_40_2 = (expForLevel(arg_40_0:getLevel() + 1) - arg_40_0:getExperience()) / var_40_1
			local var_40_3 = math.floor((var_40_2 - math.floor(var_40_2)) * 60)
			local var_40_4 = math.floor(var_40_2)

			var_40_0 = var_40_0 .. "\n" .. tr("currently %s XP per hour, next level in %d hours and %d minutes", comma_value(var_40_1), var_40_4, var_40_3)
		end
	end

	skillsWindow:recursiveGetChildById("experience"):setTooltip(var_40_0)
	setSkillPercent("level", arg_40_2)
	modules.game_topbar.updateLevelTooltip(var_40_0)
end

function onHealthChange(arg_41_0, arg_41_1, arg_41_2)
	var_0_5 = arg_41_1

	if var_0_3 then
		removeEvent(var_0_3)
	end

	var_0_3 = scheduleEvent(function()
		setSkillValue("health", var_0_5)

		var_0_3 = nil
	end, 50)
end

function onManaChange(arg_43_0, arg_43_1, arg_43_2)
	var_0_6 = arg_43_1

	if var_0_4 then
		removeEvent(var_0_4)
	end

	var_0_4 = scheduleEvent(function()
		setSkillValue("mana", var_0_6)

		var_0_4 = nil
	end, 50)
end

function onSoulChange(arg_45_0, arg_45_1)
	setSkillValue("soul", arg_45_1)
end

function onFreeCapacityChange(arg_46_0, arg_46_1)
	setSkillValue("capacity", arg_46_1)
end

function onTotalCapacityChange(arg_47_0, arg_47_1)
	local var_47_0 = g_game.getLocalPlayer()

	setSkillValue("capacity", var_47_0 and var_47_0:getFreeCapacity() or 0)
end

function onBaseCapacityChange(arg_48_0, arg_48_1)
	local var_48_0 = g_game.getLocalPlayer()

	setSkillValue("capacity", var_48_0 and var_48_0:getFreeCapacity() or 0)
end

function onStaminaChange(arg_49_0, arg_49_1)
	local var_49_0 = math.floor(arg_49_1 / 60)
	local var_49_1 = arg_49_1 % 60

	if var_49_1 < 10 then
		var_49_1 = "0" .. var_49_1
	end

	local var_49_2 = math.floor(100 * arg_49_1 / 2520)

	setSkillValue("stamina", var_49_0 .. ":" .. var_49_1)

	local var_49_3 = ""

	if arg_49_1 > 2340 and g_game.getClientVersion() >= 1038 then
		local var_49_4 = tr("You have %s hours and %s minutes left and receive ", var_49_0, var_49_1) .. "50% more\nexperience (Premium Only)"

		setSkillPercent("stamina", var_49_2, var_49_4, "green")
	elseif arg_49_1 > 2340 and g_game.getClientVersion() < 1038 then
		local var_49_5 = tr("You have %s hours and %s minutes left", var_49_0, var_49_1) .. "\n" .. tr("If you are premium player, you will gain 50%% more experience")

		setSkillPercent("stamina", var_49_2, var_49_5, "green")
	elseif arg_49_1 <= 2340 and arg_49_1 > 840 then
		setSkillPercent("stamina", var_49_2, tr("You have %s hours and %s minutes left", var_49_0, var_49_1), "orange")
	elseif arg_49_1 <= 840 and arg_49_1 > 0 then
		local var_49_6 = tr("You have %s hours and %s minutes left", var_49_0, var_49_1) .. "\n" .. tr("You gain only 50%% experience and you don't may gain loot from monsters")

		setSkillPercent("stamina", var_49_2, var_49_6, "red")
	elseif arg_49_1 == 0 then
		local var_49_7 = tr("You have %s hours and %s minutes left", var_49_0, var_49_1) .. "\n" .. tr("You don't may receive experience and loot from monsters")

		setSkillPercent("stamina", var_49_2, var_49_7, "black")
	end
end

function onOfflineTrainingChange(arg_50_0, arg_50_1)
	if not g_game.getFeature(GameOfflineTrainingTime) then
		return
	end

	local var_50_0 = math.floor(arg_50_1 / 60)
	local var_50_1 = arg_50_1 % 60

	if var_50_1 < 10 then
		var_50_1 = "0" .. var_50_1
	end

	local var_50_2 = 100 * arg_50_1 / 720

	setSkillValue("offlineTraining", var_50_0 .. ":" .. var_50_1)
	setSkillPercent("offlineTraining", var_50_2, tr("You have %s hours and %s minutes of offline training time left", var_50_0, tostring(tonumber(var_50_1))))
end

function onRegenerationChange(arg_51_0, arg_51_1)
	if not g_game.getFeature(GamePlayerRegenerationTime) or arg_51_1 < 0 then
		return
	end

	local var_51_0 = math.floor(arg_51_1 / 3600)
	local var_51_1 = math.floor(arg_51_1 % 3600 / 60)
	local var_51_2 = arg_51_1 % 60

	if var_51_0 < 10 then
		var_51_0 = "0" .. var_51_0
	end

	if var_51_1 < 10 then
		var_51_1 = "0" .. var_51_1
	end

	if var_51_2 < 10 then
		var_51_2 = "0" .. var_51_2
	end

	modules.client_settings.onHungryChange(arg_51_0, arg_51_1 > 0)
	setSkillValue("regenerationTime", var_51_0 .. ":" .. var_51_1 .. ":" .. var_51_2)
end

function onSpeedChange(arg_52_0, arg_52_1)
	setSkillValue("speed", arg_52_1)
	onBaseSpeedChange(arg_52_0, arg_52_0:getBaseSpeed())
end

function onBaseSpeedChange(arg_53_0, arg_53_1)
	setSkillBase("speed", arg_53_0:getSpeed(), arg_53_1)
end

function onMagicLevelChange(arg_54_0, arg_54_1, arg_54_2)
	setSkillValue("magiclevel", arg_54_1 + arg_54_0:getMagicLoyalty())
	setSkillPercent("magiclevel", arg_54_2 / 100)
	onBaseMagicLevelChange(arg_54_0, arg_54_0:getBaseMagicLevel())
end

function onBaseMagicLevelChange(arg_55_0, arg_55_1)
	setSkillBase("magiclevel", arg_55_0:getMagicLevel(), arg_55_1, arg_55_0:getMagicLoyalty())
end

function onSkillChange(arg_56_0, arg_56_1, arg_56_2, arg_56_3)
	setSkillValue("skillId" .. arg_56_1, arg_56_2 + arg_56_0:getSkillLoyalty(arg_56_1))
	setSkillPercent("skillId" .. arg_56_1, arg_56_3 / 100)
	onBaseSkillChange(arg_56_0, arg_56_1, arg_56_0:getSkillBaseLevel(arg_56_1))
end

function onBaseSkillChange(arg_57_0, arg_57_1, arg_57_2)
	setSkillBase("skillId" .. arg_57_1, arg_57_0:getSkillLevel(arg_57_1), arg_57_2, arg_57_0:getSkillLoyalty(arg_57_1))
end

function onExpBoostChange(arg_58_0, arg_58_1, arg_58_2)
	storeXPButton:setVisible(arg_58_2)
	refreshMaxHeight()
	onUpdateGainRate(arg_58_0, arg_58_0:getBaseExpRate(), arg_58_0:getLowLevelRate(), arg_58_0:getExpBoostRate(), arg_58_0:getStaminaRate())

	var_0_1 = arg_58_1

	if var_0_0 then
		removeEvent(var_0_0)

		var_0_0 = nil
	end

	if arg_58_1 > 0 then
		var_0_0 = scheduleEvent(function()
			var_0_1 = var_0_1 - 1

			onUpdateGainRate(arg_58_0, arg_58_0:getBaseExpRate(), arg_58_0:getLowLevelRate(), arg_58_0:getExpBoostRate(), arg_58_0:getStaminaRate())
		end, 1000)
	else
		local var_58_0 = skillsWindow:recursiveGetChildById("storeBoostValue")

		var_58_0:setText("00:00")
		var_58_0:setColor("$var-text-cip-store-red")
	end
end

function getHighestTemporaryBonus(arg_60_0)
	local var_60_0 = 0

	for iter_60_0, iter_60_1 in pairs(arg_60_0) do
		if var_60_0 < iter_60_1 then
			var_60_0 = iter_60_1
		end
	end

	return var_60_0
end

function onTemporaryBonusChange(arg_61_0, arg_61_1)
	local var_61_0 = skillsWindow:recursiveGetChildById("temporaryBonus")

	if table.size(arg_61_1) == 0 then
		var_61_0:setVisible(false)
		var_61_0:removeTooltip()
		refreshMaxHeight()

		return
	end

	local var_61_1 = var_61_0:getChildById("temporaryBonusValue")

	var_61_0:setVisible(true)
	var_61_1:setText("00:00")
	var_61_0:getChildById("temporaryBonusLabel"):setText("Christmas")

	local var_61_2 = getHighestTemporaryBonus(arg_61_1)

	if var_61_2 > 0 then
		local var_61_3 = var_61_2 - os.time()

		if var_61_3 < 0 then
			var_61_0:setVisible(false)
			var_61_1:setText("00:00")
			refreshMaxHeight()

			return
		end

		local var_61_4 = math.floor(var_61_3 / 86400)
		local var_61_5 = math.floor(var_61_3 % 86400 / 3600)
		local var_61_6 = math.floor(var_61_3 % 3600 / 60)

		if var_61_4 > 0 then
			var_61_1:setText(string.format("%02d:%02d:%02d", var_61_4, var_61_5, var_61_6))
		elseif var_61_5 > 0 then
			var_61_1:setText(string.format("%02d:%02d", var_61_5, var_61_6))
		else
			var_61_1:setText(string.format("%02d", var_61_6))
		end
	end

	local var_61_7 = ""

	for iter_61_0, iter_61_1 in pairs(arg_61_1) do
		if var_61_7 ~= "" then
			var_61_7 = var_61_7 .. "\n"
		end

		var_61_7 = var_61_7 .. string.format("- %s", var_0_12[iter_61_0] or "Temporary Bonus")
	end

	var_61_0:setTooltip(string.empty(var_61_7) and "" or "Current Christmas Bonus:\n" .. var_61_7)
	refreshMaxHeight()
end

function onBoostClick()
	-- abre a loja ja na categoria de XP Boost (Premium Services > XP Boost);
	-- o helper do mod tambem seleciona a categoria na arvore lateral
	local store = modules.game_store

	if store and store.Store and store.Store.openToCategory then
		store.Store.openToCategory("XP Boost")
	else
		g_game.openStore()
		g_game.requestStoreOffers(2, "XP Boost", 0)
	end
end

function onUpdateGainRate(arg_63_0, arg_63_1, arg_63_2, arg_63_3, arg_63_4)
	if not g_game.isOnline() then
		return
	end

	local var_63_0 = skillsWindow:recursiveGetChildById("xpGainRate")

	if not var_63_0 then
		return
	end

	local var_63_1 = (arg_63_1 + arg_63_2 + arg_63_3) * arg_63_4 / 100
	local var_63_2 = tr("Your current XP gain rate amounts to %s%s.", var_63_1, "%") .. "\nYour XP gain rate is calculated as follows:\n" .. tr("- Base XP gain rate: %s%s", arg_63_1, "%")

	if arg_63_2 ~= 0 then
		var_63_2 = tr("%s\n- Low level bonus: +%s%s ", var_63_2, arg_63_2, "%") .. "(until level 50)"
	end

	local var_63_3 = formatTimeBySeconds(var_0_1)

	if arg_63_3 ~= 0 then
		var_63_2 = tr("%s\n- XP boost: +%s%s ", var_63_2, arg_63_3, "%") .. tr("(%s remaining)", var_63_3)

		local var_63_4 = skillsWindow:recursiveGetChildById("storeBoostValue")

		var_63_4:setText(var_63_3)

		if var_0_1 <= 300 then
			var_63_4:setColor("$var-text-cip-store-red")
		else
			var_63_4:setColor("$var-text-cip-color-green")
		end
	end

	local var_63_5 = skillsWindow:recursiveGetChildById("storeBoost")

	var_63_5:setTooltip(tr("XP boost remaining time: %s", var_63_3 .. "\n- Click here to increase your experience gain"))

	var_63_5.onClick = onBoostClick

	if arg_63_4 > 100 then
		local var_63_6 = tostring(arg_63_4)

		formattedStr = var_63_6:sub(1, 1) .. "." .. var_63_6:sub(2)
		finalStr = tostring(tonumber(formattedStr))
		var_63_2 = tr("%s\n- Stamina bonus: x%s ", var_63_2, finalStr) .. tr("(%s h remaining)", formatTimeByMinutes(arg_63_0:getStamina() - 2340))
	end

	local var_63_7 = var_63_0:getChildById("value")

	var_63_7:setText(var_63_1 .. "%")
	var_63_7:setColor("$var-text-cip-color-green")
	var_63_0:setTooltip(var_63_2)

	if not rateHighlightEvent then
		local var_63_8 = g_clock.millis() + 6000

		rateHighlightEvent = cycleEvent(function()
			if not g_game.isOnline() or not doHighlight then
				rateHighlightEvent = nil

				return
			end

			doHighlight(var_63_8)
		end, 200)
	end
end

function instantlyBuyBoost()
	local var_65_0 = 65583
	local var_65_1

	local function var_65_2()
		if confirmBoostWindow then
			g_game.buyStoreOffer(var_65_0, 1, "")
			confirmBoostWindow:destroy()
		end
	end

	local function var_65_3()
		if confirmBoostWindow then
			confirmBoostWindow:destroy()
		end
	end

	local var_65_4 = tr("Do you want to buy a XP boost for %s Elysera Coins?", var_65_1)

	confirmBoostWindow = displayGeneralBox(tr("Warning"), tr(var_65_4), {
		{
			text = tr("Yes"),
			callback = var_65_2
		},
		{
			text = tr("No"),
			callback = var_65_3
		}
	}, var_65_2, var_65_3)
	onEnter = var_65_2
	onEscape = var_65_3
end

function doHighlight(arg_68_0)
	if not g_game.isOnline() or not skillsWindow then
		removeEvent(rateHighlightEvent)

		rateHighlightEvent = nil

		return
	end

	local var_68_0 = skillsWindow:recursiveGetChildById("gainLabel")

	if not var_68_0 then
		removeEvent(rateHighlightEvent)

		rateHighlightEvent = nil

		return
	end

	if var_68_0:getActionId() == 0 then
		var_68_0:setColor("#ebebeb")
		var_68_0:setActionId(1)
	elseif var_68_0:getActionId() == 1 then
		var_68_0:setColor("#dfdfdf")
		var_68_0:setActionId(2)
	elseif var_68_0:getActionId() == 2 then
		var_68_0:setColor("#d6d6d6")
		var_68_0:setActionId(3)
	elseif var_68_0:getActionId() == 3 then
		var_68_0:setColor("#cecece")
		var_68_0:setActionId(4)
	else
		var_68_0:setColor("#c0c0c0")
		var_68_0:setActionId(0)
	end

	if arg_68_0 <= g_clock.millis() then
		removeEvent(rateHighlightEvent)

		rateHighlightEvent = nil

		var_68_0:setColor("#c0c0c0")
	end
end

function move(arg_69_0, arg_69_1, arg_69_2, arg_69_3)
	skillsWindow:setParent(arg_69_0)
	skillsWindow:open()

	if arg_69_3 then
		skillsWindow:setHeight(arg_69_1)
		skillsWindow:minimize()
	else
		skillsWindow:maximize()
		skillsWindow:setHeight(arg_69_1)
	end

	return skillsWindow
end

function getCombatName(arg_70_0)
	return var_0_8[arg_70_0] or "Unkown"
end

function manageOffenceStats(arg_71_0)
	local var_71_0 = skillsWindow:recursiveGetChildById("attackPanel")
	local var_71_1 = skillsWindow:recursiveGetChildById("attackSeparator")

	var_71_0:setVisible(arg_71_0)
	var_71_1:setVisible(arg_71_0)
	refreshMaxHeight()
end

function manageDefenceStats(arg_72_0)
	local var_72_0 = skillsWindow:recursiveGetChildById("defencePanel")
	local var_72_1 = skillsWindow:recursiveGetChildById("defenceSeparator")

	var_72_0:setVisible(arg_72_0)
	var_72_1:setVisible(arg_72_0)
	refreshMaxHeight()
end

function manageMiscStats(arg_73_0)
	local var_73_0 = skillsWindow:recursiveGetChildById("miscPanel")
	local var_73_1 = skillsWindow:recursiveGetChildById("miscSeparator")

	var_73_0:setVisible(arg_73_0)
	var_73_1:setVisible(arg_73_0)
	refreshMaxHeight()
end

function onUpdateOffenceStats(arg_74_0, arg_74_1, arg_74_2, arg_74_3, arg_74_4, arg_74_5)
	skillsWindow:recursiveGetChildById("damageHealingLabel"):setText(arg_74_1)

	local var_74_0 = skillsWindow:recursiveGetChildById("attackValue")

	var_74_0:recursiveGetChildById("value"):setText(arg_74_2)
	var_74_0:recursiveGetChildById("combatIcon"):setImageSource("/game_cyclopedia/images/icons/stats/element_" .. arg_74_3)

	local var_74_1 = skillsWindow:recursiveGetChildById("convertedDamage")

	var_74_1:recursiveGetChildById("value"):setText("+" .. arg_74_4 .. "%")
	var_74_1:recursiveGetChildById("combatIcon"):setImageSource("/game_cyclopedia/images/icons/stats/element_" .. arg_74_5)
	var_74_1:setTooltip(tr(specialTooltips.convertedDamage, arg_74_4, getCombatName(arg_74_5)))
	var_74_1:setVisible(arg_74_4 > 0)

	if arg_74_4 > 10 then
		var_74_1:recursiveGetChildById("nameLabel"):setText("Convert...")
	end

	local var_74_2 = skillsWindow:recursiveGetChildById("lifeLeech")
	local var_74_3 = arg_74_0:getSpecialSkill(Skill.LifeLeechAmount)

	var_74_2:recursiveGetChildById("value"):setText("+" .. var_74_3 .. "%")
	var_74_2:setTooltip(tr(specialTooltips.lifeLeech, var_74_3))
	var_74_2:setVisible(var_74_3 > 0)

	local var_74_4 = skillsWindow:recursiveGetChildById("manaLeech")
	local var_74_5 = arg_74_0:getSpecialSkill(Skill.ManaLeechAmount)

	var_74_4:recursiveGetChildById("value"):setText("+" .. var_74_5 .. "%")
	var_74_4:setTooltip(tr(specialTooltips.manaLeech, var_74_5))
	var_74_4:setVisible(var_74_5 > 0)

	local var_74_6 = skillsWindow:recursiveGetChildById("skillIdHitSeparator")
	local var_74_7 = skillsWindow:recursiveGetChildById("criticalChance")
	local var_74_8 = skillsWindow:recursiveGetChildById("criticalDamage")
	local var_74_9 = arg_74_0:getSpecialSkill(Skill.CriticalChance)
	local var_74_10 = arg_74_0:getSpecialSkill(Skill.CriticalDamage)

	var_74_7:recursiveGetChildById("value"):setText("+" .. var_74_9 .. "%")
	var_74_7:setTooltip(tr(specialTooltips.criticalChance, var_74_9, var_74_10))
	var_74_8:recursiveGetChildById("value"):setText("+" .. var_74_10 .. "%")
	var_74_8:setTooltip(tr(specialTooltips.criticalDamage, var_74_9, var_74_10))
	var_74_6:setVisible(var_74_9 > 0 or var_74_10 > 0)
	var_74_7:setVisible(var_74_9 > 0)
	var_74_8:setVisible(var_74_10 > 0)

	local var_74_11 = skillsWindow:recursiveGetChildById("onslaught")
	local var_74_12 = arg_74_0:getSpecialSkill(Skill.OnslaughtChance)

	var_74_11:recursiveGetChildById("value"):setText("+" .. var_74_12 .. "%")
	var_74_11:setTooltip(tr(specialTooltips.onslaught, var_74_12))
	var_74_11:setVisible(var_74_12 > 0)
	refreshMaxHeight()
end

function onUpdateDefenceStats(arg_75_0, arg_75_1, arg_75_2, arg_75_3, arg_75_4, arg_75_5, arg_75_6)
	for iter_75_0 = 0, 11 do
		local var_75_0 = arg_75_1[iter_75_0 + 1] or 0
		local var_75_1 = skillsWindow:recursiveGetChildById("elementalDefense_" .. iter_75_0)

		if var_75_1 then
			var_75_1:setVisible(var_75_0 ~= 0)
			var_75_1:recursiveGetChildById("value"):setText(var_75_0 < 0 and var_75_0 .. "%" or "+" .. var_75_0 .. "%")
			var_75_1:recursiveGetChildById("value"):setColor(var_75_0 < 0 and "#ff9854" or "#44ad25")

			local var_75_2 = var_75_0 < 0 and "increased" or "reduced"
			local var_75_3 = specialTooltips.protection_note

			var_75_1:setTooltip(tr(specialTooltips.protection, getCombatName(iter_75_0), var_75_2, var_75_0, var_75_3))
		end
	end

	skillsWindow:recursiveGetChildById("defenseValue"):recursiveGetChildById("value"):setText(arg_75_2)
	skillsWindow:recursiveGetChildById("armorValue"):recursiveGetChildById("value"):setText(arg_75_3)
	skillsWindow:recursiveGetChildById("mantraValue"):recursiveGetChildById("value"):setText(arg_75_4)
	skillsWindow:recursiveGetChildById("mitigationValue"):recursiveGetChildById("value"):setText("+" .. arg_75_5 .. "%")

	local var_75_4 = skillsWindow:recursiveGetChildById("ruseValue")
	local var_75_5 = arg_75_0:getSpecialSkill(Skill.RuseChance)

	var_75_4:recursiveGetChildById("value"):setText("+" .. var_75_5 .. "%")
	var_75_4:setTooltip(tr(specialTooltips.ruseValue, var_75_5))
	var_75_4:setVisible(var_75_5 > 0)

	local var_75_6 = skillsWindow:recursiveGetChildById("reflectionValue")

	var_75_6:recursiveGetChildById("value"):setText(arg_75_6)
	var_75_6:setTooltip(tr(specialTooltips.reflectionValue, arg_75_6))
	var_75_6:setVisible(arg_75_6 > 0)
	refreshMaxHeight()
end

function onUpdateMiscStats(arg_76_0)
	local var_76_0 = skillsWindow:recursiveGetChildById("momentumValue")
	local var_76_1 = arg_76_0:getSpecialSkill(Skill.MomentumChance)

	var_76_0:recursiveGetChildById("value"):setText("+" .. var_76_1 .. "%")
	var_76_0:setTooltip(tr(specialTooltips.momentumValue, var_76_1))
	var_76_0:setVisible(var_76_1 > 0)

	local var_76_2 = skillsWindow:recursiveGetChildById("transcendenceValue")
	local var_76_3 = arg_76_0:getSpecialSkill(Skill.TranscendenceChance)

	var_76_2:recursiveGetChildById("value"):setText("+" .. var_76_3 .. "%")
	var_76_2:setTooltip(tr(specialTooltips.transcendenceValue, var_76_3))
	var_76_2:setVisible(var_76_3 > 0)

	local var_76_4 = skillsWindow:recursiveGetChildById("amplificationValue")
	local var_76_5 = arg_76_0:getSpecialSkill(Skill.AmplificationChance)

	var_76_4:recursiveGetChildById("value"):setText("+" .. var_76_5 .. "%")
	var_76_4:setTooltip(tr(specialTooltips.amplificationValue, var_76_5))
	var_76_4:setVisible(var_76_5 > 0)
	refreshMaxHeight()
end

local var_0_13 = {
	"Double Experience",
	"Double Skill",
	"Double Regeneration",
	"Exaltation Overload",
	"Extra Skill"
}

function onBattlePassBonusChange(arg_77_0, arg_77_1)
	local var_77_0 = skillsWindow:recursiveGetChildById("battlePass")

	if #arg_77_1 == 0 then
		var_77_0:setVisible(false)
		var_77_0:removeTooltip()
		refreshMaxHeight()

		return
	end

	var_77_0:setVisible(true)

	local var_77_1 = "Current Battle Pass Bonuses:"

	for iter_77_0, iter_77_1 in pairs(arg_77_1) do
		local var_77_2 = "\n%s is active for another %s."
		local var_77_3 = "\n+%d extra skill %s fighting is active for another %s."
		local var_77_4 = var_0_10[iter_77_1[2]] or "Event Bonus: " .. tostring(iter_77_1[2])
		local var_77_5 = iter_77_1[3]
		local var_77_6 = math.floor(var_77_5 / 3600)
		local var_77_7 = math.floor(var_77_5 % 3600 / 60)
		local var_77_8 = string.format("%d hours and %02d minutes", var_77_6, var_77_7)

		if var_77_6 == 0 then
			var_77_8 = string.format("%02d minutes", var_77_7)
		end

		if iter_77_1[2] == var_0_9.EEXTRA_SKILL then
			var_77_1 = var_77_1 .. var_77_3:format(iter_77_1[4], var_0_7[iter_77_1[5]]:lower(), var_77_8)
		else
			var_77_1 = var_77_1 .. var_77_2:format(var_77_4, var_77_8)
		end

		local var_77_9 = skillsWindow:recursiveGetChildById("battlePassBoostValue")

		var_77_9:setVisible(false)

		if iter_77_1[2] == var_0_9.EDOUBLE_EXP then
			var_77_9:setVisible(true)
			var_77_9:setText(string.format("%02d:%02d", var_77_6, var_77_7))
			var_77_9:setColor("$var-text-cip-color-green")
			var_77_9:setTooltip(tr("Double Experience Boost active for another %s", var_77_8))
		end

		var_77_0:setTooltip(var_77_1)
	end

	refreshMaxHeight()
end

function onEventBonusChange(arg_78_0, arg_78_1)
	-- a linha eventBonus virou accountVip (Account VIP); evento de bonus de
	-- evento nao tem mais linha propria
	local var_78_0 = skillsWindow:recursiveGetChildById("eventBonus")
	if not var_78_0 then
		return
	end

	if #arg_78_1 == 0 then
		var_78_0:setVisible(false)
		var_78_0:removeTooltip()
		refreshMaxHeight()

		return
	end

	var_78_0:setVisible(true)

	local var_78_1 = "Current Event Bonuses:"

	for iter_78_0, iter_78_1 in pairs(arg_78_1) do
		local var_78_2 = iter_78_1[3]
		local var_78_3 = math.floor(var_78_2 / 3600)
		local var_78_4 = math.floor(var_78_2 % 3600 / 60)
		local var_78_5 = var_78_2 % 60
		local var_78_6 = string.format("%02d:%02d", var_78_3, var_78_4)

		if var_78_3 == 0 then
			var_78_6 = string.format("%02d minutes", var_78_4)
		end

		if var_78_3 == 0 and var_78_4 == 0 then
			var_78_6 = string.format("%02d seconds", var_78_5)
		end

		if var_78_3 > 23 then
			local var_78_7 = math.floor(var_78_3 / 24)
			local var_78_8 = var_78_3 % 24

			var_78_6 = string.format("%d days", var_78_7)
		end

		local var_78_9 = var_0_10[iter_78_1[2]] or "Event Bonus"

		if iter_78_1[2] == var_0_9.EEXTRA_GLOBAL_HEALPOTIONS or iter_78_1[2] == var_0_9.EEXTRA_HEALPOTIONS then
			var_78_9 = var_78_9:format(iter_78_1[4])
		elseif iter_78_1[2] == var_0_9.EEXTRA_SKILL then
			var_78_9 = var_78_9:format(iter_78_1[4] / 100, var_0_7[iter_78_1[5]]:lower())
		elseif iter_78_1[2] == var_0_9.EEXTRA_DEALLESSBUFF then
			var_78_9 = var_78_9:format(iter_78_1[4], iter_78_1[4])
		elseif iter_78_1[2] == var_0_9.EEXP_BOOST then
			var_78_9 = var_78_9:format(iter_78_1[4])
		end

		if iter_78_1[1] ~= "battlepass" then
			var_78_1 = var_78_1 .. string.format("\n* [color=#44ad25]%s[/color] %s", var_78_6, var_78_9)
		end
	end

	var_78_0:setTooltip(var_78_1)
	var_78_0:setTooltipFont("Verdana Bold-11px-wheel")

	if var_78_1 == "Current Event Bonuses:" then
		var_78_0:setVisible(false)
		var_78_0:removeTooltip()
	end

	refreshMaxHeight()
end

function onPlayerUnload()
	if skillWidgetsOptions then
		modules.game_sidebars.registerSkillWidgetsConfig(skillWidgetsOptions)
	end
end

function onMagicBoostChange(arg_80_0, arg_80_1)
	setSkillBase("magiclevel", arg_80_0:getMagicLevel(), arg_80_0:getBaseMagicLevel(), arg_80_0:getMagicLoyalty())
end

-- ---- Account VIP (opcode 114 do servidor: segundos de VIP restantes) ----
-- Linha "Account VIP" na janela de skills: mostra os dias restantes (atualiza a
-- cada minuto) e o hover lista os bonus. Sem VIP fica "-".

local ACCOUNT_VIP_OPCODE = 114
local ACCOUNT_VIP_TOOLTIP = "Account VIP:\n+10% monster experience\n+10% exercise weapon speed\n+10 health each 3 seconds\n+20 mana each 3 seconds"
local accountVipUntil = 0
local accountVipEvent = nil

local function updateAccountVip()
	if not skillsWindow then
		return
	end

	local row = skillsWindow:recursiveGetChildById("accountVip")
	if not row then
		return
	end

	-- a linha so aparece para quem TEM VIP
	local remaining = accountVipUntil - os.time()
	local wasVisible = row:isVisible()
	if remaining > 0 then
		local days = math.ceil(remaining / 86400)
		row:getChildById("accountVipValue"):setText(days == 1 and "1 day" or (days .. " days"))
		row:setTooltip(ACCOUNT_VIP_TOOLTIP)
		row:setVisible(true)
	else
		row:removeTooltip()
		row:setVisible(false)
	end

	if row:isVisible() ~= wasVisible then
		refreshMaxHeight()
	end
end

local function onAccountVipOpcode(protocol, opcode, buffer)
	accountVipUntil = os.time() + (tonumber(buffer) or 0)
	updateAccountVip()
end

-- registro de classe (sobrevive entre conexoes): registrar so' uma vez, no init,
-- e desregistrar no terminate — mesma licao do game_levelreward
local accountVipOldInit = init
local accountVipOldTerminate = terminate

function init()
	accountVipOldInit()
	ProtocolGame.registerExtendedOpcode(ACCOUNT_VIP_OPCODE, onAccountVipOpcode)
	accountVipEvent = cycleEvent(updateAccountVip, 60000)
end

function terminate()
	ProtocolGame.unregisterExtendedOpcode(ACCOUNT_VIP_OPCODE)

	if accountVipEvent then
		removeEvent(accountVipEvent)
		accountVipEvent = nil
	end

	accountVipOldTerminate()
end
