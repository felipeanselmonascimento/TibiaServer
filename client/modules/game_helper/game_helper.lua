local var_0_0
local var_0_1
local var_0_2
local var_0_3
local var_0_4
local var_0_5
local var_0_6
local var_0_7
local var_0_8
local var_0_9
local var_0_10
local var_0_11 = -1
local var_0_12 = -1
local var_0_13
local var_0_14 = false
local var_0_15
local var_0_16 = false
local var_0_17 = false
local var_0_18 = 0
local var_0_19 = 0
local var_0_20 = 0
local var_0_21 = 0
local var_0_22 = 180
local var_0_23 = {
	H = 8,
	C = 3,
	I = 9,
	F = 6,
	G = 7,
	E = 5,
	D = 4,
	B = 2,
	A = 1
}

local function var_0_24(arg_1_0)
	local var_1_0 = {}

	for iter_1_0, iter_1_1 in pairs(arg_1_0) do
		if type(iter_1_1) == "table" then
			var_1_0[iter_1_0] = var_0_24(iter_1_1)
		else
			var_1_0[iter_1_0] = iter_1_1
		end
	end

	return var_1_0
end

local var_0_25 = {}

local function var_0_26(arg_2_0)
	if not arg_2_0 or arg_2_0 == 0 then
		return nil
	end

	local var_2_0 = var_0_25[arg_2_0]

	if var_2_0 == nil then
		var_2_0 = Spells.getSpellByClientId(arg_2_0) or false
		var_0_25[arg_2_0] = var_2_0
	end

	return var_2_0 or nil
end

local var_0_27 = {}

local function var_0_28(arg_3_0)
	if not arg_3_0 or arg_3_0 == 0 then
		return nil
	end

	local var_3_0 = var_0_27[arg_3_0]

	if var_3_0 == nil then
		var_3_0 = Spells.getRuneSpellByItem(arg_3_0) or false
		var_0_27[arg_3_0] = var_3_0
	end

	return var_3_0 or nil
end

local var_0_29 = {
	aura = 0,
	instance = 0,
	spells = {
		{
			id = 0,
			castMode = 0,
			selfCast = false,
			forceCast = false,
			outOfCycle = false,
			repeatEvery = 0,
			priority = 1,
			creatures = 1,
			percent = 5
		},
		{
			id = 0,
			castMode = 0,
			selfCast = false,
			forceCast = false,
			outOfCycle = false,
			repeatEvery = 0,
			priority = 2,
			creatures = 1,
			percent = 5
		},
		{
			id = 0,
			castMode = 0,
			selfCast = false,
			forceCast = false,
			outOfCycle = false,
			repeatEvery = 0,
			priority = 3,
			creatures = 1,
			percent = 5
		},
		{
			id = 0,
			castMode = 0,
			selfCast = false,
			forceCast = false,
			outOfCycle = false,
			repeatEvery = 0,
			priority = 4,
			creatures = 1,
			percent = 5
		},
		{
			id = 0,
			castMode = 0,
			selfCast = false,
			forceCast = false,
			outOfCycle = false,
			repeatEvery = 0,
			priority = 5,
			creatures = 1,
			percent = 5
		}
	},
	runes = {
		{
			priority = 6,
			creatures = 1,
			id = 0,
			castMode = 0,
			forceCast = false
		},
		{
			priority = 7,
			creatures = 1,
			id = 0,
			castMode = 0,
			forceCast = false
		}
	},
	autoTargetMode = var_0_23.F
}
local var_0_30 = {
	exhaustion = 1000,
	id = "food"
}
local var_0_31 = {
	exhaustion = 1000,
	id = "potion"
}
local var_0_32 = {
	helperCycleTimer = 50
}
local var_0_33 = {
	checkAutoTarget = 0,
	checkMagicShooter = 0,
	checkAutoHaste = 0,
	checkFriendHealing = 0,
	routineChecks = 0,
	checkMana = 0,
	checkHealthHealing = 0,
	checkExerciseEvent = 0
}
local var_0_34 = {
	checkHealthHealing = {
		interval = 250
	},
	checkMana = {
		interval = 100
	},
	routineChecks = {
		interval = 1000
	},
	checkFriendHealing = {
		interval = 250
	},
	checkAutoHaste = {
		interval = 500
	},
	checkMagicShooter = {
		interval = 100
	},
	checkAutoTarget = {
		interval = 250
	},
	checkExerciseEvent = {
		interval = 10000
	}
}
local var_0_35 = {}
local var_0_36 = {}

local function var_0_37(arg_4_0)
	return var_0_36[arg_4_0] or 0
end

local var_0_38 = {}

local function var_0_39(arg_5_0)
	return var_0_38[arg_5_0] or 0
end

local function var_0_40(arg_6_0, arg_6_1)
	return math.max(math.abs(arg_6_0.x - arg_6_1.x), math.abs(arg_6_0.y - arg_6_1.y))
end

local function var_0_41(arg_7_0, arg_7_1)
	return arg_7_0.x == arg_7_1.x and arg_7_0.y == arg_7_1.y and arg_7_0.z == arg_7_1.z
end

local function var_0_42(arg_8_0, arg_8_1)
	local var_8_0 = arg_8_0:getSpells()

	return table.contains(var_8_0, arg_8_1)
end

local function var_0_43(arg_9_0)
	local var_9_0 = arg_9_0 % 10
	local var_9_1 = arg_9_0 % 100

	if var_9_1 >= 11 and var_9_1 <= 13 then
		return tostring(arg_9_0) .. "th"
	end

	if var_9_0 == 1 then
		return tostring(arg_9_0) .. "st"
	elseif var_9_0 == 2 then
		return tostring(arg_9_0) .. "nd"
	elseif var_9_0 == 3 then
		return tostring(arg_9_0) .. "rd"
	else
		return tostring(arg_9_0) .. "th"
	end
end

local function var_0_44(arg_10_0, arg_10_1)
	if type(arg_10_1) ~= "table" then
		return false
	end

	local var_10_0 = math.abs(arg_10_0.x - arg_10_1.x)
	local var_10_1 = math.abs(arg_10_0.y - arg_10_1.y)
	local var_10_2 = var_10_0 <= 7
	local var_10_3 = var_10_1 <= 5

	return var_10_2 and var_10_3 and arg_10_0.z == arg_10_1.z
end

local function var_0_45(arg_11_0)
	local var_11_0 = {}

	for iter_11_0, iter_11_1 in ipairs(g_map.getSpectators(arg_11_0, false)) do
		if iter_11_1:isMonster() and not iter_11_1:isSummon() and not iter_11_1:isDead() and iter_11_1:canBeSeen() then
			var_11_0[#var_11_0 + 1] = iter_11_1
		end
	end

	return var_11_0
end

local var_0_46 = 0

function resetMagicShooterRotation()
	var_0_46 = 0
	var_0_11 = -1
	var_0_12 = -1
	var_0_13 = nil
end

local function var_0_47(arg_13_0)
	local var_13_0 = {}

	for iter_13_0, iter_13_1 in ipairs(arg_13_0) do
		local var_13_1 = iter_13_1.config.priority

		if var_13_1 and not iter_13_1.config.outOfCycle then
			var_13_0[#var_13_0 + 1] = {
				priority = var_13_1,
				repeatEvery = iter_13_1.config.repeatEvery or 0
			}
		end
	end

	table.sort(var_13_0, function(arg_14_0, arg_14_1)
		return arg_14_0.priority < arg_14_1.priority
	end)

	local var_13_2 = {}

	for iter_13_2, iter_13_3 in ipairs(var_13_0) do
		var_13_2[iter_13_3.priority] = iter_13_3.repeatEvery
	end

	local var_13_3 = {}
	local var_13_4 = {}

	for iter_13_4, iter_13_5 in ipairs(var_13_0) do
		var_13_3[#var_13_3 + 1] = iter_13_5.priority

		if iter_13_5.repeatEvery > 0 then
			var_13_4[iter_13_5.priority] = iter_13_5.repeatEvery
		end

		for iter_13_6, iter_13_7 in pairs(var_13_4) do
			if iter_13_6 ~= iter_13_5.priority then
				iter_13_7 = iter_13_7 - 1

				if iter_13_7 <= 0 then
					var_13_3[#var_13_3 + 1] = iter_13_6
					var_13_4[iter_13_6] = var_13_2[iter_13_6]
				else
					var_13_4[iter_13_6] = iter_13_7
				end
			end
		end
	end

	return var_13_3
end

local function var_0_48(arg_15_0, arg_15_1)
	if not arg_15_0 then
		return
	end

	if not arg_15_1 or arg_15_1 < 1 then
		var_0_46 = 1

		return
	end

	var_0_46 = arg_15_0 % arg_15_1 + 1
end

local var_0_49 = {
	[8] = {
		"Protector",
		"Blood Rage"
	},
	[7] = {
		"Sharpshooter",
		"Divine Defiance"
	},
	[6] = {
		"Elemental Synthesis",
		"Shared Conservation"
	},
	[9] = {
		"Virtue of Harmony",
		"Virtue of Justice",
		"Virtue of Sustain"
	},
	[5] = {
		"Master of Decay",
		"Master of Flames",
		"Master of Thunder",
		"Aura of Sapped Strength",
		"Aura of Exposed Weakness"
	}
}
local var_0_50
local var_0_51 = {}

local function var_0_52(...)
	var_0_51 = {}

	for iter_16_0, iter_16_1 in ipairs({
		...
	}) do
		if iter_16_1 and iter_16_1 ~= 0 then
			table.insert(var_0_51, iter_16_1)
		end
	end
end

local function var_0_53()
	var_0_51 = {}
end

helperConfig = {
	terms = false,
	currentLockedTargetId = 0,
	autoTargetEnabled = false,
	magicShooterOnHold = false,
	magicShooterHotkeyPriority = false,
	magicShooterStrictOrder = false,
	magicShooterEnabled = false,
	autoChangeGold = false,
	autoReconnect = false,
	autoEatFood = false,
	selectedShooterProfile = "Default",
	spells = {
		{
			percent = 80,
			id = 0
		},
		{
			percent = 80,
			id = 0
		},
		{
			percent = 80,
			id = 0
		}
	},
	potions = {
		{
			percent = 50,
			priority = 0,
			id = 0
		},
		{
			percent = 50,
			priority = 0,
			id = 0
		},
		{
			percent = 50,
			priority = 0,
			id = 0
		}
	},
	training = {
		{
			enabled = false,
			percent = 0,
			id = 0
		}
	},
	haste = {
		{
			enabled = false,
			safecast = false,
			id = 0
		}
	},
	friendhealing = {
		{
			enabled = false,
			name = "",
			percent = 0
		},
		{
			enabled = false,
			name = "",
			percent = 0
		}
	},
	gransiohealing = {
		{
			enabled = false,
			name = "",
			percent = 0
		},
		{
			enabled = false,
			name = "",
			percent = 0
		}
	},
	shooterProfiles = {
		Default = var_0_29
	},
	autoTargetMode = var_0_23.F
}

local var_0_54 = {
	3577,
	3578,
	3579,
	3581,
	3582,
	3583,
	3585,
	3586,
	3587,
	3588,
	3589,
	3592,
	3595,
	3597,
	3600,
	3601,
	3602,
	3606,
	3607,
	3723,
	3724,
	3725,
	3728,
	3731,
	3732,
	8011,
	8014,
	8016,
	8017,
	12310,
	14085,
	17457,
	17820,
	17821,
	21143,
	21144,
	21146,
	23535,
	23545,
	24382
}
local var_0_55 = {
	61615,
	61672,
	61930,
	62184,
	62267,
	62268,
	63235,
	63314,
	63723,
	64356,
	64568,
	65027,
	65026,
	65587,
	65891,
	65892,
	65893,
	65894
}
local var_0_56 = {
	28558,
	28559,
	28560,
	28561,
	28562,
	28563,
	28564,
	28565,
	61621,
	61622,
	61623,
	61624,
	61698,
	61699,
	61892,
	61893,
	61974,
	61975,
	62118,
	62119,
	62191,
	62192,
	62228,
	62229,
	62294,
	62295,
	63249,
	63250,
	63713,
	63721,
	65028,
	65036,
	65629,
	65630,
	65901,
	65902
}
local var_0_57 = {
	28552,
	28553,
	28554,
	28555,
	28556,
	28557,
	35279,
	35280,
	35281,
	35282,
	35283,
	35284,
	35285,
	35286,
	35287,
	35288,
	35289,
	35290,
	44064,
	44065,
	44066,
	44067,
	50292,
	50293,
	50294,
	50295,
	62101,
	62102,
	62103,
	62104,
	62105,
	62106,
	62107,
	63492
}
local var_0_58 = {
	258
}

local function var_0_59(arg_18_0)
	return arg_18_0 ~= nil and arg_18_0.castOnPosition == true
end

local function var_0_60(arg_19_0)
	return arg_19_0 ~= nil and arg_19_0.chain == true
end

local function var_0_61(arg_20_0)
	if type(arg_20_0) ~= "table" then
		return 0
	end

	local var_20_0 = 0

	for iter_20_0, iter_20_1 in ipairs(arg_20_0) do
		if type(iter_20_1) == "table" then
			for iter_20_2, iter_20_3 in ipairs(iter_20_1) do
				if iter_20_3 == 1 then
					var_20_0 = var_20_0 + 1
				end
			end
		end
	end

	return var_20_0
end

local function var_0_62(arg_21_0)
	if not arg_21_0 or not arg_21_0.area then
		return false
	end

	if var_0_61(arg_21_0.area) <= 1 then
		return false
	end

	return arg_21_0.range == nil or arg_21_0.range == 0 or var_0_59(arg_21_0)
end

local function var_0_63(arg_22_0)
	if not arg_22_0 then
		return false
	end

	if arg_22_0.range and arg_22_0.range > 0 or arg_22_0.area or var_0_60(arg_22_0) or var_0_59(arg_22_0) or table.contains(var_0_58, arg_22_0.id) then
		return true
	end

	return false
end

local function var_0_64()
	local var_23_0 = g_ui.getRootWidget()

	if not var_23_0 then
		return nil
	end

	local var_23_1 = g_window.getMousePosition()
	local var_23_2 = var_23_0:recursiveGetChildByPos(var_23_1, false)

	if not var_23_2 then
		return nil
	end

	local var_23_3 = var_23_2:getClassName()

	if var_23_3 == "UIGameMap" then
		local var_23_4 = var_23_2:getTile(var_23_1)

		if var_23_4 then
			return var_23_4:getPosition()
		end
	elseif var_23_3 == "UICreatureButton" or var_23_3 == "UIRealCreatureButton" then
		local var_23_5 = var_23_2:getCreature()

		if var_23_5 then
			return var_23_5:getPosition()
		end
	end

	return nil
end

local var_0_65 = {
	[275] = true,
	[274] = true,
	[159] = true,
	[147] = true,
	[160] = true,
	[242] = true,
	[128] = true,
	[296] = true,
	[144] = true,
	[143] = true,
	[145] = true,
	[142] = true,
	[146] = true,
	[141] = true,
	[84] = true,
	[140] = true,
	[297] = true,
	[139] = true,
	[138] = true,
	[29] = true,
	[276] = true
}
local var_0_66 = {
	true,
	true,
	[143] = true,
	[128] = true,
	[172] = true,
	[244] = true,
	[238] = true,
	[280] = true,
	[239] = true,
	[160] = true,
	[237] = true,
	[142] = true,
	[141] = true,
	[84] = true,
	[140] = true,
	[36] = true,
	[139] = true,
	[138] = true,
	[268] = true,
	[123] = true,
	[29] = true,
	[38] = true,
	[158] = true,
	[159] = true,
	[144] = true,
	[145] = true,
	[243] = true,
	[146] = true,
	[242] = true,
	[147] = true,
	[241] = true,
	[125] = true,
	[93] = true,
	[82] = true,
	[9] = true,
	[135] = true,
	[133] = true,
	[170] = true,
	[132] = true
}
local var_0_67 = {
	{
		type = "mana",
		name = "Mana Potion",
		id = 268
	},
	{
		type = "mana",
		name = "Strong Mana Potion",
		id = 237
	},
	{
		type = "mana",
		name = "Great Mana Potion",
		id = 238
	},
	{
		type = "mana",
		name = "Ultimate Mana Potion",
		id = 23373
	},
	{
		type = "mana",
		name = "Superior Mana Potion",
		id = 53162
	},
	{
		type = "mana",
		name = "Distilled Superior Mana Potion",
		id = 53163
	},
	{
		type = "mana",
		name = "Distilled Ultimate Mana Potion",
		id = 53164
	},
	{
		type = "health",
		name = "Health Potion",
		id = 266
	},
	{
		type = "health",
		name = "Strong Health Potion",
		id = 236
	},
	{
		type = "health",
		name = "Great Health Potion",
		id = 239
	},
	{
		type = "health",
		name = "Ultimate Health Potion",
		id = 7643
	},
	{
		type = "health",
		name = "Supreme Health Potion",
		id = 23375
	},
	{
		type = "health",
		name = "Great Spirit Potion",
		id = 7642
	},
	{
		type = "health",
		name = "Ultimate Spirit Potion",
		id = 23374
	},
	{
		type = "health",
		name = "Small Health Potion",
		id = 7876
	}
}
local var_0_68 = {
	[9] = {
		6,
		39
	},
	[8] = {
		6,
		131
	},
	[7] = {
		6,
		134
	},
	[6] = {
		6,
		39
	},
	[5] = {
		6,
		39
	},
	[0] = {}
}

function init()
	if g_app.isMobile and g_app.isMobile() then
		return
	end

	connect(LocalPlayer, {
		onPartyMembersChange = onPartyMembersChange,
		onVocationChange = onHelperVocationChange
	})
	connect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onSpellCooldown = onSpellCooldown,
		onSpellGroupCooldown = onSpellGroupCooldown,
		onUpdateSpellArea = onUpdateSpellArea,
		onPartyDataUpdate = onPartyDataUpdate,
		onPartyDataClear = onPartyDataClear,
		onMultiUseCooldown = onMultiUseCooldown
	})
	connect(Creature, {
		onOutfitChange = onCreatureOutfitChange
	})

	-- botao do painel principal (no RubinOT isso mora no game_sidebuttons deles)
	helperButton = modules.game_mainpanel.addToggleButton("helperButton", tr("Helper"), "/images/options/helper", toggle, false, 8)

	var_0_4 = g_ui.displayUI("game_helper")
	var_0_5 = g_ui.createWidget("HelperTracker")
	var_0_6 = g_ui.createWidget("HelperRules", rootWidget)

	var_0_6:hide()
	var_0_5:setup()
	var_0_5:close()

	var_0_0 = g_game.getLocalPlayer()

	hide()

	var_0_1 = var_0_4.contentPanel:getChildById("healingPanel")
	var_0_2 = var_0_4.contentPanel
	potionButton2 = var_0_1:recursiveGetChildById("potionButton2")
	rmvPotionPercentButton2 = var_0_1:recursiveGetChildById("rmvPotionPercentButton2")
	potionPercentBg2 = var_0_1:recursiveGetChildById("potionPercentBg2")
	addPotionPercentButton2 = var_0_1:recursiveGetChildById("addPotionPercentButton2")
	priority2 = var_0_1:recursiveGetChildById("priority2")
	friendHealingPanel = var_0_1:recursiveGetChildById("friendHealingPanel")
	granSioPanel = var_0_1:recursiveGetChildById("granSioPanel")
	spellButton2 = var_0_1:recursiveGetChildById("spellButton2")
	rmvPercentButton2 = var_0_1:recursiveGetChildById("rmvPercentButton2")
	spellPercentBg2 = var_0_1:recursiveGetChildById("spellPercentBg2")
	addPercentButton2 = var_0_1:recursiveGetChildById("addPercentButton2")
	healPanel = var_0_1:recursiveGetChildById("healingPanel")
	priorityButton1 = var_0_1:recursiveGetChildById("priority0")
	priorityButton2 = var_0_1:recursiveGetChildById("priority1")
	priorityButton3 = var_0_1:recursiveGetChildById("priority2")
	equipPanel = var_0_2:recursiveGetChildById("equipPanel")
	shooterPanel = var_0_4.contentPanel:getChildById("shooterPanel")
	runePanel = shooterPanel:recursiveGetChildById("runePanel")
	instancePanel = shooterPanel:recursiveGetChildById("instancePanel")
	attackSpellPanel3 = shooterPanel:recursiveGetChildById("attackSpellPanel3")
	attackSpellPanel4 = shooterPanel:recursiveGetChildById("attackSpellPanel4")
	spellPanel = shooterPanel:recursiveGetChildById("spellPanel")
	enableButtons = shooterPanel:recursiveGetChildById("enableButtons")
	presetsPanel = shooterPanel:recursiveGetChildById("presetsPanel")
	var_0_7 = var_0_1:recursiveGetChildById("friendList")
	var_0_8 = var_0_1:recursiveGetChildById("friendList2")
	helperTabs = var_0_4.contentPanel.optionsTabBar

	botStatus()

	var_0_3 = g_ui.createWidget("UIWidget")

	var_0_3:setVisible(false)
	var_0_3:setFocusable(false)

	if g_game.isOnline() then
		online()
	end
end

function terminate()
	disconnect(LocalPlayer, {
		onPartyMembersChange = onPartyMembersChange,
		onVocationChange = onHelperVocationChange
	})
	disconnect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onSpellCooldown = onSpellCooldown,
		onSpellGroupCooldown = onSpellGroupCooldown,
		onUpdateSpellArea = onUpdateSpellArea,
		onPartyDataUpdate = onPartyDataUpdate,
		onPartyDataClear = onPartyDataClear,
		onMultiUseCooldown = onMultiUseCooldown
	})
	disconnect(Creature, {
		onOutfitChange = onCreatureOutfitChange
	})

	if var_0_4 then
		g_keyboard.unbindKeyPress("Tab", toggleNextWindow, var_0_4)
		var_0_4:destroy()

		var_0_4 = nil
	end

	if helperButton then
		helperButton:destroy()

		helperButton = nil
	end
end

local function var_0_69(arg_26_0)
	if modules.game_sidebuttons and modules.game_sidebuttons.setButtonVisible then
		modules.game_sidebuttons.setButtonVisible("helperDialog", arg_26_0)
	end
end

function toggle()
	if var_0_4:isVisible() then
		hide()
	else
		show()
	end
end

function hide()
	if var_0_4 then
		g_keyboard.unbindKeyPress("Tab", toggleNextWindow, var_0_4)
		var_0_4:hide()
		var_0_69(false)
		saveSettings()

		if helperButton then
			helperButton:setOn(false)
		end
	end
end

function show()
	if var_0_4 then
		var_0_4:show(true)
		var_0_4:raise()
		var_0_4:focus()
		g_keyboard.bindKeyPress("Tab", toggleNextWindow, var_0_4)
		loadMenu("healingMenu")
		var_0_69(true)

		if helperButton then
			helperButton:setOn(true)
		end

		-- o preview reflete o outfit atual sempre que a janela abre (o evento de
		-- mudanca de outfit nem sempre alcanca o modulo)
		refreshHelperPreview(3)
	end
end

function helperCycleEvent()
	for iter_30_0, iter_30_1 in pairs(var_0_34) do
		var_0_33[iter_30_0] = var_0_33[iter_30_0] + var_0_32.helperCycleTimer

		if var_0_33[iter_30_0] >= iter_30_1.interval then
			var_0_33[iter_30_0] = 0

			local var_30_0 = iter_30_1.action

			if var_30_0 and type(var_30_0) == "function" then
				var_30_0()
			end
		end
	end
end

function setHelperPreviewOutfit(arg_31_0, arg_31_1)
	if not arg_31_0 or not arg_31_1 then
		return
	end

	local var_31_0 = arg_31_1:getOutfit()

	if not var_31_0 or not var_31_0.type or var_31_0.type == 0 then
		arg_31_0:setCreature(nil)

		return
	end

	-- padrao da characterlist: UICreature:setOutfit direto no widget nao renderiza;
	-- precisa de uma Creature propria + setCreature
	local creature = arg_31_0.previewCreature

	if not creature then
		creature = Creature.create()
		arg_31_0.previewCreature = creature
	end

	creature:setOutfit({
		type = var_31_0.type,
		head = var_31_0.head,
		body = var_31_0.body,
		legs = var_31_0.legs,
		feet = var_31_0.feet,
		addons = var_31_0.addons
	})
	creature:setDirection(2)
	arg_31_0:setCreature(creature)
	arg_31_0:setPadding(0)
end

function updateSpellListScrollBar(arg_sb_0)
	-- no RubinOT o trilho da scrollbar fica sempre visivel; so a barrinha (slider)
	-- some quando a lista nao precisa rolar
	local var_sb_0 = arg_sb_0 and arg_sb_0.contentPanel and arg_sb_0.contentPanel.spellList
	local var_sb_1 = arg_sb_0 and arg_sb_0.contentPanel and arg_sb_0.contentPanel.listScrollBar

	if not var_sb_0 or not var_sb_1 then
		return
	end

	local var_sb_2 = 0

	for iter_sb_0, iter_sb_1 in ipairs(var_sb_0:getChildren()) do
		if iter_sb_1:isVisible() then
			var_sb_2 = var_sb_2 + iter_sb_1:getHeight()
		end
	end

	local var_sb_3 = var_sb_2 > var_sb_0:getHeight() - var_sb_0:getPaddingTop()
	local var_sb_4 = var_sb_1:getChildById("sliderButton")

	if var_sb_4 then
		var_sb_4:setVisible(var_sb_3)
	end
end

function onHelperVocationChange()
	-- no login a vocacao chega depois do onGameStart; quando chegar, re-monta o menu
	-- atual para habilitar/desabilitar os paineis que dependem dela (Sio, runas...)
	if not var_0_4 then
		return
	end

	local var_voc_0 = var_0_4.contentPanel.optionsTabBar:getChildById("shooterMenuButton")

	loadMenu(var_voc_0 and var_voc_0:isChecked() and "shooterMenu" or "healingMenu")
end

function refreshHelperPreview(arg_retry_0)
	if not g_game.isOnline() or not var_0_0 or not var_0_2 then
		return
	end

	local var_retry_0 = var_0_2:recursiveGetChildById("playerCreature")

	if not var_retry_0 then
		return
	end

	local var_retry_1 = var_0_0:getOutfit()

	if var_retry_1 and var_retry_1.type and var_retry_1.type > 0 then
		setHelperPreviewOutfit(var_retry_0, var_0_0)
	elseif arg_retry_0 and arg_retry_0 > 0 then
		scheduleEvent(function()
			refreshHelperPreview(arg_retry_0 - 1)
		end, 300)
	end
end

function online()
	var_0_0 = g_game.getLocalPlayer()

	-- LoadedPlayer e do client do RubinOT (personagem logado) e aqui nasce vazio: sem
	-- preencher, isLoaded() e false, saveSettings() saia na porta e o perfil do Helper
	-- nunca era gravado. O id de criatura do Canary e 0x10000000 + guid — estavel por
	-- personagem, e a mesma pasta de characterdata que os analisadores usam.
	if var_0_0 then
		LoadedPlayer:setId(var_0_0:getId())
		LoadedPlayer:setName(var_0_0:getName())
		LoadedPlayer:setVocation(var_0_0:getVocation())
	end

	reset()
	loadSettings()
	loadProfileOptions()
	onLoadHelperData()

	-- o init do modulo sempre liga o Helper; aqui volta pro que o personagem deixou
	if helperConfig.helperEnabled ~= var_0_16 then
		botStatus()
	end

	if var_0_0 and var_0_2 then
		-- no login o outfit do player pode ainda nao ter chegado (type 0) e o primeiro
		-- set de outfit nao dispara onOutfitChange — tentar de novo ate chegar
		refreshHelperPreview(10)

		local var_32_1 = var_0_2:recursiveGetChildById("playerNameLabel")

		if var_32_1 then
			var_32_1:setText(var_0_0:getName())
		end

		updatePresetStatusLabel()
	end

	helperConfig.currentLockedTargetId = 0

	removeEvent(var_0_32.helperCycleEvent)

	var_0_32.helperCycleEvent = cycleEvent(helperCycleEvent, var_0_32.helperCycleTimer)

	resetPartyPanel()

	var_0_14 = true
end

function offline()
	var_0_14 = false

	if var_0_15 then
		removeEvent(var_0_15)

		var_0_15 = nil
	end

	if var_0_9 then
		var_0_9:destroy()

		var_0_9 = nil
	end

	if var_0_10 then
		removeEvent(var_0_10)

		var_0_10 = nil
	end

	local var_33_0 = presetsPanel:recursiveGetChildById("presets")

	if var_33_0 then
		var_33_0:clear()
	end

	removeEvent(var_0_32.helperCycleEvent)
	hide()
	var_0_5:close()
	var_0_5:setParent(nil)
end

function markManualAction()
	var_0_21 = g_clock.millis()
end

function onSpellCooldown(arg_35_0, arg_35_1)
	local var_35_0 = g_clock.millis()

	var_0_36[arg_35_0] = var_35_0 + arg_35_1

	if arg_35_1 > 0 and var_35_0 - var_0_20 > 150 then
		local var_35_1 = var_0_26(arg_35_0)

		if var_35_1 and type(var_35_1.group) == "table" and var_35_1.group[1] then
			var_0_21 = var_35_0
		end
	end

	if arg_35_1 == 0 then
		local var_35_2 = Spells.getSpellByClientId(arg_35_0)

		if var_35_2 and var_35_2.group then
			if type(var_35_2.group) == "table" then
				for iter_35_0, iter_35_1 in pairs(var_35_2.group) do
					var_0_38[iter_35_0] = 0
				end
			else
				var_0_38[var_35_2.group] = 0
			end
		end
	end
end

function onSpellGroupCooldown(arg_36_0, arg_36_1)
	var_0_38[arg_36_0] = g_clock.millis() + arg_36_1
end

function onMultiUseCooldown(arg_37_0)
	var_0_19 = g_clock.millis() + arg_37_0
end

local var_0_70 = {
	[SpellInfo.Default["Energy Wave"].id] = {
		spell = SpellInfo.Default["Energy Wave"],
		normalArea = SpellAreas.AREA_SQUAREWAVE4,
		enlargedArea = SpellAreas.AREA_SQUAREWAVE6
	},
	[SpellInfo.Default["Strong Ice Wave"].id] = {
		spell = SpellInfo.Default["Strong Ice Wave"],
		normalArea = SpellAreas.AREA_SQUAREWAVE3,
		enlargedArea = SpellAreas.AREA_SQUAREWAVE5
	},
	[SpellInfo.Default["Great Death Beam"].id] = {
		spell = SpellInfo.Default["Great Death Beam"],
		normalArea = SpellAreas.AREA_BEAM8,
		enlargedArea = SpellAreas.AREA_BEAM9
	},
	[SpellInfo.Default["Great Energy Beam"].id] = {
		spell = SpellInfo.Default["Great Energy Beam"],
		normalArea = SpellAreas.AREA_BEAM8,
		enlargedArea = SpellAreas.AREA_BEAM9
	},
	[SpellInfo.Default["Front Sweep"].id] = {
		spell = SpellInfo.Default["Front Sweep"],
		normalArea = SpellAreas.AREA_SQUAREWAVE1,
		enlargedArea = SpellAreas.AREA_SQUAREWAVE2
	}
}

function onUpdateSpellArea(arg_38_0)
	var_0_35 = arg_38_0

	for iter_38_0, iter_38_1 in pairs(var_0_70) do
		iter_38_1.spell.area = table.contains(arg_38_0, iter_38_0) and iter_38_1.enlargedArea or iter_38_1.normalArea
	end
end

function getShooterProfileCount()
	local var_39_0 = 0

	for iter_39_0, iter_39_1 in pairs(helperConfig.shooterProfiles) do
		var_39_0 = var_39_0 + 1
	end

	return var_39_0
end

function getShooterProfile()
	local var_40_0 = helperConfig.shooterProfiles[helperConfig.selectedShooterProfile]

	if not var_40_0 then
		return var_0_29
	end

	return var_40_0
end

function loadMenu(arg_41_0)
	local var_41_0 = {
		shooterMenuButton = "shooterMenu",
		healMenuButton = "healingMenu"
	}

	for iter_41_0, iter_41_1 in pairs(var_41_0) do
		local var_41_1 = var_0_4.contentPanel.optionsTabBar:getChildById(iter_41_1)

		if var_41_1 then
			var_41_1:setChecked(false)
		end
	end

	local var_41_2 = var_0_4.contentPanel.optionsTabBar:getChildById(arg_41_0)

	if var_41_2 then
		var_41_2:setChecked(true)
	end

	local var_41_3 = g_game.getLocalPlayer()

	if not var_41_3 then
		var_0_1:show(true)
		shooterPanel:hide()

		return
	end

	local var_41_4 = translateVocation(var_41_3:getVocation())

	if arg_41_0 == "healingMenu" then
		var_0_1:show(true)
		shooterPanel:hide()

		local var_41_5 = "Uses a healing or mana potion when your health or\nmana reaches the defined percentage."

		if var_41_4 == 7 or var_41_4 == 9 then
			var_41_5 = var_41_5 .. "\nClick on this button to change the potion priority:\n  - Icon: Blue (Mana Priority)\n  - Icon: Red  (Health Priority)"
		end

		priorityButton1:setTooltip(var_41_5)
		priorityButton2:setTooltip(var_41_5)
		priorityButton3:setTooltip(var_41_5)
		friendHealingPanel:setVisible(true)
		granSioPanel:setVisible(true)

		local var_41_6 = var_41_4 == 6 or var_41_4 == 9
		local var_41_7 = var_41_4 == 6

		friendHealingPanel:setEnabled(var_41_6)
		granSioPanel:setEnabled(var_41_7)

		local var_41_8 = friendHealingPanel:recursiveGetChildById("blockedOverlay")

		if var_41_8 then
			var_41_8:setVisible(not var_41_6)
		end

		local var_41_9 = granSioPanel:recursiveGetChildById("blockedOverlay")

		if var_41_9 then
			var_41_9:setVisible(not var_41_7)
		end

		friendHealingPanel.secondPanel.enableSio0:setText("Enable Sio")
		friendHealingPanel.secondPanel.enableSio1:setText("Enable Sio")
	elseif arg_41_0 == "shooterMenu" then
		var_0_1:hide()
		shooterPanel:show(true)
		attackSpellPanel3:setVisible(true)
		attackSpellPanel4:setVisible(true)

		local var_41_10 = var_41_4 ~= 8

		runePanel:setVisible(true)
		runePanel:setEnabled(var_41_10)

		local var_41_11 = runePanel:recursiveGetChildById("blockedOverlay")

		if var_41_11 then
			var_41_11:setVisible(not var_41_10)
		end
	end
end

function onCreatureOutfitChange(arg_42_0)
	if not var_0_0 or arg_42_0 ~= var_0_0 then
		return
	end

	if not var_0_2 then
		return
	end

	local var_42_0 = var_0_2:recursiveGetChildById("playerCreature")

	if var_42_0 then
		setHelperPreviewOutfit(var_42_0, var_0_0)
	end
end

function assignTrainingSpell(arg_43_0, arg_43_1)
	local var_43_0 = UIRadioGroup.create()

	window = g_ui.loadUI("spell", g_ui.getRootWidget())

	if not window then
		return true
	end

	window:show(true)
	window:raise()
	window:focus()
	g_client.setInputLockWidget(window)
	var_0_4:hide()

	local var_43_1 = arg_43_1 and "Assign Haste Spell" or "Assign Training Spell"

	window:setText(var_43_1)

	local var_43_2 = translateVocation(var_0_0:getVocation())
	local var_43_3 = modules.gamelib.SpellInfo.Default

	for iter_43_0, iter_43_1 in pairs(var_43_3) do
		if arg_43_1 and not table.contains(var_0_68[var_43_2], iter_43_1.id) then
			-- block empty
		elseif not arg_43_1 and not table.contains(Spells.getGroupIds(iter_43_1), 3) and not table.contains(Spells.getGroupIds(iter_43_1), 2) then
			-- block empty
		elseif not arg_43_1 and table.contains(var_0_68[var_43_2], iter_43_1.id) then
			-- block empty
		elseif table.contains(iter_43_1.vocations, var_43_2) and not var_0_66[iter_43_1.id] then
			local var_43_4 = g_ui.createWidget("SpellPreview", window.contentPanel.spellList)
			local var_43_5 = iter_43_1.clientId

			var_43_0:addWidget(var_43_4)
			var_43_4:setId(iter_43_1.id)
			var_43_4:setText(iter_43_0 .. "\n" .. iter_43_1.words)

			var_43_4.voc = iter_43_1.vocations
			var_43_4.source = SpelllistSettings.Default.iconsFolder
			var_43_4.clip = Spells.getImageClipNormal(var_43_5, "Default")

			var_43_4.image:setImageSource(var_43_4.source)
			var_43_4.image:setImageClip(var_43_4.clip)

			if iter_43_1.level then
				var_43_4.levelLabel:setVisible(true)
				var_43_4.levelLabel:setText(string.format("Level: %d", iter_43_1.level))

				if var_0_0:getLevel() < iter_43_1.level then
					var_43_4.image.gray:setVisible(true)
				end
			end

			local var_43_6 = Spells.getPrimaryGroup(iter_43_1)

			if var_43_6 ~= -1 then
				local var_43_7 = 1

				if var_43_6 == 2 then
					var_43_7 = 23 * (var_43_6 - 1)
				elseif var_43_6 == 3 then
					var_43_7 = 23 * (var_43_6 - 1) - 1
				end

				var_43_4.imageGroup:setImageClip(var_43_7 .. " 25 20 20")
				var_43_4.imageGroup:setVisible(true)
			end

			var_43_4:setSpellPreviewTooltipById(iter_43_1.id, iter_43_0 .. "\n" .. iter_43_1.words)
		end
	end

	local var_43_8 = window.contentPanel.spellList:getChildren()

	table.sort(var_43_8, function(arg_44_0, arg_44_1)
		return arg_44_0:getText() < arg_44_1:getText()
	end)

	for iter_43_2, iter_43_3 in ipairs(var_43_8) do
		window.contentPanel.spellList:moveChildToIndex(iter_43_3, iter_43_2)
	end

	-- como no RubinOT: a scrollbar so aparece quando a lista precisa rolar
	updateSpellListScrollBar(window)

	function var_43_0.onSelectionChange(arg_45_0, arg_45_1)
		if arg_45_1 then
			window.contentPanel.preview:setText(arg_45_1:getText())
			window.contentPanel.preview.image:setImageSource(arg_45_1.source)
			window.contentPanel.preview.image:setImageClip(arg_45_1.clip)
			window.contentPanel.paramLabel:setOn(arg_45_1.param)
			window.contentPanel.paramText:setEnabled(arg_45_1.param)
			window.contentPanel.paramText:clearText()
			-- arg_45_0 e o proprio radiogroup (self do sinal), nao a magia: passa-lo aqui
			-- faz a lista rolar pro topo a cada selecao
			window.contentPanel.spellList:ensureChildVisible(arg_45_1)
		end
	end

	if window.contentPanel.spellList:getChildren() then
		var_43_0:selectWidget(window.contentPanel.spellList:getChildren()[1])
	end

	local function var_43_9(arg_46_0)
		local var_46_0 = var_43_0:getSelectedWidget()

		if not var_46_0 then
			return
		end

		local var_46_1 = var_46_0.source
		local var_46_2 = var_46_0.clip
		local var_46_3 = var_46_0:getId()
		local var_46_4 = var_46_0:getText():match("^(.-)\n")
		local var_46_5 = var_46_0:getText():match("\n(.+)")
		local var_46_6 = tonumber(arg_43_0:getId():match("%d+"))

		if arg_43_1 then
			helperConfig.haste[1].id = tonumber(var_46_3)
		else
			helperConfig.training[1].id = tonumber(var_46_3)

			if helperConfig.training[1].percent == 0 then
				helperConfig.training[1].percent = 100

				updateTrainingPercent("spellTrainingButton0", helperConfig.training[1].percent)
			end
		end

		g_client.setInputLockWidget(nil)
		arg_43_0:setImageSource(var_46_1)
		arg_43_0:setImageClip(var_46_2)
		arg_43_0:setBorderColorTop("#1b1b1b")
		arg_43_0:setBorderColorLeft("#1b1b1b")
		arg_43_0:setBorderColorRight("#757575")
		arg_43_0:setBorderColorBottom("#757575")
		arg_43_0:setBorderWidth(1)
		arg_43_0:setSpellPreviewTooltipById(tonumber(var_46_3), "Spell: " .. var_46_4 .. "\nWords: " .. var_46_5)

		if arg_46_0 then
			var_0_4:show(true)
			window:destroy()
		end
	end

	local function var_43_10()
		var_0_4:show(true)
		g_client.setInputLockWidget(nil)
		window:destroy()
	end

	function window.contentPanel.buttonOk.onClick()
		var_43_9(true)
	end

	function window.contentPanel.buttonApply.onClick()
		var_43_9(false)
	end

	window.contentPanel.buttonClose.onClick = var_43_10

	function window.contentPanel.onEnter()
		var_43_9(true)
	end

	window.onEscape = var_43_10
end

local function var_0_71(arg_51_0)
	if helperConfig.shooterProfiles[arg_51_0] then
		return true, "There is already a preset with this name."
	elseif arg_51_0:len() == 0 then
		return true, "The name cannot be empty."
	elseif arg_51_0:len() > 7 then
		return true, "The name cannot be longer than 7 characters."
	elseif arg_51_0:match("[^%w]") then
		return true, "The name cannot contain special characters or spaces."
	end

	return false
end

function sendRenameOrAddWindow(arg_52_0)
	local var_52_0 = UIRadioGroup.create()

	window = g_ui.loadUI("shooterPreset", g_ui.getRootWidget())

	if not window then
		return true
	end

	if arg_52_0 then
		window:setText("Rename shooter preset")
		window.contentPanel.target:setText(helperConfig.selectedShooterProfile)
	else
		window:setText("Add shooter preset")
		window.contentPanel.target:setText("")
	end

	local var_52_1 = presetsPanel:recursiveGetChildById("presets")

	window:show(true)
	window:raise()
	window:focus()
	window.contentPanel.target:focus()
	g_client.setInputLockWidget(window)
	var_0_4:hide()

	local function var_52_2()
		local var_53_0 = window.contentPanel.warning
		local var_53_1 = false
		local var_53_2 = window.contentPanel.target:getText()
		local var_53_3, var_53_4 = var_0_71(var_53_2)

		if var_53_3 then
			var_53_0:setVisible(true)
			var_53_0:setTooltip(var_53_4)
		elseif not var_53_3 and var_53_0:isVisible() then
			var_53_0:setVisible(false)
			var_53_0:setTooltip("")
		end
	end

	local function var_52_3()
		local var_54_0 = window.contentPanel.target:getText()

		if var_54_0 == helperConfig.selectedShooterProfile then
			return
		end

		if var_0_71(var_54_0) then
			return
		end

		local var_54_1 = helperConfig.selectedShooterProfile
		local var_54_2 = helperConfig.shooterProfiles[var_54_1]

		if var_54_2 then
			helperConfig.shooterProfiles[var_54_0] = var_54_2
			helperConfig.selectedShooterProfile = var_54_0

			var_52_1:addOption(var_54_0)
			var_52_1:setCurrentOption(var_54_0)

			helperConfig.shooterProfiles[var_54_1] = nil

			var_52_1:removeOption(var_54_1)
		end

		var_0_4:show()
		window:destroy()
	end

	local function var_52_4()
		local var_55_0 = window.contentPanel.target:getText()

		for iter_55_0, iter_55_1 in pairs(helperConfig.shooterProfiles) do
			if iter_55_0 == var_55_0 then
				return
			end
		end

		if var_0_71(var_55_0) then
			return
		end

		local var_55_1 = var_0_24(var_0_29)

		helperConfig.shooterProfiles[var_55_0] = var_55_1

		var_52_1:addOption(var_55_0)
		var_52_1:setCurrentOption(var_55_0)
		var_0_4:show()
		window:destroy()
	end

	local function var_52_5()
		var_0_4:show()
		g_client.setInputLockWidget(nil)
		window:destroy()
	end

	window.contentPanel.cancelButton.onClick = var_52_5
	window.onEscape = var_52_5

	function window.contentPanel.target.onTextChange()
		var_52_2()
	end

	if arg_52_0 then
		function window.contentPanel.okButton.onClick()
			var_52_3()
		end

		function window.contentPanel.onEnter()
			var_52_3()
		end
	else
		function window.contentPanel.okButton.onClick()
			var_52_4()
		end

		function window.contentPanel.onEnter()
			var_52_4()
		end
	end
end

function assignSpell(arg_62_0, arg_62_1, arg_62_2, arg_62_3)
	local var_62_0 = UIRadioGroup.create()

	window = g_ui.loadUI("spell", g_ui.getRootWidget())

	if not window then
		return true
	end

	window:show(true)
	window:raise()
	window:focus()
	g_client.setInputLockWidget(window)
	var_0_4:hide()
	window:setText("Assign " .. arg_62_1 .. " Spell")

	local function var_62_11()
		var_0_4:show()
		g_client.setInputLockWidget(nil)
		window:destroy()
	end

	-- Cancel/Escape ligados JA: se o preenchimento da lista abaixo falhar, a janela
	-- ainda fecha em vez de prender o jogador numa modal sem saida
	window.contentPanel.buttonClose.onClick = var_62_11
	window.onEscape = var_62_11

	local var_62_1 = getShooterProfile()
	local var_62_2 = translateVocation(var_0_0:getVocation())
	local var_62_3 = modules.gamelib.SpellInfo.Default

	for iter_62_0, iter_62_1 in pairs(var_62_3) do
		local var_62_4 = Spells.getGroupIds(iter_62_1)

		if not (function(arg_63_0, arg_63_1)
			for iter_63_0, iter_63_1 in ipairs(arg_63_1) do
				if table.contains(arg_63_0, iter_63_1) then
					return true
				end
			end

			return false
		end)(var_62_4, arg_62_2) or not table.contains(iter_62_1.vocations, var_62_2) or var_0_65[iter_62_1.id] or var_0_0:getLevel() < iter_62_1.level or not var_0_42(var_0_0, iter_62_1.id) then
			-- block empty
		else
			local var_62_5 = g_ui.createWidget("SpellPreview", window.contentPanel.spellList)
			local var_62_6 = iter_62_1.clientId

			var_62_0:addWidget(var_62_5)
			var_62_5:setId(iter_62_1.id)
			var_62_5:setText(iter_62_0 .. "\n" .. iter_62_1.words)

			var_62_5.voc = iter_62_1.vocations
			var_62_5.source = SpelllistSettings.Default.iconsFolder
			var_62_5.clip = Spells.getImageClipNormal(var_62_6, "Default")

			var_62_5.image:setImageSource(var_62_5.source)
			var_62_5.image:setImageClip(var_62_5.clip)

			if iter_62_1.level then
				var_62_5.levelLabel:setVisible(true)
				var_62_5.levelLabel:setText(string.format("Level: %d", iter_62_1.level))

				if var_0_0:getLevel() < iter_62_1.level then
					var_62_5.image.gray:setVisible(true)
				end
			end

			local var_62_7 = Spells.getPrimaryGroup(iter_62_1)

			if var_62_7 ~= -1 then
				local var_62_8 = 1

				if var_62_7 == 2 then
					var_62_8 = 23 * (var_62_7 - 1)
				elseif var_62_7 == 3 then
					var_62_8 = 23 * (var_62_7 - 1) - 1
				end

				var_62_5.imageGroup:setImageClip(var_62_8 .. " 25 20 20")
				var_62_5.imageGroup:setVisible(true)
			end

			var_62_5:setSpellPreviewTooltipById(iter_62_1.id, iter_62_0 .. "\n" .. iter_62_1.words)
		end
	end

	local var_62_9 = window.contentPanel.spellList:getChildren()

	table.sort(var_62_9, function(arg_64_0, arg_64_1)
		return arg_64_0:getText() < arg_64_1:getText()
	end)

	for iter_62_2, iter_62_3 in ipairs(var_62_9) do
		window.contentPanel.spellList:moveChildToIndex(iter_62_3, iter_62_2)
	end

	-- como no RubinOT: a scrollbar so aparece quando a lista precisa rolar
	updateSpellListScrollBar(window)

	function var_62_0.onSelectionChange(arg_65_0, arg_65_1)
		if arg_65_1 then
			window.contentPanel.preview:setText(arg_65_1:getText())
			window.contentPanel.preview.image:setImageSource(arg_65_1.source)
			window.contentPanel.preview.image:setImageClip(arg_65_1.clip)
			window.contentPanel.paramLabel:setOn(arg_65_1.param)
			window.contentPanel.paramText:setEnabled(arg_65_1.param)
			window.contentPanel.paramText:clearText()
			-- idem: a magia selecionada e arg_65_1 (ver assignTrainingSpell)
			window.contentPanel.spellList:ensureChildVisible(arg_65_1)
		end
	end

	if window.contentPanel.spellList:getChildren() then
		var_62_0:selectWidget(window.contentPanel.spellList:getChildren()[1])
	end

	window:recursiveGetChildById("tick"):setChecked(true)
	window:recursiveGetChildById("tick"):setEnabled(false)

	local function var_62_10(arg_66_0, arg_66_1)
		local var_66_0 = var_62_0:getSelectedWidget()

		if not var_66_0 then
			return
		end

		local var_66_1 = getShooterProfile()
		local var_66_2 = var_66_0.source
		local var_66_3 = var_66_0.clip
		local var_66_4 = var_66_0:getId()
		local var_66_5 = var_66_0:getText():match("^(.-)\n")
		local var_66_6 = var_66_0:getText():match("\n(.+)")
		local var_66_7 = tonumber(arg_62_0:getId():match("%d+"))

		if arg_62_0:getId():find("attackSpellButton") then
			var_66_1.spells[var_66_7 + 1].id = tonumber(var_66_4)
		else
			arg_62_3[var_66_7 + 1].id = tonumber(var_66_4)
		end

		resetMagicShooterRotation()
		g_client.setInputLockWidget(nil)
		arg_62_0:setImageSource(var_66_2)
		arg_62_0:setImageClip(var_66_3)
		arg_62_0:setBorderColorTop("#1b1b1b")
		arg_62_0:setBorderColorLeft("#1b1b1b")
		arg_62_0:setBorderColorRight("#757575")
		arg_62_0:setBorderColorBottom("#757575")
		arg_62_0:setBorderWidth(1)
		arg_62_0:setSpellPreviewTooltipById(tonumber(var_66_4), "Spell: " .. var_66_5 .. "\nWords: " .. var_66_6)

		if arg_62_0:getId():find("attackSpellButton") then
			local var_66_8 = shooterPanel:recursiveGetChildById("countMinCreature" .. var_66_7)
			local var_66_9 = shooterPanel:recursiveGetChildById("conditionSetting" .. var_66_7)
			local var_66_10 = shooterPanel:recursiveGetChildById("selfCast" .. var_66_7)

			if var_66_10 then
				var_66_10:destroy()
			end

			local var_66_11 = Spells.getSpellByClientId(tonumber(var_66_4))

			if var_66_11 then
				if not table.contains(var_0_58, var_66_11.id) and var_66_9 then
					var_66_9:setTooltip(tr("Cast if have +1 creatures"))
				end

				if not var_0_62(var_66_11) and not var_0_60(var_66_11) and not table.contains(var_0_58, var_66_11.id) then
					var_66_1.spells[var_66_7 + 1].creatures = 1

					var_66_8:setCurrentOption("1+")
					var_66_8:disable()

					if var_66_9 then
						var_66_9:setChecked(var_66_1.spells[var_66_7 + 1].forceCast)
						var_66_9:setVisible(true)
					end
				else
					var_66_8:enable()

					if var_66_9 then
						var_66_9:setChecked(false)
						var_66_9:setVisible(false)

						var_66_1.spells[var_66_7 + 1].forceCast = false
					end
				end

				setupCastModeBadge(var_66_7, var_66_11)
				setupRepeatBadge(var_66_7, var_66_11)
				setupCycleBadge(var_66_7, var_66_11)
			end
		end

		if arg_66_0 then
			var_0_4:show()
			window:destroy()
		end
	end

	function window.contentPanel.buttonOk.onClick()
		var_62_10(true)
	end

	function window.contentPanel.buttonApply.onClick()
		var_62_10(false)
	end

	function window.contentPanel.onEnter()
		var_62_10(true)
	end
end

function assignRune(arg_71_0, arg_71_1, arg_71_2, arg_71_3)
	g_mouse.updateGrabber(var_0_3, "target")
	var_0_3:grabMouse()
	var_0_4:hide()
	g_mouse.pushCursor("target")

	function var_0_3.onMouseRelease(arg_72_0, arg_72_1, arg_72_2)
		onAssignRune(arg_72_0, arg_72_1, arg_72_2, arg_71_0)
	end
end

function onAssignRune(arg_73_0, arg_73_1, arg_73_2, arg_73_3)
	g_mouse.updateGrabber(var_0_3, "target")
	var_0_3:ungrabMouse()
	var_0_4:show()
	g_mouse.popCursor("target")

	var_0_3.onMouseRelease = nil

	local var_73_0 = g_ui.getRootWidget()

	if not var_73_0 then
		return true
	end

	local var_73_1 = var_73_0:recursiveGetChildByPos(arg_73_1, false)

	if not var_73_1 then
		return true
	end

	local var_73_2 = 0

	if var_73_1:getClassName() == "UIItem" and not var_73_1:isVirtual() then
		local var_73_3 = var_73_1:getItem()

		if var_73_3 then
			var_73_2 = var_73_3:getId()
		end
	elseif var_73_1:getClassName() == "UIGameMap" then
		local var_73_4 = var_73_1:getTile(arg_73_1)

		if var_73_4 then
			local var_73_5 = var_73_4:getTopUseThing()

			if var_73_5 then
				var_73_2 = var_73_5:getId()
			end
		end
	end

	local var_73_6 = Spells.getRuneSpellByItem(var_73_2)

	if var_73_6 and var_73_6.group == 1 then
		if var_73_6.vocations and not table.contains(var_73_6.vocations, translateVocation(var_0_0:getVocation())) then
			modules.game_textmessage.displayFailureMessage(tr("Your vocation can not use this rune."))

			return true
		end

		updateRuneButton(arg_73_3, var_73_2, var_73_6)
	else
		modules.game_textmessage.displayFailureMessage(tr("Invalid rune!"))
	end
end

function updateRuneButton(arg_74_0, arg_74_1, arg_74_2)
	arg_74_0:setImageSource("/images/ui/item")

	if not arg_74_0:getChildById("runeItem") then
		g_ui.createWidget("RuneItem", arg_74_0):setId("runeItem")
	end

	arg_74_0:getChildById("runeItem"):setItemId(arg_74_1)

	local var_74_0 = string.format(arg_74_2.name .. " %s", arg_74_2.area and "(Area Target)" or "(Single Target)")

	arg_74_0:setSpellPreviewTooltipById(arg_74_2.id, var_74_0)
	resetMagicShooterRotation()

	local var_74_1 = getShooterProfile()
	local var_74_2 = arg_74_0:getId()
	local var_74_3 = tonumber(var_74_2:match("%d+"))
	local var_74_4 = runePanel:recursiveGetChildById("countMinCreature" .. var_74_3)
	local var_74_5 = runePanel:recursiveGetChildById("conditionSetting" .. var_74_3)

	var_74_1.runes[var_74_3 + 1].id = arg_74_1
	var_74_1.runes[var_74_3 + 1].creatures = var_74_1.runes[var_74_3 + 1].creatures

	setupRuneCastModeBadge(var_74_3)

	local var_74_6 = Spells.getRuneSpellByItem(arg_74_1)

	if var_74_6 and not var_74_6.area then
		var_74_4:setCurrentOption("1+")
		var_74_4:disable()
		var_74_5:setChecked(var_74_1.runes[var_74_3 + 1].forceCast)
		var_74_5:setVisible(true)

		var_74_1.runes[var_74_3 + 1].creatures = 1

		return
	end

	var_74_1.runes[var_74_3 + 1].forceCast = false

	var_74_5:setChecked(false)
	var_74_5:setVisible(false)
	var_74_4:enable()
end

function getPotionInfoById(arg_75_0)
	for iter_75_0, iter_75_1 in pairs(var_0_67) do
		if arg_75_0 == iter_75_1.id then
			return true, iter_75_1.name
		end
	end

	return false, "Unknown Potion"
end

function isHealthPotion(arg_76_0)
	for iter_76_0, iter_76_1 in ipairs(var_0_67) do
		if iter_76_1.id == arg_76_0 and iter_76_1.type == "health" then
			return true
		end
	end

	return false
end

function isManaPotion(arg_77_0)
	for iter_77_0, iter_77_1 in ipairs(var_0_67) do
		if iter_77_1.id == arg_77_0 and iter_77_1.type == "mana" then
			return true
		end
	end

	return false
end

function usePotion(arg_78_0)
	local var_78_0 = g_game.getLocalPlayer()

	if not var_78_0 then
		return
	end

	if var_0_37(var_0_31.id) > g_clock.millis() then
		return true
	end

	if var_0_19 > g_clock.millis() then
		return true
	end

	helperConfig.magicShooterOnHold = true

	if var_78_0:getInventoryCount(arg_78_0) > 0 then
		g_game.doThing(false)
		g_game.useInventoryItemWith(arg_78_0, var_78_0, 0, true)
		g_game.doThing(true)

		var_0_36[var_0_31.id] = g_clock.millis() + var_0_31.exhaustion
	end

	helperConfig.magicShooterOnHold = false
end

function assignPotionEvent(arg_79_0)
	g_mouse.updateGrabber(var_0_3, "target")
	var_0_3:grabMouse()
	var_0_4:hide()
	g_mouse.pushCursor("target")

	function var_0_3.onMouseRelease(arg_80_0, arg_80_1, arg_80_2)
		onAssignPotion(arg_80_0, arg_80_1, arg_80_2, arg_79_0)
	end
end

function onAssignPotion(arg_81_0, arg_81_1, arg_81_2, arg_81_3)
	g_mouse.updateGrabber(var_0_3, "target")
	var_0_3:ungrabMouse()
	var_0_4:show()
	g_mouse.popCursor("target")

	var_0_3.onMouseRelease = nil

	local var_81_0 = g_ui.getRootWidget()

	if not var_81_0 then
		return true
	end

	local var_81_1 = var_81_0:recursiveGetChildByPos(arg_81_1, false)

	if not var_81_1 then
		return true
	end

	local var_81_2 = 0

	if var_81_1:getClassName() == "UIItem" and not var_81_1:isVirtual() then
		local var_81_3 = var_81_1:getItem()

		if var_81_3 then
			var_81_2 = var_81_3:getId()
		end
	elseif var_81_1:getClassName() == "UIGameMap" then
		local var_81_4 = var_81_1:getTile(arg_81_1)

		if var_81_4 then
			local var_81_5 = var_81_4:getTopUseThing()

			if var_81_5 then
				var_81_2 = var_81_5:getId()
			end
		end
	end

	local var_81_6, var_81_7 = getPotionInfoById(var_81_2)

	if var_81_6 then
		updatePotionButton(arg_81_3, var_81_2, var_81_7)
	else
		modules.game_textmessage.displayFailureMessage(tr("Invalid potion!"))
	end
end

function updatePotionButton(arg_82_0, arg_82_1, arg_82_2)
	arg_82_0:setImageSource("/images/ui/item")

	if not arg_82_0:getChildById("potionItem") then
		g_ui.createWidget("PotionItem", arg_82_0):setId("potionItem")
	end

	local var_82_0 = arg_82_0:getChildById("potionItem")

	var_82_0:setItemId(arg_82_1)
	var_82_0:setTooltip(arg_82_2)

	local var_82_1 = arg_82_0:getId()
	local var_82_2 = tonumber(var_82_1:match("%d+"))
	local var_82_3 = var_0_1:recursiveGetChildById("priority" .. var_82_2)

	helperConfig.potions[var_82_2 + 1].id = arg_82_1
	helperConfig.potions[var_82_2 + 1].percent = helperConfig.potions[var_82_2 + 1].percent

	if arg_82_1 == 7642 or arg_82_1 == 23374 then
		helperConfig.potions[var_82_2 + 1].priority = 1

		var_82_3:setImageSource("/images/skin/show-gui-help-red")
		var_82_3:setTooltip("This potion is healing health...")
		var_82_3:setActionId(1)
	else
		helperConfig.potions[var_82_2 + 1].priority = 0

		var_82_3:setImageSource("/images/skin/show-gui-help-grey")
		var_82_3:setActionId(0)

		local var_82_4 = translateVocation(var_0_0:getVocation())

		if var_82_4 == 7 or var_82_4 == 9 then
			var_82_3:setTooltip("Uses a healing or mana potion when your health or\nmana reaches the defined percentage.\nClick on this button to change the potion priority:\n  - Icon: Blue (Mana Priority)\n  - Icon: Red  (Health Priority)")
		else
			var_82_3:setTooltip("Uses a healing or mana potion when your health or\nmana reaches the defined percentage.")
		end
	end
end

function updateButton(arg_83_0)
	local var_83_0 = getShooterProfile()
	local var_83_1 = tonumber(arg_83_0:getId():match("%d+"))

	function arg_83_0.onMousePress(arg_84_0, arg_84_1, arg_84_2)
		if arg_84_2 == MouseRightButton then
			local var_84_0 = g_ui.createWidget("PopupMenu")

			var_84_0:setGameMenu(true)

			local var_84_1 = arg_83_0:getId()

			if var_84_1:find("runeShooterButton") then
				if var_83_0.runes[var_83_1 + 1].id > 0 then
					var_84_0:addOption(tr("Edit Rune"), function()
						assignRune(arg_83_0)
					end)
					var_84_0:addOption(tr("Remove"), function()
						removeAction("rune", arg_83_0)
					end)
				else
					var_84_0:addOption(tr("Assign Rune"), function()
						assignRune(arg_83_0)
					end)
				end
			elseif var_84_1:find("attackSpellButton") then
				if var_83_0.spells[var_83_1 + 1].id > 0 then
					var_84_0:addOption(tr("Edit Spell"), function()
						assignSpell(arg_83_0, "Aggressive", {
							1,
							4,
							8
						}, var_83_0.spells)
					end)
					var_84_0:addOption(tr("Remove"), function()
						removeAction("shooter", arg_83_0)
					end)
				else
					var_84_0:addOption(tr("Assign Spell"), function()
						assignSpell(arg_83_0, "Aggressive", {
							1,
							4,
							8
						}, var_83_0.spells)
					end)
				end
			elseif var_84_1:find("spellButton") then
				if helperConfig.spells[var_83_1 + 1].id > 0 then
					var_84_0:addOption(tr("Edit Spell"), function()
						assignSpell(arg_83_0, "Healing", {
							2
						}, helperConfig.spells)
					end)
					var_84_0:addOption(tr("Remove"), function()
						removeAction("spell", arg_83_0)
					end)
				else
					var_84_0:addOption(tr("Assign Spell"), function()
						assignSpell(arg_83_0, "Healing", {
							2
						}, helperConfig.spells)
					end)
				end
			elseif var_84_1:find("potionButton") then
				if helperConfig.potions[var_83_1 + 1].id > 0 then
					var_84_0:addOption(tr("Edit Potion"), function()
						assignPotionEvent(arg_83_0)
					end)
					var_84_0:addOption(tr("Remove"), function()
						removeAction("potion", arg_83_0)
					end)
				else
					var_84_0:addOption(tr("Assign Potion"), function()
						assignPotionEvent(arg_83_0)
					end)
				end
			elseif var_84_1:find("spellTrainingButton") then
				if helperConfig.training[var_83_1 + 1].id > 0 then
					var_84_0:addOption(tr("Edit Training Spell"), function()
						assignTrainingSpell(arg_83_0)
					end)
					var_84_0:addOption(tr("Remove"), function()
						removeAction("training", arg_83_0)
					end)
				else
					var_84_0:addOption(tr("Assign Training Spell"), function()
						assignTrainingSpell(arg_83_0)
					end)
				end
			elseif var_84_1:find("hasteButton") then
				if helperConfig.haste[var_83_1 + 1].id > 0 then
					var_84_0:addOption(tr("Edit Haste Spell"), function()
						assignTrainingSpell(arg_83_0, true)
					end)
					var_84_0:addOption(tr("Remove"), function()
						removeAction("haste", arg_83_0)
					end)
				else
					var_84_0:addOption(tr("Assign Haste Spell"), function()
						assignTrainingSpell(arg_83_0, true)
					end)
				end
			elseif var_84_1:find("autoTrainingItem") then
				if not arg_83_0.potionItem or arg_83_0.potionItem:getItemId() == 0 then
					var_84_0:addOption(tr("Select exercise weapon"), function()
						assignExerciseEvent(arg_83_0)
					end)
				else
					var_84_0:addOption(tr("Remove"), function()
						removeAction("exercise", arg_83_0)
					end)
				end
			end

			var_84_0:display(arg_84_1)

			return true
		end

		return false
	end
end

function onPartyDataClear()
	if not var_0_7 or not var_0_8 then
		return
	end

	var_0_7:destroyChildren()
	var_0_8:destroyChildren()
	resetPartyPanel()
end

function onPartyDataUpdate(arg_106_0)
	if table.empty(arg_106_0) or not var_0_7 or not var_0_8 then
		return
	end

	if #arg_106_0 - 1 ~= var_0_7:getChildCount() then
		var_0_7:destroyChildren()
		var_0_8:destroyChildren()
		resetPartyPanel()

		for iter_106_0, iter_106_1 in pairs(arg_106_0) do
			local var_106_0 = g_map.getCreatureById(iter_106_1.id)

			if var_106_0 and not var_106_0:isLocalPlayer() and var_106_0:isPlayer() and var_106_0:isPartyMember() then
				local var_106_1 = g_ui.createWidget("PlayerName", var_0_7)
				local var_106_2 = g_ui.createWidget("PlayerName", var_0_8)

				var_106_1:setText(iter_106_1.name)
				var_106_2:setText(iter_106_1.name)

				var_106_1.creature = var_106_0
				var_106_2.creature = var_106_0
			end
		end
	end
end

function resetPartyPanel()
	local var_107_0 = var_0_1:recursiveGetChildById("friendHealingPanel")
	local var_107_1 = var_0_1:recursiveGetChildById("granSioPanel")
	local var_107_2 = g_game.getLocalPlayer()

	if not var_107_2 or not var_107_2:isPartyMember() then
		var_0_7:destroyChildren()
		var_0_8:destroyChildren()

		for iter_107_0 = 0, 1 do
			var_107_0:recursiveGetChildById("healPercent" .. iter_107_0):setEnabled(false)
			var_107_1:recursiveGetChildById("healPercent" .. iter_107_0):setEnabled(false)
			var_107_0:recursiveGetChildById("enableSio" .. iter_107_0):setEnabled(false)
			var_107_1:recursiveGetChildById("enableSio" .. iter_107_0):setChecked(false)
			var_107_0:recursiveGetChildById("friendButton" .. iter_107_0):setCreature(nil)
			var_107_1:recursiveGetChildById("friendButton" .. iter_107_0):setCreature(nil)
			var_107_0:recursiveGetChildById("friendButton" .. iter_107_0):setImageSource("/images/store/bazaar-add-item")
			var_107_1:recursiveGetChildById("friendButton" .. iter_107_0):setImageSource("/images/store/bazaar-add-item")

			helperConfig.friendhealing[iter_107_0 + 1].name = ""
			helperConfig.friendhealing[iter_107_0 + 1].percent = 0
			helperConfig.friendhealing[iter_107_0 + 1].enabled = false
			helperConfig.gransiohealing[iter_107_0 + 1].name = ""
			helperConfig.gransiohealing[iter_107_0 + 1].percent = 0
			helperConfig.gransiohealing[iter_107_0 + 1].enabled = false
		end

		return
	end

	if not var_107_0:recursiveGetChildById("healPercent0"):isEnabled() then
		for iter_107_1 = 0, 1 do
			var_107_0:recursiveGetChildById("healPercent" .. iter_107_1):setEnabled(true)
			var_107_0:recursiveGetChildById("enableSio" .. iter_107_1):setEnabled(true)
			var_107_0:recursiveGetChildById("friendButton" .. iter_107_1):setEnabled(true)
		end
	end

	if not var_107_1:recursiveGetChildById("healPercent0"):isEnabled() then
		for iter_107_2 = 0, 1 do
			var_107_1:recursiveGetChildById("healPercent" .. iter_107_2):setEnabled(true)
			var_107_1:recursiveGetChildById("enableSio" .. iter_107_2):setEnabled(true)
			var_107_1:recursiveGetChildById("friendButton" .. iter_107_2):setEnabled(true)
		end
	end
end

function onAddPartyMember(arg_108_0)
	local var_108_0 = tonumber(arg_108_0:getId():match("%d+"))
	local var_108_1 = var_0_1:recursiveGetChildById("secondPanel")
	local var_108_2 = var_0_7:getFocusedChild()

	if not var_108_2 then
		return true
	end

	local var_108_3 = var_0_1:recursiveGetChildById("friendHealingPanel")
	local var_108_4 = var_108_3:recursiveGetChildById("enableSio" .. var_108_0) and var_108_3:recursiveGetChildById("enableSio" .. var_108_0):isChecked()
	local var_108_5 = var_108_1:recursiveGetChildById("healPercent" .. var_108_0):getCurrentOption().text

	if arg_108_0:getImageSource() == "/images/store/clean-button" then
		helperConfig.friendhealing[var_108_0 + 1].name = ""
		helperConfig.friendhealing[var_108_0 + 1].percent = 0
		helperConfig.friendhealing[var_108_0 + 1].enabled = false

		arg_108_0:setCreature(nil)
		arg_108_0:setImageSource("/images/store/bazaar-add-item")
		manageSioSettings(false, var_108_0)
	else
		if var_108_2:getText() == helperConfig.friendhealing[1].name or var_108_2:getText() == helperConfig.friendhealing[2].name then
			return true
		end

		helperConfig.friendhealing[var_108_0 + 1].name = var_108_2:getText()
		helperConfig.friendhealing[var_108_0 + 1].percent = tonumber(var_108_5:match("%d+"))
		helperConfig.friendhealing[var_108_0 + 1].enabled = var_108_4

		arg_108_0:setCreature(var_108_2.creature)
		arg_108_0:setImageSource("/images/store/clean-button")
		manageSioSettings(true, var_108_0)
	end
end

function onAddPartyGranSioMember(arg_109_0)
	local var_109_0 = tonumber(arg_109_0:getId():match("%d+"))
	local var_109_1 = var_0_1:recursiveGetChildById("secondPanel2")
	local var_109_2 = var_0_8:getFocusedChild()

	if not var_109_2 then
		return true
	end

	local var_109_3 = var_0_1:recursiveGetChildById("granSioPanel")
	local var_109_4 = var_109_3:recursiveGetChildById("enableSio" .. var_109_0) and var_109_3:recursiveGetChildById("enableSio" .. var_109_0):isChecked()
	local var_109_5 = var_109_1:recursiveGetChildById("healPercent" .. var_109_0):getCurrentOption().text

	if arg_109_0:getImageSource() == "/images/store/clean-button" then
		helperConfig.gransiohealing[var_109_0 + 1].name = ""
		helperConfig.gransiohealing[var_109_0 + 1].percent = 0
		helperConfig.gransiohealing[var_109_0 + 1].enabled = false

		arg_109_0:setCreature(nil)
		arg_109_0:setImageSource("/images/store/bazaar-add-item")
		manageGranSioSettings(false, var_109_0)
	else
		if var_109_2:getText() == helperConfig.gransiohealing[1].name or var_109_2:getText() == helperConfig.gransiohealing[2].name then
			return true
		end

		helperConfig.gransiohealing[var_109_0 + 1].name = var_109_2:getText()
		helperConfig.gransiohealing[var_109_0 + 1].percent = tonumber(var_109_5:match("%d+"))
		helperConfig.gransiohealing[var_109_0 + 1].enabled = var_109_4

		arg_109_0:setCreature(var_109_2.creature)
		arg_109_0:setImageSource("/images/store/clean-button")
		manageGranSioSettings(true, var_109_0)
	end
end

function manageSioSettings(arg_110_0, arg_110_1)
	local var_110_0 = var_0_1:recursiveGetChildById("friendHealingPanel")

	var_110_0:recursiveGetChildById("healPercent" .. arg_110_1):setEnabled(arg_110_0)
	var_110_0:recursiveGetChildById("enableSio" .. arg_110_1):setEnabled(arg_110_0)

	if not arg_110_0 then
		var_110_0:recursiveGetChildById("enableSio" .. arg_110_1):setChecked(false)
	end
end

function manageGranSioSettings(arg_111_0, arg_111_1)
	local var_111_0 = var_0_1:recursiveGetChildById("granSioPanel")

	var_111_0:recursiveGetChildById("healPercent" .. arg_111_1):setEnabled(arg_111_0)
	var_111_0:recursiveGetChildById("enableSio" .. arg_111_1):setEnabled(arg_111_0)

	if not arg_111_0 then
		var_111_0:recursiveGetChildById("enableSio" .. arg_111_1):setChecked(false)
	end
end

function onEnableSio(arg_112_0, arg_112_1)
	local var_112_0 = tonumber(arg_112_0:getId():match("%d+"))

	helperConfig.friendhealing[var_112_0 + 1].enabled = arg_112_1
end

function onEnableGranSio(arg_113_0, arg_113_1)
	local var_113_0 = tonumber(arg_113_0:getId():match("%d+"))

	helperConfig.gransiohealing[var_113_0 + 1].enabled = arg_113_1
end

function onEnableTraining(arg_114_0, arg_114_1)
	if helperConfig.haste[1].enabled then
		var_0_2:recursiveGetChildById("enableHaste0"):setChecked(false)
	end

	local var_114_0 = tonumber(arg_114_0:match("%d+"))

	helperConfig.training[var_114_0 + 1].enabled = arg_114_1
end

function updateHealingPercent(arg_115_0, arg_115_1)
	local var_115_0 = string.match(arg_115_0, "%d+")

	if not var_115_0 then
		return
	end

	local var_115_1 = tonumber(var_115_0)
	local var_115_2 = helperConfig.spells[var_115_1 + 1]

	if string.find(arg_115_0, "add") then
		if var_115_2.percent + 1 > 99 then
			var_0_1:recursiveGetChildById("addPercentButton" .. var_115_1):setEnabled(false)

			return
		end

		var_0_1:recursiveGetChildById("rmvPercentButton" .. var_115_1):setEnabled(true)

		var_115_2.percent = var_115_2.percent + 1

		var_0_1:recursiveGetChildById("spellPercentLabel" .. var_115_1):setText(var_115_2.percent .. "%")
	elseif string.find(arg_115_0, "rmv") then
		if var_115_2.percent - 1 < 1 then
			var_0_1:recursiveGetChildById("rmvPercentButton" .. var_115_1):setEnabled(false)

			return
		end

		var_0_1:recursiveGetChildById("addPercentButton" .. var_115_1):setEnabled(true)

		var_115_2.percent = var_115_2.percent - 1

		var_0_1:recursiveGetChildById("spellPercentLabel" .. var_115_1):setText(var_115_2.percent .. "%")
	end

	cachedSpells = table.copy(helperConfig.spells)

	table.sort(cachedSpells, function(arg_116_0, arg_116_1)
		return arg_116_0.percent < arg_116_1.percent
	end)
end

function updateMagicShooterPercent(arg_117_0, arg_117_1)
	local var_117_0 = string.match(arg_117_0, "%d+")

	if not var_117_0 then
		return
	end

	local var_117_1 = getShooterProfile()
	local var_117_2 = tonumber(var_117_0)
	local var_117_3 = var_117_1.spells[var_117_2 + 1]
	local var_117_4 = shooterPanel:recursiveGetChildById("spellPercentLabel" .. var_117_2)

	if string.find(arg_117_0, "add") then
		if var_117_3.percent >= 99 then
			shooterPanel:recursiveGetChildById("addPercentButton" .. var_117_2):setEnabled(false)

			return
		end

		var_117_3.percent = var_117_3.percent + 1

		var_117_4:setText(var_117_3.percent .. "%")

		if var_117_3.percent >= 99 then
			shooterPanel:recursiveGetChildById("addPercentButton" .. var_117_2):setEnabled(false)
		end

		shooterPanel:recursiveGetChildById("rmvPercentButton" .. var_117_2):setEnabled(true)
	elseif string.find(arg_117_0, "rmv") then
		if var_117_3.percent <= 1 then
			shooterPanel:recursiveGetChildById("rmvPercentButton" .. var_117_2):setEnabled(false)

			return
		end

		var_117_3.percent = var_117_3.percent - 1

		var_117_4:setText(var_117_3.percent .. "%")

		if var_117_3.percent <= 1 then
			shooterPanel:recursiveGetChildById("rmvPercentButton" .. var_117_2):setEnabled(false)
		end

		shooterPanel:recursiveGetChildById("addPercentButton" .. var_117_2):setEnabled(true)
	end
end

function updateRuneShooterCreatures(arg_118_0, arg_118_1, arg_118_2)
	if not var_0_14 then
		return
	end

	getShooterProfile().runes[arg_118_1 + 1].creatures = tonumber(arg_118_2)
end

function updateRuneShooterPriority(arg_119_0, arg_119_1)
	if not var_0_14 then
		return
	end

	getShooterProfile().runes[arg_119_0 + 1].priority = tonumber(arg_119_1)

	resetMagicShooterRotation()
end

function updatePotionPercent(arg_120_0, arg_120_1)
	local var_120_0 = string.match(arg_120_0, "%d+")

	if not var_120_0 then
		return
	end

	local var_120_1 = tonumber(var_120_0)
	local var_120_2 = helperConfig.potions[var_120_1 + 1]

	if string.find(arg_120_0, "add") then
		if var_120_2.percent + 1 > 99 then
			var_0_1:recursiveGetChildById("addPotionPercentButton" .. var_120_1):setEnabled(false)

			return
		end

		var_0_1:recursiveGetChildById("rmvPotionPercentButton" .. var_120_1):setEnabled(true)

		var_120_2.percent = var_120_2.percent + 1

		var_0_1:recursiveGetChildById("potionPercentLabel" .. var_120_1):setText(var_120_2.percent .. "%")
	elseif string.find(arg_120_0, "rmv") then
		if var_120_2.percent - 1 < 1 then
			var_0_1:recursiveGetChildById("rmvPotionPercentButton" .. var_120_1):setEnabled(false)

			return
		end

		var_0_1:recursiveGetChildById("addPotionPercentButton" .. var_120_1):setEnabled(true)

		var_120_2.percent = var_120_2.percent - 1

		var_0_1:recursiveGetChildById("potionPercentLabel" .. var_120_1):setText(var_120_2.percent .. "%")
	end
end

function updateFriendHealingPercent(arg_121_0, arg_121_1)
	helperConfig.friendhealing[arg_121_0 + 1].percent = tonumber(arg_121_1)
end

function updateGranSioPercent(arg_122_0, arg_122_1)
	helperConfig.gransiohealing[arg_122_0 + 1].percent = tonumber(arg_122_1)
end

function castHealingSpell(arg_123_0)
	local var_123_0 = Spells.getSpellByClientId(tonumber(arg_123_0))

	if not var_123_0 or var_123_0.id == 0 then
		return false
	end

	if isSpellOnCooldown(var_123_0) then
		return false
	end

	if var_123_0.soul > 0 then
		if var_0_0:getSoul() < var_123_0.soul then
			return false
		end

		if var_123_0.source and not hasItemInBackpack(var_123_0.source) then
			return false
		end
	end

	g_game.doThing(false)
	g_game.talk(var_123_0.words, true)
	g_game.doThing(true)

	return true
end

function checkHealthHealing()
	if not var_0_16 then
		return false
	end

	local var_124_0 = var_0_0:getHealth() / var_0_0:getMaxHealth() * 100
	local var_124_1 = {}

	for iter_124_0, iter_124_1 in pairs(helperConfig.potions) do
		if iter_124_1.priority < 2 then
			table.insert(var_124_1, iter_124_1)
		end
	end

	table.sort(var_124_1, function(arg_125_0, arg_125_1)
		if arg_125_0.percent == arg_125_1.percent then
			return arg_125_0.priority < arg_125_1.priority
		else
			return arg_125_0.percent < arg_125_1.percent
		end
	end)

	for iter_124_2, iter_124_3 in ipairs(var_124_1) do
		if hasItemInBackpack(iter_124_3.id) and isHealthPotion(iter_124_3.id) and var_124_0 <= iter_124_3.percent then
			usePotion(iter_124_3.id)
		end
	end

	local var_124_2 = {}

	for iter_124_4, iter_124_5 in pairs(helperConfig.spells) do
		table.insert(var_124_2, iter_124_5)
	end

	table.sort(var_124_2, function(arg_126_0, arg_126_1)
		if arg_126_0.percent == arg_126_1.percent then
			return arg_126_0.id < arg_126_1.id
		else
			return arg_126_0.percent < arg_126_1.percent
		end
	end)

	for iter_124_6, iter_124_7 in ipairs(var_124_2) do
		if var_0_65[iter_124_7.id] then
			-- block empty
		elseif var_124_0 <= iter_124_7.percent then
			castHealingSpell(iter_124_7.id)
		end
	end
end

var_0_34.checkHealthHealing.action = checkHealthHealing

function hasItemInBackpack(arg_127_0)
	return var_0_0 and type(var_0_0) == "userdata" and var_0_0:getInventoryCount(arg_127_0, 0) > 0
end

function checkManaHealing(arg_128_0, arg_128_1)
	local var_128_0 = arg_128_0 / arg_128_1 * 100

	for iter_128_0, iter_128_1 in ipairs(helperConfig.potions) do
		if isManaPotion(iter_128_1.id) then
			helperConfig.potions[iter_128_0].percent = tonumber(iter_128_1.percent) or 0
		end
	end

	local var_128_1 = false

	for iter_128_2, iter_128_3 in ipairs(helperConfig.potions) do
		local var_128_2 = var_0_0:getHealth() / var_0_0:getMaxHealth() * 100

		if hasItemInBackpack(iter_128_3.id) and isHealthPotion(iter_128_3.id) and iter_128_3.priority ~= 2 and var_128_2 <= iter_128_3.percent then
			var_128_1 = true
		end
	end

	if var_128_1 then
		return
	end

	local var_128_3 = {}

	for iter_128_4, iter_128_5 in ipairs(helperConfig.potions) do
		if isManaPotion(iter_128_5.id) or iter_128_5.priority == 2 then
			table.insert(var_128_3, iter_128_5)
		end
	end

	table.sort(var_128_3, function(arg_129_0, arg_129_1)
		return arg_129_0.percent < arg_129_1.percent
	end)

	for iter_128_6, iter_128_7 in ipairs(var_128_3) do
		if hasItemInBackpack(iter_128_7.id) and var_128_0 <= iter_128_7.percent then
			usePotion(iter_128_7.id)

			return
		end
	end
end

function useAutoSio(arg_130_0)
	local var_130_0 = 84
	local var_130_1 = Spells.getSpellByClientId(tonumber(var_130_0))

	if not var_130_1 or var_130_1.id == 0 then
		return false
	end

	if not checkHealthPriority() then
		return
	end

	if isSpellOnCooldown(var_130_1) then
		return false
	end

	g_game.doThing(false)
	g_game.talk(string.format("%s \"%s\"", var_130_1.words, arg_130_0:getName()), true)
	g_game.doThing(true)
end

function useAutoGranSio(arg_131_0)
	local var_131_0 = 242
	local var_131_1 = Spells.getSpellByClientId(var_131_0)

	if not var_131_1 or var_131_1.id == 0 then
		return false
	end

	if not checkHealthPriority() then
		return
	end

	if isSpellOnCooldown(var_131_1) then
		return false
	end

	g_game.doThing(false)
	g_game.talk(string.format("%s \"%s\"", var_131_1.words, arg_131_0:getName()), true)
	g_game.doThing(true)
end

function useAutoTioSio(arg_132_0)
	local var_132_0 = 297
	local var_132_1 = Spells.getSpellByClientId(var_132_0)

	if not var_132_1 or var_132_1.id == 0 then
		return false
	end

	if not checkHealthPriority() then
		return
	end

	if isSpellOnCooldown(var_132_1) then
		return false
	end

	g_game.doThing(false)
	g_game.talk(string.format("%s \"%s\"", var_132_1.words, arg_132_0:getName()), true)
	g_game.doThing(true)
end

function useAutoUH(arg_133_0)
	local var_133_0 = 3160

	if not Spells.getRuneSpellByItem(var_133_0) then
		return false
	end

	if not checkHealthPriority() then
		return
	end

	helperConfig.magicShooterOnHold = true

	if hasItemInBackpack(var_133_0) then
		g_game.doThing(false)
		g_game.useInventoryItemWith(var_133_0, arg_133_0, 0, true)
		g_game.doThing(true)
	end

	helperConfig.magicShooterOnHold = false
end

function updateTrainingPercent(arg_134_0, arg_134_1)
	local var_134_0 = string.match(arg_134_0, "%d+")
	local var_134_1 = tonumber(var_134_0)
	local var_134_2 = helperConfig.training[var_134_1 + 1]

	if var_134_2 and var_134_2.percent then
		var_134_2.percent = tonumber(arg_134_1)
	end
end

function checkTrainingSpell(arg_135_0, arg_135_1)
	local var_135_0 = helperConfig.training[1]

	if not var_135_0 or not var_135_0.enabled then
		return false
	end

	if arg_135_0 / arg_135_1 * 100 < tonumber(var_135_0.percent) then
		return false
	end

	castHealingSpell(var_135_0.id)
end

function toggleAutoEat(arg_136_0)
	helperConfig.autoEatFood = arg_136_0
end

function toggleAutoHaste(arg_137_0)
	if helperConfig.training[1].enabled then
		var_0_2:recursiveGetChildById("enableTraining0"):setChecked(false)
	end

	helperConfig.haste[1].enabled = arg_137_0
end

function toggleAutoHastePz(arg_138_0)
	helperConfig.haste[1].safecast = arg_138_0
end

function toogleChangeGold(arg_139_0)
	helperConfig.autoChangeGold = arg_139_0
end

function autoEatFood()
	if not g_game.isOnline() or not var_0_0 or not helperConfig.autoEatFood then
		return
	end

	if var_0_37(var_0_30.id) >= g_clock.millis() then
		return true
	end

	for iter_140_0, iter_140_1 in pairs(var_0_55) do
		if var_0_0:getInventoryCount(iter_140_1) > 0 then
			g_game.doThing(false)
			g_game.useInventoryItem(iter_140_1)
			g_game.doThing(true)

			var_0_36[var_0_30.id] = g_clock.millis() + var_0_30.exhaustion

			return
		end
	end

	for iter_140_2, iter_140_3 in pairs(var_0_54) do
		if var_0_0:getInventoryCount(iter_140_3) > 0 then
			g_game.doThing(false)
			g_game.useInventoryItem(iter_140_3)
			g_game.doThing(true)

			var_0_36[var_0_30.id] = g_clock.millis() + var_0_30.exhaustion

			break
		end
	end
end

function autoChangeGold()
	if not g_game.isOnline() or not var_0_0 or not helperConfig.autoChangeGold then
		return
	end

	g_game.doThing(false)
	Helper.changeGold()
	g_game.doThing(true)
end

function checkMana()
	if not g_game.isOnline() or not var_0_0 or not var_0_16 then
		return
	end

	if not var_0_0 then
		return
	end

	local var_142_0 = var_0_0:getMana()
	local var_142_1 = var_0_0:getMaxMana()

	checkManaHealing(var_142_0, var_142_1)
	checkTrainingSpell(var_142_0, var_142_1)
end

var_0_34.checkMana.action = checkMana

function routineChecks()
	refreshInstanceSlots()
	renewSelectedInstances()
	processPendingInstance()

	if not var_0_16 then
		return
	end

	if var_0_0 then
		if var_0_0:getRegenerationTime() <= 500 then
			autoEatFood()
		end

		autoChangeGold()
	end
end

var_0_34.routineChecks.action = routineChecks

function updateMagicShooterPriority(arg_144_0, arg_144_1)
	if not var_0_14 then
		return
	end

	getShooterProfile().spells[arg_144_0 + 1].priority = tonumber(arg_144_1)

	resetMagicShooterRotation()
end

function updateMagicShooterCreatures(arg_145_0, arg_145_1, arg_145_2)
	if not var_0_14 then
		return
	end

	getShooterProfile().spells[arg_145_1 + 1].creatures = tonumber(arg_145_2)
end

function toggleForceCast(arg_146_0, arg_146_1)
	getShooterProfile().spells[arg_146_0 + 1].forceCast = arg_146_1
end

function toggleForceRuneCast(arg_147_0, arg_147_1)
	getShooterProfile().runes[arg_147_0 + 1].forceCast = arg_147_1
end

function toggleStrictOrder(arg_148_0)
	helperConfig.magicShooterStrictOrder = arg_148_0:isChecked()

	if helperConfig.magicShooterStrictOrder then
		resetMagicShooterRotation()
	end
end

function toggleHotkeyPriority(arg_149_0)
	helperConfig.magicShooterHotkeyPriority = arg_149_0:isChecked()
end

function updatePresetStatusLabel()
	if not var_0_2 then
		return
	end

	local var_150_0 = var_0_2:recursiveGetChildById("presetStatusLabel")

	if var_150_0 then
		var_150_0:setText(helperConfig.selectedShooterProfile or "None")
	end
end

function updateCastModeBadge(arg_151_0, arg_151_1)
	if arg_151_1 == 1 then
		arg_151_0:setText("C")
		arg_151_0:setTooltip("Cast on the mouse cursor position\n(falls back to the target if the cursor is off the map)")
	elseif arg_151_1 == 2 then
		arg_151_0:setText("Y")
		arg_151_0:setTooltip("Cast on yourself (centers the spell on your own position)")
	else
		arg_151_0:setText("T")
		arg_151_0:setTooltip("Cast on the current target")
	end
end

function updateRuneCastModeBadge(arg_152_0, arg_152_1)
	if arg_152_1 == 1 then
		arg_152_0:setText("C")
		arg_152_0:setTooltip("Cast on the mouse cursor position\n(falls back to the target if the cursor is off the map)")
	elseif arg_152_1 == 2 then
		arg_152_0:setText("Y")
		arg_152_0:setTooltip("Cast on yourself (centers the rune on your own position)")
	else
		arg_152_0:setText("T")
		arg_152_0:setTooltip("Cast on the best target\n(the spot that hits the most creatures for area runes,\nor the current target for single-target runes)")
	end
end

function cycleCastMode(arg_153_0)
	local var_153_0 = getShooterProfile().spells[arg_153_0 + 1]

	if not var_153_0 then
		return
	end

	var_153_0.castMode = ((var_153_0.castMode or 0) + 1) % 3

	local var_153_1 = shooterPanel:recursiveGetChildById("castMode" .. arg_153_0)

	if var_153_1 then
		updateCastModeBadge(var_153_1, var_153_0.castMode)
	end
end

function setupCastModeBadge(arg_154_0, arg_154_1)
	local var_154_0 = shooterPanel:recursiveGetChildById("attackSpellButton" .. arg_154_0)

	if not var_154_0 then
		return
	end

	local var_154_1 = shooterPanel:recursiveGetChildById("castMode" .. arg_154_0)
	local var_154_2 = getShooterProfile().spells[arg_154_0 + 1]

	if not var_0_59(arg_154_1) then
		if var_154_2 then
			var_154_2.castMode = 0
		end

		if var_154_1 then
			var_154_1:destroy()
		end

		return
	end

	if var_154_2 and not var_154_2.castMode then
		var_154_2.castMode = 0
	end

	if not var_154_1 then
		var_154_1 = g_ui.createWidget("CastModeBadge", var_154_0)

		var_154_1:setId("castMode" .. arg_154_0)

		function var_154_1.onClick()
			cycleCastMode(arg_154_0)
		end
	end

	updateCastModeBadge(var_154_1, var_154_2 and var_154_2.castMode or 0)
end

function cycleRuneCastMode(arg_156_0)
	local var_156_0 = getShooterProfile().runes[arg_156_0 + 1]

	if not var_156_0 then
		return
	end

	var_156_0.castMode = ((var_156_0.castMode or 0) + 1) % 3

	local var_156_1 = runePanel:recursiveGetChildById("runeCastMode" .. arg_156_0)

	if var_156_1 then
		updateRuneCastModeBadge(var_156_1, var_156_0.castMode)
	end
end

function setupRuneCastModeBadge(arg_157_0)
	local var_157_0 = runePanel:recursiveGetChildById("runeShooterButton" .. arg_157_0)

	if not var_157_0 then
		return
	end

	local var_157_1 = runePanel:recursiveGetChildById("runeCastMode" .. arg_157_0)
	local var_157_2 = getShooterProfile().runes[arg_157_0 + 1]

	if not var_157_2 or not var_157_2.id or var_157_2.id == 0 then
		if var_157_1 then
			var_157_1:destroy()
		end

		return
	end

	if not var_157_2.castMode then
		var_157_2.castMode = 0
	end

	if not var_157_1 then
		var_157_1 = g_ui.createWidget("CastModeBadge", var_157_0)

		var_157_1:setId("runeCastMode" .. arg_157_0)

		function var_157_1.onClick()
			cycleRuneCastMode(arg_157_0)
		end
	end

	updateRuneCastModeBadge(var_157_1, var_157_2.castMode or 0)
end

local var_0_72 = 3

function updateRepeatBadge(arg_159_0, arg_159_1)
	if arg_159_1 and arg_159_1 > 0 then
		arg_159_0:setText(tostring(arg_159_1))
		arg_159_0:setTooltip("Strict order: repeat this spell after every " .. arg_159_1 .. " other cast(s) in the cycle.\nClick to change. Only used when 'Combo in priority order' is on.")
	else
		arg_159_0:setText("-")
		arg_159_0:setTooltip("Strict order repeat: off.\nClick to repeat this spell every N casts in the cycle.\nOnly used when 'Combo in priority order' is on.")
	end
end

function cycleRepeat(arg_160_0)
	local var_160_0 = getShooterProfile().spells[arg_160_0 + 1]

	if not var_160_0 then
		return
	end

	var_160_0.repeatEvery = ((var_160_0.repeatEvery or 0) + 1) % (var_0_72 + 1)

	resetMagicShooterRotation()

	local var_160_1 = shooterPanel:recursiveGetChildById("repeat" .. arg_160_0)

	if var_160_1 then
		updateRepeatBadge(var_160_1, var_160_0.repeatEvery)
	end
end

function setupRepeatBadge(arg_161_0, arg_161_1)
	local var_161_0 = shooterPanel:recursiveGetChildById("attackSpellButton" .. arg_161_0)

	if not var_161_0 then
		return
	end

	local var_161_1 = shooterPanel:recursiveGetChildById("repeat" .. arg_161_0)
	local var_161_2 = getShooterProfile().spells[arg_161_0 + 1]

	if not var_0_0 or translateVocation(var_0_0:getVocation()) ~= 5 then
		if var_161_2 then
			var_161_2.repeatEvery = 0
		end

		if var_161_1 then
			var_161_1:destroy()
		end

		return
	end

	if not arg_161_1 then
		if var_161_2 then
			var_161_2.repeatEvery = 0
		end

		if var_161_1 then
			var_161_1:destroy()
		end

		return
	end

	if var_161_2 and not var_161_2.repeatEvery then
		var_161_2.repeatEvery = 0
	end

	if not var_161_1 then
		var_161_1 = g_ui.createWidget("RepeatBadge", var_161_0)

		var_161_1:setId("repeat" .. arg_161_0)

		function var_161_1.onClick()
			cycleRepeat(arg_161_0)
		end
	end

	updateRepeatBadge(var_161_1, var_161_2 and var_161_2.repeatEvery or 0)
end

function updateCycleBadge(arg_163_0, arg_163_1)
	if arg_163_1 then
		arg_163_0:setText("!")
		arg_163_0:setColor("#e8a23c")
		arg_163_0:setTooltip("Out of combo order: this spell is cast every cycle as soon\nas it's ready, without taking a turn in the rotation.\nClick to put it back in the combo order.\nOnly used when 'Combo in priority order' is on.")
	else
		arg_163_0:setText("~")
		arg_163_0:setColor("#5fc46a")
		arg_163_0:setTooltip("In combo order: this spell waits for its turn in the\nrotation.\nClick to cast it out of cycle (always, like UE).\nOnly used when 'Combo in priority order' is on.")
	end
end

function cycleOutOfCycle(arg_164_0)
	local var_164_0 = getShooterProfile().spells[arg_164_0 + 1]

	if not var_164_0 then
		return
	end

	var_164_0.outOfCycle = not var_164_0.outOfCycle

	resetMagicShooterRotation()

	local var_164_1 = shooterPanel:recursiveGetChildById("cycle" .. arg_164_0)

	if var_164_1 then
		updateCycleBadge(var_164_1, var_164_0.outOfCycle)
	end
end

function setupCycleBadge(arg_165_0, arg_165_1)
	local var_165_0 = shooterPanel:recursiveGetChildById("attackSpellButton" .. arg_165_0)

	if not var_165_0 then
		return
	end

	local var_165_1 = shooterPanel:recursiveGetChildById("cycle" .. arg_165_0)
	local var_165_2 = getShooterProfile().spells[arg_165_0 + 1]

	if not arg_165_1 then
		if var_165_2 then
			var_165_2.outOfCycle = false
		end

		if var_165_1 then
			var_165_1:destroy()
		end

		return
	end

	if var_165_2 and var_165_2.outOfCycle == nil then
		var_165_2.outOfCycle = false
	end

	if not var_165_1 then
		var_165_1 = g_ui.createWidget("CycleBadge", var_165_0)

		var_165_1:setId("cycle" .. arg_165_0)

		function var_165_1.onClick()
			cycleOutOfCycle(arg_165_0)
		end
	end

	updateCycleBadge(var_165_1, var_165_2 and var_165_2.outOfCycle or false)
end

function updateTurnHighlight(arg_167_0, arg_167_1)
	arg_167_1 = arg_167_1 or -1

	if arg_167_0 == var_0_11 and arg_167_1 == var_0_12 then
		return
	end

	var_0_11 = arg_167_0
	var_0_12 = arg_167_1

	if shooterPanel then
		for iter_167_0 = 0, 4 do
			local var_167_0 = shooterPanel:recursiveGetChildById("attackSpellButton" .. iter_167_0)

			if var_167_0 then
				local var_167_1 = var_167_0:getChildById("turnBorder")

				if iter_167_0 == arg_167_0 then
					if not var_167_1 then
						var_167_1 = g_ui.createWidget("TurnBorder", var_167_0)

						var_167_1:setId("turnBorder")
					end

					var_167_1:setVisible(true)
				elseif var_167_1 then
					var_167_1:setVisible(false)
				end
			end
		end
	end

	if runePanel then
		for iter_167_1 = 0, 1 do
			local var_167_2 = runePanel:recursiveGetChildById("runeShooterButton" .. iter_167_1)

			if var_167_2 then
				local var_167_3 = var_167_2:getChildById("turnBorder")

				if iter_167_1 == arg_167_1 then
					if not var_167_3 then
						var_167_3 = g_ui.createWidget("TurnBorder", var_167_2)

						var_167_3:setId("turnBorder")
					end

					var_167_3:setVisible(true)
				elseif var_167_3 then
					var_167_3:setVisible(false)
				end
			end
		end
	end
end

function isMagicShooterActive()
	return helperConfig.magicShooterEnabled
end

function helperStatusMessage(arg_169_0)
	local var_169_0 = modules.game_textmessage and modules.game_textmessage.messagesPanel
	local var_169_1 = var_169_0 and var_169_0:recursiveGetChildById("middleCenterLabel")

	if not var_169_1 then
		var_169_1 = modules.game_textmessage and modules.game_textmessage.StatusLabel

		if not var_169_1 then
			modules.game_textmessage.displayGameMessage(arg_169_0)

			return
		end
	end

	-- setRichText (BBCode) e do client do RubinOT; o nosso usa setColoredText com {texto, cor}
	local var_169_2 = arg_169_0:gsub("enabled", "{enabled, #5bd75b}"):gsub("disabled", "{disabled, #e06c6c}")

	var_169_1:setColor("#ffffff")
	var_169_1:setColoredText(var_169_2)
	var_169_1:setVisible(true)
	removeEvent(var_169_1.hideEvent)

	var_169_1.hideEvent = scheduleEvent(function()
		var_169_1:setVisible(false)
	end, 4000)
end

function toggleMagicShooter(arg_171_0, arg_171_1)
	local var_171_0 = var_0_5:recursiveGetChildById("shooterStatus")

	if not arg_171_0 then
		arg_171_0 = shooterPanel:recursiveGetChildById("enableMagicShooter")

		arg_171_0:setChecked(not arg_171_0:isChecked())
	end

	helperConfig.magicShooterEnabled = arg_171_0:isChecked()

	helperStatusMessage(arg_171_1 and arg_171_1 or string.format("RTCaster is %s.", helperConfig.magicShooterEnabled and "enabled" or "disabled"))
	var_171_0:setText(helperConfig.magicShooterEnabled and "Active" or "Inactive")
	var_171_0:setColor(helperConfig.magicShooterEnabled and "#44ad25" or "#D33C3C")

	if helperConfig.magicShooterEnabled then
		local var_171_1 = getShooterProfile()

		var_0_52(var_171_1 and var_171_1.instance, var_171_1 and var_171_1.aura)
		processPendingInstance()
	else
		var_0_53()
		updateTurnHighlight(-1)
	end
end

function isAutoTargetActive()
	return helperConfig.autoTargetEnabled
end

function toggleAutoTarget(arg_173_0)
	local var_173_0 = var_0_5:recursiveGetChildById("targetStatus")

	if not arg_173_0 then
		arg_173_0 = shooterPanel:recursiveGetChildById("enableAutoTarget")

		arg_173_0:setChecked(not arg_173_0:isChecked())
	end

	helperConfig.autoTargetEnabled = arg_173_0:isChecked()

	if not helperConfig.autoTargetEnabled and helperConfig.currentLockedTargetId > 0 then
		helperConfig.currentLockedTargetId = 0
		var_0_18 = 0

		g_game.doThing(false)
		g_game.cancelAttack()
		g_game.doThing(true)
	end

	helperStatusMessage(string.format("Auto Target is %s.", helperConfig.autoTargetEnabled and "enabled" or "disabled"))
	var_173_0:setText(helperConfig.autoTargetEnabled and "Active" or "Inactive")
	var_173_0:setColor(helperConfig.autoTargetEnabled and "#44ad25" or "#D33C3C")
end

local var_0_73 = 9

local function var_0_74(arg_174_0, arg_174_1)
	if not arg_174_0 or not arg_174_1 then
		return
	end

	if #arg_174_1 > var_0_73 then
		arg_174_0:setText(arg_174_1:sub(1, var_0_73 - 3) .. "...")
		arg_174_0:setTooltip(arg_174_1)
	else
		arg_174_0:setTooltip("")
	end
end

function toggleShooterPreset(arg_175_0, arg_175_1)
	local var_175_0 = ""

	if arg_175_0 then
		var_175_0 = arg_175_0:getCurrentOption().text

		if helperConfig.shooterProfiles[var_175_0] then
			loadShooterProfileByName(var_175_0)
			var_0_74(arg_175_0, var_175_0)
		end
	elseif not arg_175_0 then
		arg_175_0 = presetsPanel:recursiveGetChildById("presets")

		local var_175_1 = {}

		for iter_175_0, iter_175_1 in pairs(helperConfig.shooterProfiles) do
			table.insert(var_175_1, iter_175_0)
		end

		local var_175_2 = #var_175_1

		if var_175_2 == 0 then
			return
		end

		local var_175_3 = 1

		for iter_175_2, iter_175_3 in ipairs(var_175_1) do
			if iter_175_3 == helperConfig.selectedShooterProfile then
				var_175_3 = iter_175_2

				break
			end
		end

		var_175_0 = var_175_1[var_175_3 % var_175_2 + 1]
		var_175_0 = var_175_0 or var_175_1[1]

		arg_175_0:setCurrentOption(var_175_0, true)
		loadShooterProfileByName(var_175_0)
		var_0_74(arg_175_0, var_175_0)
	end

	if not arg_175_1 then
		helperStatusMessage(string.format("RTCaster profile switched to %s.", var_175_0))
	end
end

function removeProfile()
	local var_176_0
	local var_176_1 = presetsPanel:recursiveGetChildById("presets")

	local function var_176_2()
		if var_176_0 then
			var_176_0:destroy()
		end
	end

	local function var_176_3()
		if var_176_0 then
			var_176_0:destroy()
		end

		if getShooterProfileCount() <= 1 then
			helperStatusMessage(string.format("You can't delete your only preset."))

			return
		end

		local var_178_0 = helperConfig.selectedShooterProfile

		toggleShooterPreset(nil, true)

		helperConfig.shooterProfiles[var_178_0] = nil

		var_176_1:removeOption(var_178_0)
		helperStatusMessage(string.format("Preset %s deleted.", var_178_0))
	end

	var_176_0 = displayGeneralBox("Delete Preset", string.format("Are you sure you want to delete preset %s?", helperConfig.selectedShooterProfile), {
		{
			text = tr("Yes"),
			callback = var_176_3
		},
		{
			text = tr("No"),
			callback = var_176_2
		}
	}, yesFunction, noFunction)
end

function updateAutoTargetMode(arg_179_0)
	local var_179_0 = var_0_23[arg_179_0]

	if not var_179_0 then
		return
	end

	helperConfig.autoTargetMode = var_179_0

	local var_179_1 = getShooterProfile()

	if var_179_1 then
		var_179_1.autoTargetMode = var_179_0
	end
end

local function var_0_75(arg_180_0)
	for iter_180_0, iter_180_1 in ipairs(arg_180_0) do
		local var_180_0 = ""

		for iter_180_2, iter_180_3 in ipairs(iter_180_1) do
			var_180_0 = var_180_0 .. tostring(iter_180_3) .. " "
		end

		print(var_180_0)
	end

	print("\n")
end

local function var_0_76(arg_181_0, arg_181_1)
	local var_181_0 = {}
	local var_181_1 = #arg_181_0
	local var_181_2 = #arg_181_0[1]

	if arg_181_1 == Directions.North then
		var_181_0 = arg_181_0
	elseif arg_181_1 == Directions.South then
		for iter_181_0 = 1, var_181_1 do
			var_181_0[iter_181_0] = {}

			for iter_181_1 = 1, var_181_2 do
				var_181_0[iter_181_0][iter_181_1] = arg_181_0[var_181_1 - iter_181_0 + 1][var_181_2 - iter_181_1 + 1]
			end
		end
	elseif arg_181_1 == Directions.East then
		for iter_181_2 = 1, var_181_2 do
			var_181_0[iter_181_2] = {}

			for iter_181_3 = 1, var_181_1 do
				var_181_0[iter_181_2][iter_181_3] = arg_181_0[var_181_1 - iter_181_3 + 1][iter_181_2]
			end
		end
	elseif arg_181_1 == Directions.West then
		for iter_181_4 = 1, var_181_2 do
			var_181_0[iter_181_4] = {}

			for iter_181_5 = 1, var_181_1 do
				var_181_0[iter_181_4][iter_181_5] = arg_181_0[iter_181_5][var_181_2 - iter_181_4 + 1]
			end
		end
	end

	return var_181_0
end

local function var_0_77(arg_182_0)
	for iter_182_0, iter_182_1 in ipairs(arg_182_0) do
		for iter_182_2, iter_182_3 in ipairs(iter_182_1) do
			if iter_182_3 == 3 or iter_182_3 == 2 then
				return iter_182_2, iter_182_0
			end
		end
	end

	return nil, nil
end

function getRelativePosition(arg_183_0)
	local var_183_0 = g_game.getLocalPlayer()

	if not var_183_0 then
		return arg_183_0
	end

	local var_183_1 = var_183_0:getPosition()
	local var_183_2 = {
		x = arg_183_0.x,
		y = arg_183_0.y,
		z = arg_183_0.z
	}

	if var_183_1.x < arg_183_0.x and var_183_1.y < arg_183_0.y then
		var_183_2.x = var_183_2.x - 1
		var_183_2.y = var_183_2.y - 1
	elseif var_183_1.x < arg_183_0.x and var_183_1.y > arg_183_0.y or var_183_1.x < arg_183_0.x then
		var_183_2.x = var_183_2.x - 1
	elseif var_183_1.x > arg_183_0.x and var_183_1.y < arg_183_0.y or var_183_1.y < arg_183_0.y then
		var_183_2.y = var_183_2.y - 1
	end

	return var_183_2
end

local function var_0_78(arg_184_0, arg_184_1, arg_184_2, arg_184_3, arg_184_4)
	if arg_184_1 == Directions.SouthEast or arg_184_1 == Directions.NorthEast then
		arg_184_1 = Directions.East
	elseif arg_184_1 == Directions.SouthWest or arg_184_1 == Directions.NorthWest then
		arg_184_1 = Directions.West
	end

	local var_184_0 = var_0_76(arg_184_2, arg_184_1)
	local var_184_1 = 0
	local var_184_2, var_184_3 = var_0_77(var_184_0)

	if not var_184_2 or not var_184_3 then
		return 0
	end

	for iter_184_0, iter_184_1 in ipairs(var_184_0) do
		for iter_184_2, iter_184_3 in ipairs(iter_184_1) do
			if iter_184_3 == 1 or arg_184_4 and (iter_184_3 == 3 or iter_184_3 == 2) then
				local var_184_4 = {
					x = arg_184_0.x + (iter_184_2 - var_184_2),
					y = arg_184_0.y + (iter_184_0 - var_184_3),
					z = arg_184_0.z
				}

				for iter_184_4, iter_184_5 in ipairs(arg_184_3) do
					if var_0_41(iter_184_5.position, var_184_4) and g_map.isSightClear(arg_184_0, iter_184_5.position) then
						var_184_1 = var_184_1 + 1

						break
					end
				end
			end
		end
	end

	return var_184_1
end

local function var_0_79(arg_185_0)
	table.sort(arg_185_0, function(arg_186_0, arg_186_1)
		if arg_186_0.config.priority and arg_186_1.config.priority then
			return arg_186_0.config.priority < arg_186_1.config.priority
		else
			return false
		end
	end)

	local var_185_0 = g_game.getLocalPlayer()

	if not var_185_0 then
		return arg_185_0
	end

	if var_185_0:getHarmony() >= 5 then
		local var_185_1

		for iter_185_0, iter_185_1 in ipairs(arg_185_0) do
			if iter_185_1.spell and iter_185_1.spell.spender then
				var_185_1 = iter_185_0

				break
			end
		end

		if var_185_1 then
			local var_185_2 = table.remove(arg_185_0, var_185_1)

			table.insert(arg_185_0, 1, var_185_2)
		end
	end

	return arg_185_0
end

local function var_0_80(arg_187_0, arg_187_1, arg_187_2, arg_187_3, arg_187_4)
	local var_187_0
	local var_187_1 = 0

	for iter_187_0, iter_187_1 in pairs(arg_187_3) do
		if var_0_44(arg_187_0, iter_187_1.position) and g_map.isSightClear(arg_187_0, iter_187_1.position) then
			local var_187_2 = var_0_78(iter_187_1.position, arg_187_1, arg_187_2, arg_187_3, true)

			if arg_187_4 <= var_187_2 and var_187_1 < var_187_2 then
				var_187_1 = var_187_2
				var_187_0 = iter_187_1.creature
			end
		end
	end

	return var_187_0, var_187_1
end

function isSpellOnCooldown(arg_188_0)
	if var_0_37(arg_188_0.id) >= g_clock.millis() then
		return true
	end

	if type(arg_188_0.group) == "table" then
		for iter_188_0, iter_188_1 in pairs(arg_188_0.group) do
			if var_0_39(iter_188_0) >= g_clock.millis() then
				return true
			end
		end
	elseif var_0_39(arg_188_0.group) >= g_clock.millis() then
		return true
	end

	return false
end

function getSpellOwnCooldownRemaining(arg_189_0)
	return math.max(0, var_0_37(arg_189_0.id) - g_clock.millis())
end

function flashStanceWarning()
	if not instancePanel then
		return
	end

	local var_190_0 = instancePanel:recursiveGetChildById("stanceWarning")

	if not var_190_0 then
		return
	end

	var_190_0:setVisible(true)

	if var_0_15 then
		removeEvent(var_0_15)
	end

	var_0_15 = scheduleEvent(function()
		if var_190_0 then
			var_190_0:setVisible(false)
		end

		var_0_15 = nil
	end, 3000)
end

function onInstanceSlotClick(arg_192_0)
	if not arg_192_0.words then
		return
	end

	if helperConfig.magicShooterEnabled then
		flashStanceWarning()

		return
	end

	local var_192_0 = helperConfig.shooterProfiles[helperConfig.selectedShooterProfile]

	if var_192_0 then
		if arg_192_0.isAura then
			var_192_0.aura = var_192_0.aura == arg_192_0.spellId and 0 or arg_192_0.spellId
		else
			var_192_0.instance = var_192_0.instance == arg_192_0.spellId and 0 or arg_192_0.spellId
		end

		saveSettings()
	end

	var_0_53()
end

local function var_0_81(arg_193_0)
	if not arg_193_0 or arg_193_0 == 0 then
		return nil
	end

	for iter_193_0, iter_193_1 in pairs(var_0_49) do
		for iter_193_2, iter_193_3 in ipairs(iter_193_1) do
			local var_193_0 = SpellInfo.Default[iter_193_3]

			if var_193_0 and var_193_0.id == arg_193_0 then
				return var_193_0
			end
		end
	end

	return nil
end

function renewSelectedInstances()
	if not helperConfig.magicShooterEnabled then
		return
	end

	local var_194_0 = g_game.getLocalPlayer()

	if not var_194_0 then
		return
	end

	local var_194_1 = getShooterProfile()

	if not var_194_1 then
		return
	end

	local function var_194_2(arg_195_0)
		if not arg_195_0 or arg_195_0 == 0 then
			return
		end

		if var_194_0:isInstanceActive(arg_195_0) then
			return
		end

		if not var_0_81(arg_195_0) then
			return
		end

		for iter_195_0, iter_195_1 in ipairs(var_0_51) do
			if iter_195_1 == arg_195_0 then
				return
			end
		end

		table.insert(var_0_51, arg_195_0)
	end

	var_194_2(var_194_1.instance)
	var_194_2(var_194_1.aura)
end

function processPendingInstance()
	if #var_0_51 == 0 then
		return
	end

	if not helperConfig.magicShooterEnabled then
		return
	end

	local var_196_0 = g_game.getLocalPlayer()

	if not var_196_0 then
		return
	end

	local var_196_1 = {}
	local var_196_2 = false

	for iter_196_0, iter_196_1 in ipairs(var_0_51) do
		if var_196_0:isInstanceActive(iter_196_1) then
			-- block empty
		else
			local var_196_3 = var_0_81(iter_196_1)

			if not var_196_3 then
				-- block empty
			elseif var_196_2 then
				table.insert(var_196_1, iter_196_1)
			elseif var_196_0:getMana() >= (var_196_3.mana or 0) and not isSpellOnCooldown(var_196_3) then
				g_game.doThing(false)
				g_game.talk(var_196_3.words)
				g_game.doThing(true)

				var_196_2 = true
			else
				table.insert(var_196_1, iter_196_1)
			end
		end
	end

	var_0_51 = var_196_1
end

function refreshInstanceSlots()
	if not instancePanel then
		return
	end

	local var_197_0 = g_game.getLocalPlayer()
	local var_197_1 = var_197_0 and translateVocation(var_197_0:getVocation())
	local var_197_2 = var_197_1 and var_0_49[var_197_1]

	instancePanel:setVisible(var_197_2 ~= nil)

	if not var_197_2 then
		return
	end

	local var_197_3 = instancePanel:recursiveGetChildById("auraLabel")

	if var_197_3 then
		var_197_3:setVisible(var_197_1 == 5)
	end

	if helperConfig.magicShooterEnabled == false then
		local var_197_4 = instancePanel:recursiveGetChildById("stanceWarning")

		if var_197_4 then
			var_197_4:setVisible(false)
		end
	end

	if var_0_50 ~= var_197_1 then
		local var_197_5 = SpelllistSettings.Default.iconsFolder

		for iter_197_0 = 0, 4 do
			local var_197_6 = instancePanel:recursiveGetChildById("instanceSlot" .. iter_197_0)

			if var_197_6 then
				local var_197_7 = var_197_2[iter_197_0 + 1] and SpellInfo.Default[var_197_2[iter_197_0 + 1]]

				if var_197_7 and var_197_7.clientId then
					local var_197_8 = var_197_6:getChildById("icon")

					if var_197_8 then
						var_197_8:setImageSource(var_197_5)
						var_197_8:setImageClip(Spells.getImageClipNormal(var_197_7.clientId, "Default"))
					end

					var_197_6:setTooltip(var_197_2[iter_197_0 + 1])

					var_197_6.words = var_197_7.words
					var_197_6.spellId = var_197_7.id
					var_197_6.spellRef = var_197_7
					var_197_6.isAura = var_197_2[iter_197_0 + 1]:find("^Aura ") ~= nil

					var_197_6:setVisible(true)
				else
					var_197_6.words, var_197_6.spellId, var_197_6.spellRef, var_197_6.isAura = nil

					var_197_6:setVisible(false)
				end
			end
		end

		var_0_50 = var_197_1
	end

	local var_197_9 = getShooterProfile()
	local var_197_10 = var_197_9 and var_197_9.instance or 0
	local var_197_11 = var_197_9 and var_197_9.aura or 0

	for iter_197_1 = 0, 4 do
		local var_197_12 = instancePanel:recursiveGetChildById("instanceSlot" .. iter_197_1)

		if var_197_12 and var_197_12.spellId then
			local var_197_13 = var_197_12.isAura and var_197_11 or var_197_10
			local var_197_14 = var_197_12:getChildById("activeBorder")

			if var_197_14 then
				var_197_14:setVisible(var_197_12.spellId == var_197_13)
			end

			local var_197_15 = var_197_12:getChildById("cooldown")

			if var_197_15 then
				local var_197_16 = var_197_12.spellRef and getSpellOwnCooldownRemaining(var_197_12.spellRef) or 0

				var_197_15:setVisible(var_197_16 > 0)

				if var_197_16 > 0 then
					local var_197_17 = var_197_15:getChildById("cooldownText")

					if var_197_17 then
						var_197_17:setText(tostring(math.ceil(var_197_16 / 1000)))
					end
				end
			end

			local var_197_18 = var_197_12:getChildById("pending")

			if var_197_18 then
				var_197_18:setVisible(false)
			end
		end
	end
end

function checkMagicShooter()
	if not var_0_16 then
		return
	end

	if not helperConfig.magicShooterEnabled then
		return
	end

	local var_198_0 = getShooterProfile()
	local var_198_1 = g_game.getLocalPlayer()

	if not var_198_1 then
		return
	end

	if var_198_1:isInProtectionZone() then
		local var_198_2 = enableButtons:recursiveGetChildById("enableMagicShooter")

		if var_198_2 then
			var_198_2:setChecked(false)
			toggleMagicShooter(var_198_2, "Entering in a Protection Zone!\nRTCaster disabled.")

			return
		end
	end

	if g_ui.getActionTimer() > var_0_22 then
		local var_198_3 = enableButtons:recursiveGetChildById("enableMagicShooter")

		if var_198_3 then
			var_198_3:setChecked(false)
			toggleMagicShooter(var_198_3, "RTCaster disabled! \nDue to no changes in your actions so far.")

			return
		end

		return
	end

	if g_game.getFollowingCreature() then
		local var_198_4 = enableButtons:recursiveGetChildById("enableMagicShooter")

		if var_198_4 then
			var_198_4:setChecked(false)
			toggleMagicShooter(var_198_4, "Follow detected!\nRTCaster disabled.")

			return
		end
	end

	if helperConfig.magicShooterHotkeyPriority and (g_clock.millis() - var_0_21 < 1000 or g_ui.isMouseGrabbed()) then
		return
	end

	local var_198_5 = var_198_1:getPosition()
	local var_198_6 = var_198_1:getDirection()
	local var_198_7 = {}
	local var_198_8 = 0

	for iter_198_0, iter_198_1 in ipairs(var_0_45(var_198_5)) do
		local var_198_9 = iter_198_1:getPosition()

		if var_198_9.z == var_198_5.z and var_0_40(var_198_5, var_198_9) <= 6 then
			var_198_8 = var_198_8 + 1
		end

		table.insert(var_198_7, {
			position = var_198_9,
			creature = iter_198_1
		})
	end

	local var_198_10 = {}

	for iter_198_2, iter_198_3 in ipairs(var_198_0.spells) do
		local var_198_11 = var_0_26(iter_198_3.id)

		if var_198_11 then
			table.insert(var_198_10, {
				type = "spell",
				spell = var_198_11,
				config = iter_198_3,
				slotIndex = iter_198_2 - 1
			})
		end
	end

	for iter_198_4, iter_198_5 in ipairs(var_198_0.runes) do
		local var_198_12 = var_0_28(iter_198_5.id)

		if var_198_12 then
			table.insert(var_198_10, {
				type = "rune",
				rune = var_198_12,
				config = iter_198_5,
				slotIndex = iter_198_4 - 1
			})
		end
	end

	local var_198_13 = var_0_79(var_198_10)
	local var_198_14
	local var_198_15 = var_198_13
	local var_198_16 = -1

	if helperConfig.magicShooterStrictOrder and #var_198_13 > 0 then
		var_198_15 = {}

		local var_198_17 = {}
		local var_198_18 = {}

		for iter_198_6, iter_198_7 in ipairs(var_198_13) do
			if iter_198_7.type == "rune" then
				var_198_18[#var_198_18 + 1] = iter_198_7
			elseif iter_198_7.config.outOfCycle then
				var_198_17[#var_198_17 + 1] = iter_198_7
			end
		end

		table.sort(var_198_17, function(arg_199_0, arg_199_1)
			return (arg_199_0.config.priority or 0) < (arg_199_1.config.priority or 0)
		end)

		for iter_198_8, iter_198_9 in ipairs(var_198_17) do
			var_198_15[#var_198_15 + 1] = {
				entry = iter_198_9
			}
		end

		var_198_14 = var_0_47(var_198_13)

		local var_198_19 = #var_198_14

		if var_198_19 > 0 then
			if var_0_46 < 1 or var_198_19 < var_0_46 then
				var_0_46 = 1
			end

			local var_198_20 = {}

			for iter_198_10, iter_198_11 in ipairs(var_198_13) do
				if iter_198_11.type == "spell" and not iter_198_11.config.outOfCycle then
					var_198_20[iter_198_11.config.priority] = iter_198_11
				end
			end

			for iter_198_12 = 1, var_198_19 do
				local var_198_21 = var_198_20[var_198_14[var_0_46]]

				if var_198_21 and var_0_63(var_198_21.spell) and not isSpellOnCooldown(var_198_21.spell) then
					break
				end

				var_0_46 = var_0_46 % var_198_19 + 1
			end

			local var_198_22 = var_198_20[var_198_14[var_0_46]]

			if var_198_22 then
				var_198_15[#var_198_15 + 1] = {
					entry = var_198_22,
					seqStep = var_0_46
				}
				var_198_16 = var_198_22.slotIndex or -1
			end
		end

		for iter_198_13, iter_198_14 in ipairs(var_198_18) do
			var_198_15[#var_198_15 + 1] = {
				entry = iter_198_14
			}
		end

		local var_198_23 = var_198_18[1] and var_198_18[1].slotIndex or -1

		updateTurnHighlight(var_198_16, var_198_23)
	else
		local var_198_24 = {}
		local var_198_25 = -1

		for iter_198_15, iter_198_16 in ipairs(var_198_13) do
			if iter_198_16.type == "spell" then
				var_198_24[#var_198_24 + 1] = iter_198_16
			elseif var_198_25 < 0 then
				var_198_25 = iter_198_16.slotIndex or -1
			end
		end

		if #var_198_24 > 0 then
			local var_198_26 = 0

			if var_0_13 then
				for iter_198_17, iter_198_18 in ipairs(var_198_24) do
					if iter_198_18.config == var_0_13 then
						var_198_26 = iter_198_17

						break
					end
				end
			end

			var_198_16 = var_198_24[var_198_26 % #var_198_24 + 1].slotIndex or -1
		end

		updateTurnHighlight(var_198_16, var_198_25)
	end

	local var_198_27 = var_0_0:getMana() / var_0_0:getMaxMana() * 100
	local var_198_28 = var_0_0:getHarmony()

	for iter_198_19, iter_198_20 in ipairs(var_198_15) do
		if var_0_17 then
			-- block empty
		else
			local var_198_29 = iter_198_20.entry or iter_198_20
			local var_198_30 = iter_198_20.seqStep
			local var_198_31 = g_game.getAttackingCreature()
			local var_198_32 = var_198_31 and var_198_31:getPosition() or {
				y = 65535,
				x = 65535,
				z = 255
			}

			if var_198_29.type == "spell" then
				local var_198_33 = false
				local var_198_34 = var_198_29.spell
				local var_198_35 = var_198_29.config
				local var_198_36 = 0
				local var_198_37 = var_198_34.range and var_198_34.range > 0 or table.contains(var_0_58, var_198_34.id)
				local var_198_38 = var_0_59(var_198_34) and (var_198_35.castMode or 0) or 0

				if var_0_0:getMana() < var_198_34.mana or var_198_37 and not var_198_31 and var_198_38 == 0 then
					goto label_198_0
				elseif not table.contains(var_198_34.vocations, translateVocation(var_198_1:getVocation())) then
					goto label_198_0
				elseif not var_0_42(var_198_1, var_198_34.id) then
					goto label_198_0
				elseif var_198_34.spender and var_198_28 < 5 then
					goto label_198_0
				end

				if var_198_35 and var_198_27 >= var_198_35.percent then
					local var_198_39

					if var_198_38 == 1 then
						var_198_39 = var_0_64()

						if not var_198_39 and var_198_31 then
							var_198_39 = var_198_32
						end

						if not var_198_39 or not var_198_34.area then
							goto label_198_0
						end

						var_198_36 = var_0_78(var_198_39, 1, var_198_34.area, var_198_7, true)
					elseif var_198_38 == 2 then
						if not var_198_34.area then
							goto label_198_0
						end

						var_198_39 = var_198_5
						var_198_36 = var_0_78(var_198_5, 1, var_198_34.area, var_198_7, true)
					elseif var_0_60(var_198_34) then
						if var_198_31 then
							if var_0_44(var_198_5, var_198_32) and g_map.isSightClear(var_198_5, var_198_32) then
								var_198_36 = math.max(var_198_8, 1)
							end
						elseif var_198_8 > 0 then
							var_198_36 = var_198_8
						end
					elseif var_198_37 then
						if not var_198_32 or var_198_32.z ~= var_198_5.z or not var_198_31:canBeSeen() then
							goto label_198_0
						end

						local var_198_40 = var_198_34.range or 3

						if var_198_31 and var_198_31:getCollisionSquare() > 1 then
							var_198_32 = getRelativePosition(var_198_32)
						end

						if var_198_31 and var_198_40 >= var_0_40(var_198_5, var_198_32) then
							if var_198_34.area then
								var_198_36 = var_0_78(var_198_32, 1, var_198_34.area, var_198_7, true)
							elseif not var_198_34.area then
								var_198_36 = 1
							end
						end
					elseif var_198_34.area and var_0_61(var_198_34.area) <= 1 then
						var_198_36 = var_0_78(var_198_5, var_198_6, var_198_34.area, var_198_7, false)
					elseif var_198_34.area then
						var_198_36 = var_0_78(var_198_5, var_198_6, var_198_34.area, var_198_7, false)

						if table.contains(var_0_58, var_198_34.id) and var_198_36 >= var_198_35.creatures then
							var_198_33 = true
						end
					end

					if not (var_198_36 >= var_198_35.creatures) or var_198_38 == 0 and not var_0_62(var_198_34) and not var_0_60(var_198_34) and not table.contains(var_0_58, var_198_34.id) and not var_198_35.forceCast and var_198_8 > 1 then
						-- block empty
					elseif isSpellOnCooldown(var_198_34) then
						-- block empty
					else
						var_0_20 = g_clock.millis()

						g_game.doThing(false)

						if var_198_38 == 1 and var_198_39 then
							g_game.talkOnPosition(var_198_34.words, var_198_39)
						elseif var_198_38 == 2 then
							g_game.talkOnPosition(var_198_34.words, var_198_5)
						elseif var_198_38 == 0 and var_0_59(var_198_34) and var_198_37 and var_198_31 then
							g_game.talkOnPosition(var_198_34.words, var_198_32)
						else
							g_game.talk(var_198_34.words, true, var_198_33)
						end

						g_game.doThing(true)
						onSpellCooldown(var_198_34.id, 500)

						for iter_198_21, iter_198_22 in pairs(var_198_34.group) do
							onSpellGroupCooldown(iter_198_21, 500)
						end

						if helperConfig.magicShooterStrictOrder then
							var_0_48(var_198_30, var_198_14 and #var_198_14 or 0)

							return
						else
							var_0_13 = var_198_35
						end
					end
				end
			elseif var_198_29.type ~= "rune" or helperConfig.magicShooterOnHold then
				-- block empty
			else
				local var_198_41 = var_198_29.rune
				local var_198_42 = var_198_29.config

				if var_198_1:getInventoryCount(var_198_42.id) > 0 then
					local var_198_43
					local var_198_44 = 0
					local var_198_45 = var_198_42.castMode or 0

					if var_198_45 == 1 and var_198_41.area then
						local var_198_46 = var_0_64()

						if var_198_46 and var_0_78(var_198_46, 1, var_198_41.area, var_198_7, true) >= var_198_42.creatures then
							local var_198_47 = g_map.getTile(var_198_46)

							var_198_43 = var_198_47 and (var_198_47:getTopUseThing() or var_198_47) or nil
						end
					elseif var_198_45 == 2 and var_198_41.area then
						if var_0_78(var_198_5, 1, var_198_41.area, var_198_7, true) >= var_198_42.creatures then
							local var_198_48 = g_map.getTile(var_198_5)

							var_198_43 = var_198_48 and (var_198_48:getTopUseThing() or var_198_48) or nil
						end
					elseif var_198_41.area then
						local var_198_49

						var_198_43, var_198_49 = var_0_80(var_198_5, var_198_6, var_198_41.area, var_198_7, var_198_42.creatures)
					else
						var_198_43 = var_198_31 and var_0_44(var_198_5, var_198_32) and g_map.isSightClear(var_198_5, var_198_32) and var_198_31 or nil
					end

					if not var_198_43 or not var_198_42.forceCast and not var_198_41.area and var_198_8 > 1 then
						-- block empty
					elseif isSpellOnCooldown(var_198_41) then
						-- block empty
					else
						var_0_20 = g_clock.millis()

						g_game.doThing(false)
						g_game.useInventoryItemWith(var_198_42.id, var_198_43, 0, true)
						g_game.doThing(true)
						onSpellGroupCooldown(var_198_41.group, 500)

						if helperConfig.magicShooterStrictOrder then
							var_0_48(var_198_30, var_198_14 and #var_198_14 or 0)

							return
						end
					end
				end
			end
		end

		::label_198_0::
	end
end

var_0_34.checkMagicShooter.action = checkMagicShooter

local function var_0_82()
	local var_200_0 = enableButtons:recursiveGetChildById("enableAutoTarget")

	if var_200_0 then
		var_200_0:setChecked(false)
		toggleAutoTarget(var_200_0)
	end
end

function checkAutoTarget()
	if not var_0_16 then
		return
	end

	if not helperConfig.autoTargetEnabled then
		return
	end

	if var_0_17 then
		return
	end

	local var_201_0 = g_game.getLocalPlayer()

	if not var_201_0 then
		return
	end

	if var_201_0:isInProtectionZone() or g_ui.getActionTimer() > var_0_22 then
		var_0_82()

		return
	end

	local var_201_1 = var_201_0:getPosition()
	local var_201_2 = helperConfig.autoTargetMode
	local var_201_3 = g_game.getAttackingCreature()

	if var_201_3 and var_201_3:getId() ~= var_0_18 and not var_201_3:isDead() and var_0_44(var_201_1, var_201_3:getPosition()) and g_map.isSightClear(var_201_1, var_201_3:getPosition()) then
		helperConfig.currentLockedTargetId = var_201_3:getId()

		return
	end

	local var_201_4 = {}

	for iter_201_0, iter_201_1 in ipairs(var_0_45(var_201_1)) do
		table.insert(var_201_4, {
			position = iter_201_1:getPosition(),
			creature = iter_201_1
		})
	end

	local var_201_5 = SpellAreas.AREA_CIRCLE3X3

	if translateVocation(var_201_0:getVocation()) == 7 then
		var_201_5 = SpellAreas.AREA_CIRCLE2X2
	end

	local var_201_6 = {
		closest = {
			distance = math.huge
		},
		farthest = {
			distance = -1
		},
		lowestHealth = {
			health = math.huge
		},
		highestHealth = {
			health = -1
		},
		bestAoe = {
			creatures = 0
		},
		closestLowHealth = {
			distance = math.huge,
			health = math.huge
		},
		closestHighHealth = {
			health = -1,
			distance = math.huge
		},
		farthestLowHealth = {
			distance = -1,
			health = math.huge
		},
		farthestHighHealth = {
			distance = -1,
			health = -1
		}
	}
	local var_201_7 = 0
	local var_201_8 = g_game.getAttackingCreature()
	local var_201_9 = var_201_8 and var_201_8:getId() or nil
	local var_201_10 = false
	local var_201_11 = math.huge
	local var_201_12 = math.huge

	for iter_201_2, iter_201_3 in pairs(var_201_4) do
		local var_201_13 = iter_201_3.creature:getHealthPercent()

		if var_201_13 > 0 and var_0_44(var_201_1, iter_201_3.position) and g_map.isSightClear(var_201_1, iter_201_3.position) then
			local var_201_14 = iter_201_3.creature:getId()
			local var_201_15 = var_0_40(var_201_1, iter_201_3.position)

			if var_201_9 and var_201_14 == var_201_9 then
				var_201_10 = true
				var_201_11 = var_201_15
				var_201_12 = var_201_13
			end

			if var_201_15 < var_201_6.closest.distance then
				var_201_6.closest = {
					id = var_201_14,
					distance = var_201_15
				}
			end

			if var_201_15 > var_201_6.farthest.distance then
				var_201_6.farthest = {
					id = var_201_14,
					distance = var_201_15
				}
			end

			if var_201_13 < var_201_6.lowestHealth.health then
				var_201_6.lowestHealth = {
					id = var_201_14,
					health = var_201_13
				}
			end

			if var_201_13 > var_201_6.highestHealth.health then
				var_201_6.highestHealth = {
					id = var_201_14,
					health = var_201_13
				}
			end

			if var_201_15 < var_201_6.closestLowHealth.distance or var_201_15 == var_201_6.closestLowHealth.distance and var_201_13 < var_201_6.closestLowHealth.health then
				var_201_6.closestLowHealth = {
					id = var_201_14,
					distance = var_201_15,
					health = var_201_13
				}
			end

			if var_201_15 < var_201_6.closestHighHealth.distance or var_201_15 == var_201_6.closestHighHealth.distance and var_201_13 > var_201_6.closestHighHealth.health then
				var_201_6.closestHighHealth = {
					id = var_201_14,
					distance = var_201_15,
					health = var_201_13
				}
			end

			if var_201_15 > var_201_6.farthestLowHealth.distance or var_201_15 == var_201_6.farthestLowHealth.distance and var_201_13 < var_201_6.farthestLowHealth.health then
				var_201_6.farthestLowHealth = {
					id = var_201_14,
					distance = var_201_15,
					health = var_201_13
				}
			end

			if var_201_15 > var_201_6.farthestHighHealth.distance or var_201_15 == var_201_6.farthestHighHealth.distance and var_201_13 > var_201_6.farthestHighHealth.health then
				var_201_6.farthestHighHealth = {
					id = var_201_14,
					distance = var_201_15,
					health = var_201_13
				}
			end

			local var_201_16 = var_0_78(iter_201_3.position, 1, var_201_5, var_201_4, true)

			if var_201_7 < var_201_16 then
				var_201_7 = var_201_16
				var_201_6.bestAoe = {
					id = var_201_14,
					creatures = var_201_16
				}
			end
		end
	end

	local var_201_17 = ({
		[var_0_23.A] = var_201_6.closest,
		[var_0_23.B] = var_201_6.farthest,
		[var_0_23.C] = var_201_6.lowestHealth,
		[var_0_23.D] = var_201_6.highestHealth,
		[var_0_23.E] = var_201_6.bestAoe,
		[var_0_23.F] = var_201_6.closestLowHealth,
		[var_0_23.G] = var_201_6.closestHighHealth,
		[var_0_23.H] = var_201_6.farthestLowHealth,
		[var_0_23.I] = var_201_6.farthestHighHealth
	})[var_201_2]
	local var_201_18 = var_201_17 and var_201_17.id and g_map.getCreatureById(var_201_17.id) or nil
	local var_201_19 = g_game.getAttackingCreature()
	local var_201_20 = var_201_2 == var_0_23.C or var_201_2 == var_0_23.D or var_201_2 == var_0_23.F or var_201_2 == var_0_23.G or var_201_2 == var_0_23.H or var_201_2 == var_0_23.I
	local var_201_21 = 15
	local var_201_22 = 2

	if var_201_20 and var_201_10 and var_201_17 and var_201_17.id and var_201_17.id ~= var_201_9 then
		local var_201_23 = var_201_17.health
		local var_201_24 = var_201_17.distance
		local var_201_25 = false

		if var_201_2 == var_0_23.C then
			var_201_25 = var_201_23 and var_201_21 <= var_201_12 - var_201_23
		elseif var_201_2 == var_0_23.D then
			var_201_25 = var_201_23 and var_201_21 <= var_201_23 - var_201_12
		else
			local var_201_26 = var_201_2 == var_0_23.F or var_201_2 == var_0_23.G
			local var_201_27 = var_201_2 == var_0_23.F or var_201_2 == var_0_23.H

			if var_201_24 and var_201_23 then
				if var_201_26 and var_201_24 <= 1 and var_201_11 > 1 then
					var_201_25 = true
				else
					local var_201_28 = var_201_26 and var_201_11 - var_201_24 or var_201_24 - var_201_11
					local var_201_29 = var_201_27 and var_201_12 - var_201_23 or var_201_23 - var_201_12

					var_201_25 = var_201_22 <= var_201_28 or math.abs(var_201_24 - var_201_11) <= 1 and var_201_21 <= var_201_29
				end
			end
		end

		if not var_201_25 then
			helperConfig.currentLockedTargetId = var_201_9
			var_0_18 = var_201_9

			return
		end
	elseif var_201_20 and var_201_10 and var_201_17 and var_201_17.id == var_201_9 then
		helperConfig.currentLockedTargetId = var_201_9
		var_0_18 = var_201_9

		return
	end

	if var_201_18 and (not var_201_19 or var_201_19:getId() ~= var_201_18:getId()) then
		g_game.doThing(false)

		if g_game.getFollowingCreature() then
			g_game.cancelFollow()
		end

		g_game.attack(var_201_18)
		g_game.doThing(true)

		helperConfig.currentLockedTargetId = var_201_18:getId()
		var_0_18 = var_201_18:getId()
	end
end

var_0_34.checkAutoTarget.action = checkAutoTarget

function checkFriendHealing()
	if not var_0_16 then
		return
	end

	local var_202_0 = g_game.getLocalPlayer()

	if var_202_0 and var_202_0:isPartyMember() then
		onFriendHealing(var_202_0)
	end
end

var_0_34.checkFriendHealing.action = checkFriendHealing

local var_0_83 = 0

function checkAutoHaste()
	if not var_0_16 then
		return
	end

	if not g_game.getLocalPlayer() or helperConfig.haste[1].id == 0 then
		return true
	end

	if not helperConfig.haste[1].enabled then
		return true
	end

	if not helperConfig.haste[1].safecast and var_0_0:isInPz() then
		return true
	end

	local var_203_0 = helperConfig.haste[1].id
	local var_203_1 = Spells.getSpellByClientId(var_203_0)

	if not var_203_1 or var_203_1.id == 0 then
		return false
	end

	if not checkHealthPriority() then
		return
	end

	local var_203_2 = g_clock.millis()

	if var_203_2 < var_0_83 + (var_203_1.duration or hasteSpellDurations[var_203_1.id] or 30000) then
		return
	end

	g_game.doThing(false)
	g_game.talk(var_203_1.words, true)
	g_game.doThing(true)

	var_0_83 = var_203_2
end

var_0_34.checkAutoHaste.action = checkAutoHaste

function checkHealthPriority()
	if not var_0_16 then
		return
	end

	for iter_204_0, iter_204_1 in ipairs(helperConfig.spells) do
		local var_204_0 = var_0_0:getHealth() / var_0_0:getMaxHealth() * 100

		if iter_204_1.id ~= 0 and var_204_0 <= tonumber(iter_204_1.percent) then
			return false
		end
	end

	return true
end

function toggleReconnect(arg_205_0)
	local var_205_0 = g_game.getCharacterName()

	helperConfig.autoReconnect = arg_205_0

	modules.client_login.saveAutoReconnect(var_205_0, arg_205_0)
end

function onFriendHealing(arg_206_0)
	if not var_0_16 then
		return
	end

	local var_206_0 = helperConfig.friendhealing[1]
	local var_206_1 = helperConfig.friendhealing[2]
	local var_206_2 = helperConfig.gransiohealing[1]
	local var_206_3 = helperConfig.gransiohealing[2]
	local var_206_4 = arg_206_0:getPosition()
	local var_206_5 = modules.game_party_list.getUpcomingPartyMembers()

	table.sort(var_206_5, function(arg_207_0, arg_207_1)
		if arg_207_0:getName() == var_206_0.name then
			return true
		elseif arg_207_1:getName() == var_206_0.name then
			return false
		else
			return arg_207_0:getName() < arg_207_1:getName()
		end
	end)

	for iter_206_0, iter_206_1 in ipairs(var_206_5) do
		if not iter_206_1:isPlayer() then
			-- block empty
		else
			local var_206_6 = iter_206_1:getHealthPercent()

			if not (g_map.isSightClear(var_206_4, iter_206_1:getPosition()) and var_0_44(var_206_4, iter_206_1:getPosition())) then
				-- block empty
			else
				if var_206_2.enabled and iter_206_1:getName() == var_206_2.name and var_206_6 <= var_206_2.percent then
					useAutoGranSio(iter_206_1)
				end

				if var_206_3.enabled and iter_206_1:getName() == var_206_3.name and var_206_6 <= var_206_3.percent then
					useAutoGranSio(iter_206_1)
				end

				if var_206_0.enabled and iter_206_1:getName() == var_206_0.name and var_206_6 <= var_206_0.percent and iter_206_1:isPartyMember() then
					if translateVocation(arg_206_0:getVocation()) == 5 then
						useAutoUH(iter_206_1)
					elseif translateVocation(arg_206_0:getVocation()) == 9 then
						useAutoTioSio(iter_206_1)
					else
						useAutoSio(iter_206_1)
					end
				end

				if var_206_1.enabled and iter_206_1:getName() == var_206_1.name and var_206_6 <= var_206_1.percent and iter_206_1:isPartyMember() then
					if translateVocation(arg_206_0:getVocation()) == 5 then
						useAutoUH(iter_206_1)
					elseif translateVocation(arg_206_0:getVocation()) == 9 then
						useAutoTioSio(iter_206_1)
					else
						useAutoSio(iter_206_1)
					end
				end
			end
		end
	end
end

function reset()
	for iter_208_0 = 0, 2 do
		removeAction("spell", var_0_1:recursiveGetChildById("spellButton" .. iter_208_0))
		removeAction("potion", var_0_1:recursiveGetChildById("potionButton" .. iter_208_0))
		removeAction("shooter", shooterPanel:recursiveGetChildById("attackSpellButton" .. iter_208_0))

		if iter_208_0 < 2 then
			removeAction("rune", runePanel:recursiveGetChildById("runeShooterButton" .. iter_208_0))
		end
	end

	removeAction("training", var_0_2:recursiveGetChildById("spellTrainingButton0"))
	removeAction("haste", var_0_2:recursiveGetChildById("hasteButton0"))
end

function removeAction(arg_209_0, arg_209_1, arg_209_2)
	local var_209_0 = tonumber(arg_209_1:getId():match("%d+"))

	if arg_209_0 == "spell" then
		helperConfig.spells[var_209_0 + 1].id = 0
		helperConfig.spells[var_209_0 + 1].percent = 80

		local var_209_1 = var_0_1:recursiveGetChildById("spellButton" .. var_209_0)
		local var_209_2 = var_0_1:recursiveGetChildById("spellPercentLabel" .. var_209_0)

		var_209_1:setImageSource("/images/game/actionbar/actionbarslot")
		var_209_1:setImageClip("0 0 34 34")
		var_209_1:setBorderWidth(0)
		var_209_1:removeTooltip()
		var_209_2:setText("80%")
	elseif arg_209_0 == "shooter" then
		if not arg_209_2 then
			local var_209_3 = getShooterProfile()

			var_209_3.spells[var_209_0 + 1].id = 0
			var_209_3.spells[var_209_0 + 1].percent = 5
			var_209_3.spells[var_209_0 + 1].creatures = 1
			var_209_3.spells[var_209_0 + 1].forceCast = false
			var_209_3.spells[var_209_0 + 1].selfCast = false
			var_209_3.spells[var_209_0 + 1].castMode = 0
			var_209_3.spells[var_209_0 + 1].repeatEvery = 0
			var_209_3.spells[var_209_0 + 1].outOfCycle = false

			resetMagicShooterRotation()
		end

		local var_209_4 = shooterPanel:recursiveGetChildById("attackSpellButton" .. var_209_0)

		var_209_4:setImageSource("/images/game/actionbar/actionbarslot")
		var_209_4:setImageClip("0 0 34 34")
		var_209_4:setBorderWidth(0)
		var_209_4:removeTooltip()

		local var_209_5 = shooterPanel:recursiveGetChildById("spellPercentLabel" .. var_209_0)

		shooterPanel:recursiveGetChildById("rmvPercentButton" .. var_209_0):setEnabled(true)
		shooterPanel:recursiveGetChildById("addPercentButton" .. var_209_0):setEnabled(true)
		var_209_5:setText("5%")

		local var_209_6 = shooterPanel:recursiveGetChildById("conditionSetting" .. var_209_0)

		var_209_6:setChecked(false)
		var_209_6:setVisible(false)

		local var_209_7 = shooterPanel:recursiveGetChildById("countMinCreature" .. var_209_0)

		var_209_7:setCurrentOption("1+")
		var_209_7:enable()

		local var_209_8 = shooterPanel:recursiveGetChildById("selfCast" .. var_209_0)

		if var_209_8 then
			var_209_8:destroy()
		end

		local var_209_9 = shooterPanel:recursiveGetChildById("castMode" .. var_209_0)

		if var_209_9 then
			var_209_9:destroy()
		end

		local var_209_10 = shooterPanel:recursiveGetChildById("repeat" .. var_209_0)

		if var_209_10 then
			var_209_10:destroy()
		end

		local var_209_11 = shooterPanel:recursiveGetChildById("cycle" .. var_209_0)

		if var_209_11 then
			var_209_11:destroy()
		end
	elseif arg_209_0 == "potion" then
		if not helperConfig.potions[var_209_0 + 1] then
			helperConfig.potions[var_209_0 + 1] = {}
		end

		if helperConfig.potions[var_209_0 + 1].id == 7642 or helperConfig.potions[var_209_0 + 1].id == 23374 then
			helperConfig.potions[var_209_0 + 1].priority = 0

			local var_209_12 = var_0_1:recursiveGetChildById("priority" .. var_209_0)

			var_209_12:setImageSource("/images/skin/show-gui-help-grey")
			var_209_12:setTooltip("Uses a healing or mana potion when your health or\nmana reaches the defined percentage.\nPaladins can click on this button to change the potion priority:\n  - Icon: Blue (Mana Priority)\n  - Icon: Red  (Health Priority)")
		end

		helperConfig.potions[var_209_0 + 1].id = 0
		helperConfig.potions[var_209_0 + 1].percent = 50

		local var_209_13 = var_0_1:recursiveGetChildById("potionButton" .. var_209_0)

		var_209_13:setImageSource("/images/game/actionbar/actionbarslot")

		local var_209_14 = var_0_1:recursiveGetChildById("potionPercentLabel" .. var_209_0)

		if var_209_13.potionItem then
			var_209_13.potionItem:destroy()
		end

		var_209_14:setText("50%")
	elseif arg_209_0 == "rune" then
		if not arg_209_2 then
			local var_209_15 = getShooterProfile()

			if not var_209_15.runes[var_209_0 + 1] then
				var_209_15.runes[var_209_0 + 1] = {}
			end

			var_209_15.runes[var_209_0 + 1].id = 0
			var_209_15.runes[var_209_0 + 1].creatures = 1
			var_209_15.runes[var_209_0 + 1].forceCast = false
			var_209_15.runes[var_209_0 + 1].castMode = 0

			resetMagicShooterRotation()
		end

		local var_209_16 = runePanel:recursiveGetChildById("runeShooterButton" .. var_209_0)

		var_209_16:setImageSource("/images/game/actionbar/actionbarslot")
		var_209_16:removeTooltip()

		local var_209_17 = runePanel:recursiveGetChildById("countMinCreature" .. var_209_0)

		var_209_17:setCurrentOption("1+")
		var_209_17:enable()

		local var_209_18 = runePanel:recursiveGetChildById("conditionSetting" .. var_209_0)

		var_209_18:setVisible(false)
		var_209_18:setChecked(false)

		local var_209_19 = runePanel:recursiveGetChildById("runeCastMode" .. var_209_0)

		if var_209_19 then
			var_209_19:destroy()
		end

		if var_209_16.runeItem then
			var_209_16.runeItem:destroy()
		end
	elseif arg_209_0 == "training" then
		helperConfig.training[var_209_0 + 1].id = 0
		helperConfig.training[var_209_0 + 1].percent = 0
		helperConfig.training[var_209_0 + 1].enabled = false

		local var_209_20 = var_0_2:recursiveGetChildById("spellTrainingButton" .. var_209_0)
		local var_209_21 = var_0_2:recursiveGetChildById("spellTrainingPercent" .. var_209_0)

		var_209_20:setImageSource("/images/game/actionbar/actionbarslot")
		var_209_20:setImageClip("0 0 34 34")
		var_209_20:setBorderWidth(0)
		var_209_20:removeTooltip()
		var_209_21:setCurrentOption("100%")
		var_0_2:recursiveGetChildById("enableTraining" .. var_209_0):setChecked(false)
	elseif arg_209_0 == "haste" then
		helperConfig.haste[var_209_0 + 1].id = 0
		helperConfig.haste[var_209_0 + 1].enabled = false
		helperConfig.haste[var_209_0 + 1].safecast = false

		local var_209_22 = var_0_2:recursiveGetChildById("hasteButton" .. var_209_0)

		var_209_22:setImageSource("/images/game/actionbar/actionbarslot")
		var_209_22:setImageClip("0 0 34 34")
		var_209_22:setBorderWidth(0)
		var_209_22:removeTooltip()
		var_0_2:recursiveGetChildById("enableHaste" .. var_209_0):setChecked(false)
		var_0_2:recursiveGetChildById("castOnPz"):setChecked(false)
	elseif arg_209_0 == "exercise" then
		var_0_2:recursiveGetChildById("autoTrainingItem"):setImageSource("/images/game/actionbar/actionbarslot")

		if arg_209_1.potionItem then
			arg_209_1.potionItem:destroy()
		end
	end
end

function loadProfileOptions()
	local var_210_0 = helperConfig.selectedShooterProfile
	local var_210_1 = presetsPanel:recursiveGetChildById("presets")

	if var_210_1 then
		if var_210_1:getOptionsCount() > 0 then
			return
		end

		local var_210_2 = {}

		for iter_210_0, iter_210_1 in pairs(helperConfig.shooterProfiles) do
			table.insert(var_210_2, iter_210_0)
		end

		table.sort(var_210_2)

		for iter_210_2, iter_210_3 in ipairs(var_210_2) do
			var_210_1:addOption(iter_210_3)
		end

		var_210_1:setCurrentOption(var_210_0)
		var_210_1:updateCurrentOption(var_210_0)
		var_0_74(var_210_1, var_210_0)
	end
end

function loadShooterProfileByName(arg_211_0)
	helperConfig.selectedShooterProfile = arg_211_0

	local var_211_0 = getShooterProfile()

	if not var_211_0 then
		return
	end

	resetMagicShooterRotation()

	if helperConfig.magicShooterEnabled then
		var_0_52(var_211_0.instance, var_211_0.aura)
		processPendingInstance()
	else
		var_0_53()
	end

	local var_211_1 = var_0_5:recursiveGetChildById("currentPresetName")

	if var_211_1 then
		var_211_1:setText(arg_211_0)
	end

	updatePresetStatusLabel()

	if var_211_0.autoTargetMode then
		helperConfig.autoTargetMode = var_211_0.autoTargetMode

		local var_211_2 = enableButtons:recursiveGetChildById("autoTargetMode")

		if var_211_2 then
			for iter_211_0, iter_211_1 in pairs(var_0_23) do
				if iter_211_1 == var_211_0.autoTargetMode then
					var_211_2:setCurrentOption(iter_211_0)

					break
				end
			end
		end
	end

	for iter_211_2, iter_211_3 in pairs(var_211_0.spells) do
		if iter_211_3.id <= 0 then
			removeAction("shooter", shooterPanel:recursiveGetChildById("attackSpellButton" .. iter_211_2 - 1))
			setupCastModeBadge(iter_211_2 - 1, nil)
			setupRepeatBadge(iter_211_2 - 1, nil)
			setupCycleBadge(iter_211_2 - 1, nil)
		else
			local var_211_3 = shooterPanel:recursiveGetChildById("attackSpellButton" .. iter_211_2 - 1)
			local var_211_4 = shooterPanel:recursiveGetChildById("countMinCreature" .. iter_211_2 - 1)
			local var_211_5 = shooterPanel:recursiveGetChildById("priority" .. iter_211_2 - 1)
			local var_211_6 = shooterPanel:recursiveGetChildById("conditionSetting" .. iter_211_2 - 1)
			local var_211_7 = shooterPanel:recursiveGetChildById("selfCast" .. iter_211_2 - 1)

			if var_211_7 then
				var_211_7:destroy()
			end

			var_211_6:setChecked(iter_211_3.forceCast)
			var_211_5:setCurrentOption(var_0_43(iter_211_3.priority), true)
			var_211_4:setCurrentOption(tostring(iter_211_3.creatures) .. "+", true)

			local var_211_8 = Spells.getSpellDataById(iter_211_3.id)

			if var_211_8 then
				local var_211_9 = var_211_8.clientId
				local var_211_10 = SpelllistSettings.Default.iconsFolder
				local var_211_11 = Spells.getImageClipNormal(var_211_9, "Default")

				var_211_3:setImageSource(var_211_10)
				var_211_3:setImageClip(var_211_11)
				var_211_3:setBorderColorTop("#1b1b1b")
				var_211_3:setBorderColorLeft("#1b1b1b")
				var_211_3:setBorderColorRight("#757575")
				var_211_3:setBorderColorBottom("#757575")
				var_211_3:setBorderWidth(1)
				var_211_3:setSpellPreviewTooltipById(iter_211_3.id, "Spell: " .. Spells.getSpellNameByWords(var_211_8.words) .. "\nWords: " .. var_211_8.words)

				if not table.contains(var_0_58, var_211_8.id) and var_211_6 then
					var_211_6:setTooltip(tr("Cast if have +1 creatures"))
				end

				if var_211_4 and not var_0_62(var_211_8) and not var_0_60(var_211_8) and not table.contains(var_0_58, var_211_8.id) then
					var_211_4:setCurrentOption("1+")
					var_211_4:disable()

					iter_211_3.creatures = 1

					var_211_6:setVisible(true)
				else
					var_211_4:setEnabled(true)
					var_211_4:setCurrentOption(tostring(iter_211_3.creatures) .. "+")
					var_211_6:setVisible(false)
					var_211_6:setChecked(false)
				end
			end

			setupCastModeBadge(iter_211_2 - 1, var_211_8)
			setupRepeatBadge(iter_211_2 - 1, var_211_8)
			setupCycleBadge(iter_211_2 - 1, var_211_8)
			updateButton(var_211_3)
			shooterPanel:recursiveGetChildById("spellPercentLabel" .. iter_211_2 - 1):setText(tostring(iter_211_3.percent) .. "%")

			if iter_211_3.percent <= 1 then
				shooterPanel:recursiveGetChildById("rmvPercentButton" .. iter_211_2 - 1):setEnabled(false)
			elseif iter_211_3.percent >= 99 then
				shooterPanel:recursiveGetChildById("addPercentButton" .. iter_211_2 - 1):setEnabled(false)
			end
		end
	end

	for iter_211_4, iter_211_5 in pairs(var_211_0.runes) do
		if iter_211_5.id <= 0 then
			removeAction("rune", runePanel:recursiveGetChildById("runeShooterButton" .. iter_211_4 - 1))
			setupRuneCastModeBadge(iter_211_4 - 1)
		else
			local var_211_12 = runePanel:recursiveGetChildById("runeShooterButton" .. iter_211_4 - 1)

			if var_211_12.runeItem then
				var_211_12.runeItem:destroy()
			end

			local var_211_13 = g_ui.createWidget("RuneItem", var_211_12)

			var_211_13:setItemId(iter_211_5.id)
			var_211_13:setId("runeItem")

			local var_211_14 = runePanel:recursiveGetChildById("countMinCreature" .. iter_211_4 - 1)

			var_211_14:setCurrentOption(tostring(iter_211_5.creatures) .. "+")

			local var_211_15 = runePanel:recursiveGetChildById("conditionSetting" .. iter_211_4 - 1)

			var_211_15:setVisible(false)
			var_211_15:setChecked(iter_211_5.forceCast)

			local var_211_16 = Spells.getRuneSpellByItem(iter_211_5.id)

			if var_211_16 then
				if not var_211_16.area then
					var_211_14:disable()
					var_211_15:setVisible(true)
				else
					var_211_14:setEnabled(true)
					var_211_14:setCurrentOption(tostring(iter_211_5.creatures) .. "+")
					var_211_15:setVisible(false)
					var_211_15:setChecked(false)
				end

				var_211_12:setSpellPreviewTooltipById(var_211_16.id, string.format(var_211_16.name .. " %s", var_211_16.area and "(Area Damage)" or "(Single Damage)"))
			end

			runePanel:recursiveGetChildById("runePriority" .. iter_211_4 - 1):setCurrentOption(var_0_43(iter_211_5.priority), true)
			setupRuneCastModeBadge(iter_211_4 - 1)
		end
	end
end

function onLoadHelperData()
	for iter_212_0, iter_212_1 in pairs(helperConfig.spells) do
		if iter_212_1.id ~= 0 then
			local var_212_0 = var_0_1:recursiveGetChildById("spellButton" .. iter_212_0 - 1)
			local var_212_1 = Spells.getSpellDataById(iter_212_1.id)

			if var_212_1 then
				local var_212_2 = var_212_1.clientId
				local var_212_3 = SpelllistSettings.Default.iconsFolder
				local var_212_4 = Spells.getImageClipNormal(var_212_2, "Default")

				var_212_0:setImageSource(var_212_3)
				var_212_0:setImageClip(var_212_4)
				var_212_0:setBorderColorTop("#1b1b1b")
				var_212_0:setBorderColorLeft("#1b1b1b")
				var_212_0:setBorderColorRight("#757575")
				var_212_0:setBorderColorBottom("#757575")
				var_212_0:setBorderWidth(1)
				var_212_0:setSpellPreviewTooltipById(iter_212_1.id, "Spell: " .. Spells.getSpellNameByWords(var_212_1.words) .. "\nWords: " .. var_212_1.words)
			end
		end

		var_0_1:recursiveGetChildById("spellPercentLabel" .. iter_212_0 - 1):setText(tostring(iter_212_1.percent) .. "%")
	end

	for iter_212_2, iter_212_3 in pairs(helperConfig.potions) do
		if iter_212_3.id ~= 0 then
			local var_212_5 = var_0_1:recursiveGetChildById("potionButton" .. iter_212_2 - 1)
			local var_212_6 = g_ui.createWidget("PotionItem", var_212_5)

			var_212_6:setItemId(iter_212_3.id)
			var_212_6:setId("potionItem")

			if iter_212_3.id == 7642 or iter_212_3.id == 23374 then
				local var_212_7 = var_0_1:recursiveGetChildById("priority" .. iter_212_2 - 1)

				if iter_212_3.priority == 1 then
					var_212_7:setImageSource("/images/skin/show-gui-help-red")
					var_212_7:setTooltip("This potion is healing health...")
					var_212_7:setActionId(1)

					helperConfig.potions[iter_212_2].priority = 1
				else
					var_212_7:setImageSource("/images/skin/show-gui-help-blue")
					var_212_7:setTooltip("This potion is healing mana...")
					var_212_7:setActionId(2)

					helperConfig.potions[iter_212_2].priority = 2
				end
			end
		end

		var_0_1:recursiveGetChildById("potionPercentLabel" .. iter_212_2 - 1):setText(tostring(iter_212_3.percent) .. "%")
	end

	for iter_212_4, iter_212_5 in pairs(helperConfig.training) do
		if iter_212_5.id ~= 0 then
			local var_212_8 = var_0_2:recursiveGetChildById("spellTrainingButton" .. iter_212_4 - 1)
			local var_212_9 = Spells.getSpellDataById(iter_212_5.id)

			if var_212_9 then
				local var_212_10 = var_212_9.clientId
				local var_212_11 = SpelllistSettings.Default.iconsFolder
				local var_212_12 = Spells.getImageClipNormal(var_212_10, "Default")

				var_212_8:setImageSource(var_212_11)
				var_212_8:setImageClip(var_212_12)
				var_212_8:setBorderColorTop("#1b1b1b")
				var_212_8:setBorderColorLeft("#1b1b1b")
				var_212_8:setBorderColorRight("#757575")
				var_212_8:setBorderColorBottom("#757575")
				var_212_8:setBorderWidth(1)
				var_212_8:setSpellPreviewTooltipById(iter_212_5.id, "Spell: " .. Spells.getSpellNameByWords(var_212_9.words) .. "\nWords: " .. var_212_9.words)
			end

			var_0_2:recursiveGetChildById("spellTrainingPercent" .. iter_212_4 - 1):setCurrentOption(tostring(iter_212_5.percent) .. "%")
			var_0_2:recursiveGetChildById("enableTraining" .. iter_212_4 - 1):setChecked(iter_212_5.enabled)
		end
	end

	for iter_212_6, iter_212_7 in pairs(helperConfig.haste) do
		if iter_212_7.id ~= 0 then
			local var_212_13 = var_0_2:recursiveGetChildById("hasteButton" .. iter_212_6 - 1)
			local var_212_14 = Spells.getSpellDataById(iter_212_7.id)

			if var_212_14 then
				local var_212_15 = var_212_14.clientId
				local var_212_16 = SpelllistSettings.Default.iconsFolder
				local var_212_17 = Spells.getImageClipNormal(var_212_15, "Default")

				var_212_13:setImageSource(var_212_16)
				var_212_13:setImageClip(var_212_17)
				var_212_13:setBorderColorTop("#1b1b1b")
				var_212_13:setBorderColorLeft("#1b1b1b")
				var_212_13:setBorderColorRight("#757575")
				var_212_13:setBorderColorBottom("#757575")
				var_212_13:setBorderWidth(1)
				var_212_13:setSpellPreviewTooltipById(iter_212_7.id, "Spell: " .. Spells.getSpellNameByWords(var_212_14.words) .. "\nWords: " .. var_212_14.words)
			end

			var_0_2:recursiveGetChildById("enableHaste" .. iter_212_6 - 1):setChecked(iter_212_7.enabled)
			var_0_2:recursiveGetChildById("castOnPz"):setChecked(iter_212_7.safecast)
		end
	end

	loadShooterProfileByName(helperConfig.selectedShooterProfile)
	var_0_2:recursiveGetChildById("eatFood"):setChecked(helperConfig.autoEatFood)
	var_0_2:recursiveGetChildById("reconnect"):setChecked(helperConfig.autoReconnect)
	var_0_2:recursiveGetChildById("changeGold"):setChecked(helperConfig.autoChangeGold)
	enableButtons:recursiveGetChildById("enableMagicShooter"):setChecked(helperConfig.magicShooterEnabled)

	local var_212_18 = enableButtons:recursiveGetChildById("enableStrictOrder")

	if var_212_18 then
		var_212_18:setChecked(helperConfig.magicShooterStrictOrder == true)
	end

	local var_212_19 = enableButtons:recursiveGetChildById("enableHotkeyPriority")

	if var_212_19 then
		var_212_19:setChecked(helperConfig.magicShooterHotkeyPriority == true)
	end

	enableButtons:recursiveGetChildById("enableAutoTarget"):setChecked(helperConfig.autoTargetEnabled)

	local var_212_20 = enableButtons:recursiveGetChildById("autoTargetMode")

	for iter_212_8, iter_212_9 in pairs(var_0_23) do
		if iter_212_9 == helperConfig.autoTargetMode then
			var_212_20:setCurrentOption(iter_212_8)

			break
		end
	end
end

local var_0_84 = "RTC-"
local var_0_85 = 1

local function var_0_86(arg_213_0, arg_213_1, arg_213_2, arg_213_3)
	arg_213_0 = tonumber(arg_213_0)

	if not arg_213_0 then
		return arg_213_3
	end

	arg_213_0 = math.floor(arg_213_0)

	if arg_213_0 < arg_213_1 then
		return arg_213_1
	end

	if arg_213_2 < arg_213_0 then
		return arg_213_2
	end

	return arg_213_0
end

local function var_0_87(arg_214_0)
	return arg_214_0 == true
end

local function var_0_88(arg_215_0)
	local var_215_0 = 0

	for iter_215_0 = 1, #arg_215_0 do
		var_215_0 = (var_215_0 + arg_215_0:byte(iter_215_0) * iter_215_0) % 65535
	end

	return var_215_0
end

local function var_0_89()
	local var_216_0 = getShooterProfile()
	local var_216_1 = g_game.getLocalPlayer()
	local var_216_2 = {
		v = var_0_85,
		voc = var_216_1 and translateVocation(var_216_1:getVocation()) or 0,
		name = helperConfig.selectedShooterProfile or "",
		spells = {},
		runes = {},
		instance = tonumber(var_216_0.instance) or 0,
		aura = tonumber(var_216_0.aura) or 0,
		autoTargetMode = var_216_0.autoTargetMode,
		potions = {},
		healing = {},
		friendhealing = {},
		gransiohealing = {},
		training = {},
		haste = {}
	}

	for iter_216_0, iter_216_1 in ipairs(var_216_0.spells or {}) do
		var_216_2.spells[#var_216_2.spells + 1] = {
			id = tonumber(iter_216_1.id) or 0,
			percent = var_0_86(iter_216_1.percent, 1, 100, 5),
			creatures = var_0_86(iter_216_1.creatures, 1, 10, 1),
			priority = var_0_86(iter_216_1.priority, 1, 7, 1),
			repeatEvery = var_0_86(iter_216_1.repeatEvery, 0, 3, 0),
			outOfCycle = var_0_87(iter_216_1.outOfCycle),
			forceCast = var_0_87(iter_216_1.forceCast),
			castMode = var_0_86(iter_216_1.castMode, 0, 2, 0)
		}
	end

	for iter_216_2, iter_216_3 in ipairs(var_216_0.runes or {}) do
		var_216_2.runes[#var_216_2.runes + 1] = {
			id = tonumber(iter_216_3.id) or 0,
			creatures = var_0_86(iter_216_3.creatures, 1, 10, 1),
			priority = var_0_86(iter_216_3.priority, 1, 7, 6),
			forceCast = var_0_87(iter_216_3.forceCast)
		}
	end

	for iter_216_4, iter_216_5 in ipairs(helperConfig.potions or {}) do
		var_216_2.potions[#var_216_2.potions + 1] = {
			id = tonumber(iter_216_5.id) or 0,
			percent = var_0_86(iter_216_5.percent, 0, 100, 50),
			priority = var_0_86(iter_216_5.priority, 0, 2, 0)
		}
	end

	for iter_216_6, iter_216_7 in ipairs(helperConfig.spells or {}) do
		var_216_2.healing[#var_216_2.healing + 1] = {
			id = tonumber(iter_216_7.id) or 0,
			percent = var_0_86(iter_216_7.percent, 0, 100, 80)
		}
	end

	for iter_216_8, iter_216_9 in ipairs(helperConfig.friendhealing or {}) do
		var_216_2.friendhealing[#var_216_2.friendhealing + 1] = {
			percent = var_0_86(iter_216_9.percent, 0, 100, 0),
			enabled = var_0_87(iter_216_9.enabled)
		}
	end

	for iter_216_10, iter_216_11 in ipairs(helperConfig.gransiohealing or {}) do
		var_216_2.gransiohealing[#var_216_2.gransiohealing + 1] = {
			percent = var_0_86(iter_216_11.percent, 0, 100, 0),
			enabled = var_0_87(iter_216_11.enabled)
		}
	end

	for iter_216_12, iter_216_13 in ipairs(helperConfig.training or {}) do
		var_216_2.training[#var_216_2.training + 1] = {
			id = tonumber(iter_216_13.id) or 0,
			percent = var_0_86(iter_216_13.percent, 0, 100, 0),
			enabled = var_0_87(iter_216_13.enabled)
		}
	end

	for iter_216_14, iter_216_15 in ipairs(helperConfig.haste or {}) do
		var_216_2.haste[#var_216_2.haste + 1] = {
			id = tonumber(iter_216_15.id) or 0,
			enabled = var_0_87(iter_216_15.enabled),
			safecast = var_0_87(iter_216_15.safecast)
		}
	end

	return var_216_2
end

function flashShareStatus(arg_217_0, arg_217_1)
	if not var_0_4 then
		return
	end

	local var_217_0 = var_0_4:recursiveGetChildById("shareStatusLabel")

	if not var_217_0 then
		return
	end

	var_217_0:setText(arg_217_0)
	var_217_0:setColor(arg_217_1 and "#e06c6c" or "#44ad25")
	var_217_0:setVisible(true)

	if var_0_10 then
		removeEvent(var_0_10)
	end

	var_0_10 = scheduleEvent(function()
		if var_217_0 then
			var_217_0:setVisible(false)
		end

		var_0_10 = nil
	end, 4000)
end

local function var_0_90(arg_219_0)
	return arg_219_0 and "1" or "0"
end

local function var_0_91(arg_220_0)
	arg_220_0 = tostring(arg_220_0 or ""):gsub("[,;|]", " "):gsub("%s+", " ")

	return arg_220_0:sub(1, 24)
end

local function var_0_92(arg_221_0)
	local var_221_0 = {}

	var_221_0[#var_221_0 + 1] = table.concat({
		arg_221_0.voc or 0,
		arg_221_0.instance or 0,
		arg_221_0.aura or 0,
		arg_221_0.autoTargetMode or 0,
		var_0_91(arg_221_0.name)
	}, ",")

	local var_221_1 = {}

	for iter_221_0, iter_221_1 in ipairs(arg_221_0.spells) do
		var_221_1[#var_221_1 + 1] = table.concat({
			iter_221_1.id,
			iter_221_1.percent,
			iter_221_1.creatures,
			iter_221_1.priority,
			iter_221_1.repeatEvery,
			var_0_90(iter_221_1.outOfCycle),
			var_0_90(iter_221_1.forceCast),
			iter_221_1.castMode
		}, ",")
	end

	var_221_0[#var_221_0 + 1] = table.concat(var_221_1, ";")

	local var_221_2 = {}

	for iter_221_2, iter_221_3 in ipairs(arg_221_0.healing or {}) do
		var_221_2[#var_221_2 + 1] = table.concat({
			iter_221_3.id,
			iter_221_3.percent
		}, ",")
	end

	var_221_0[#var_221_0 + 1] = table.concat(var_221_2, ";")

	local var_221_3 = {}

	for iter_221_4, iter_221_5 in ipairs(arg_221_0.runes) do
		var_221_3[#var_221_3 + 1] = table.concat({
			iter_221_5.id,
			iter_221_5.creatures,
			iter_221_5.priority,
			var_0_90(iter_221_5.forceCast)
		}, ",")
	end

	var_221_0[#var_221_0 + 1] = table.concat(var_221_3, ";")

	local var_221_4 = {}

	for iter_221_6, iter_221_7 in ipairs(arg_221_0.potions) do
		var_221_4[#var_221_4 + 1] = table.concat({
			iter_221_7.id,
			iter_221_7.percent,
			iter_221_7.priority
		}, ",")
	end

	var_221_0[#var_221_0 + 1] = table.concat(var_221_4, ";")

	local function var_221_5(arg_222_0)
		local var_222_0 = {}

		for iter_222_0, iter_222_1 in ipairs(arg_222_0) do
			var_222_0[#var_222_0 + 1] = table.concat({
				iter_222_1.percent,
				var_0_90(iter_222_1.enabled)
			}, ",")
		end

		return table.concat(var_222_0, ";")
	end

	var_221_0[#var_221_0 + 1] = var_221_5(arg_221_0.friendhealing)
	var_221_0[#var_221_0 + 1] = var_221_5(arg_221_0.gransiohealing)

	local var_221_6 = {}

	for iter_221_8, iter_221_9 in ipairs(arg_221_0.training) do
		var_221_6[#var_221_6 + 1] = table.concat({
			iter_221_9.id,
			iter_221_9.percent,
			var_0_90(iter_221_9.enabled)
		}, ",")
	end

	var_221_0[#var_221_0 + 1] = table.concat(var_221_6, ";")

	local var_221_7 = {}

	for iter_221_10, iter_221_11 in ipairs(arg_221_0.haste) do
		var_221_7[#var_221_7 + 1] = table.concat({
			iter_221_11.id,
			var_0_90(iter_221_11.enabled),
			var_0_90(iter_221_11.safecast)
		}, ",")
	end

	var_221_0[#var_221_0 + 1] = table.concat(var_221_7, ";")

	return table.concat(var_221_0, "|")
end

local function var_0_93()
	local var_223_0 = var_0_89()
	local var_223_1, var_223_2 = pcall(var_0_92, var_223_0)

	if not var_223_1 or not var_223_2 then
		return nil
	end

	return string.format("%s%d.%d.%s", var_0_84, var_0_85, var_0_88(var_223_2), var_223_2)
end

function exportShooterCode()
	local var_224_0 = var_0_93()

	if not var_224_0 then
		flashShareStatus("Export failed", true)

		return nil
	end

	g_window.setClipboardText(var_224_0)
	flashShareStatus("Code copied!")

	return var_224_0
end

local function var_0_94(arg_225_0, arg_225_1)
	local var_225_0 = {}

	if arg_225_0 == nil or arg_225_0 == "" then
		return var_225_0
	end

	for iter_225_0 in (arg_225_0 .. arg_225_1):gmatch("(.-)" .. arg_225_1) do
		var_225_0[#var_225_0 + 1] = iter_225_0
	end

	return var_225_0
end

local function var_0_95(arg_226_0)
	local var_226_0 = var_0_94(arg_226_0, "|")

	if #var_226_0 < 9 then
		return nil
	end

	local var_226_1 = {
		spells = {},
		healing = {},
		runes = {},
		potions = {},
		friendhealing = {},
		gransiohealing = {},
		training = {},
		haste = {}
	}
	local var_226_2 = var_0_94(var_226_0[1], ",")

	var_226_1.voc = tonumber(var_226_2[1]) or 0
	var_226_1.instance = tonumber(var_226_2[2]) or 0
	var_226_1.aura = tonumber(var_226_2[3]) or 0
	var_226_1.autoTargetMode = tonumber(var_226_2[4]) or 0
	var_226_1.name = var_226_2[5] or ""

	for iter_226_0, iter_226_1 in ipairs(var_0_94(var_226_0[2], ";")) do
		local var_226_3 = var_0_94(iter_226_1, ",")

		var_226_1.spells[#var_226_1.spells + 1] = {
			id = tonumber(var_226_3[1]) or 0,
			percent = tonumber(var_226_3[2]),
			creatures = tonumber(var_226_3[3]),
			priority = tonumber(var_226_3[4]),
			repeatEvery = tonumber(var_226_3[5]),
			outOfCycle = var_226_3[6] == "1",
			forceCast = var_226_3[7] == "1",
			castMode = tonumber(var_226_3[8])
		}
	end

	for iter_226_2, iter_226_3 in ipairs(var_0_94(var_226_0[3], ";")) do
		local var_226_4 = var_0_94(iter_226_3, ",")

		var_226_1.healing[#var_226_1.healing + 1] = {
			id = tonumber(var_226_4[1]) or 0,
			percent = tonumber(var_226_4[2])
		}
	end

	for iter_226_4, iter_226_5 in ipairs(var_0_94(var_226_0[4], ";")) do
		local var_226_5 = var_0_94(iter_226_5, ",")

		var_226_1.runes[#var_226_1.runes + 1] = {
			id = tonumber(var_226_5[1]) or 0,
			creatures = tonumber(var_226_5[2]),
			priority = tonumber(var_226_5[3]),
			forceCast = var_226_5[4] == "1"
		}
	end

	for iter_226_6, iter_226_7 in ipairs(var_0_94(var_226_0[5], ";")) do
		local var_226_6 = var_0_94(iter_226_7, ",")

		var_226_1.potions[#var_226_1.potions + 1] = {
			id = tonumber(var_226_6[1]) or 0,
			percent = tonumber(var_226_6[2]),
			priority = tonumber(var_226_6[3])
		}
	end

	local function var_226_7(arg_227_0, arg_227_1)
		for iter_227_0, iter_227_1 in ipairs(var_0_94(arg_227_0, ";")) do
			local var_227_0 = var_0_94(iter_227_1, ",")

			arg_227_1[#arg_227_1 + 1] = {
				percent = tonumber(var_227_0[1]),
				enabled = var_227_0[2] == "1"
			}
		end
	end

	var_226_7(var_226_0[6], var_226_1.friendhealing)
	var_226_7(var_226_0[7], var_226_1.gransiohealing)

	for iter_226_8, iter_226_9 in ipairs(var_0_94(var_226_0[8], ";")) do
		local var_226_8 = var_0_94(iter_226_9, ",")

		var_226_1.training[#var_226_1.training + 1] = {
			id = tonumber(var_226_8[1]) or 0,
			percent = tonumber(var_226_8[2]),
			enabled = var_226_8[3] == "1"
		}
	end

	for iter_226_10, iter_226_11 in ipairs(var_0_94(var_226_0[9], ";")) do
		local var_226_9 = var_0_94(iter_226_11, ",")

		var_226_1.haste[#var_226_1.haste + 1] = {
			id = tonumber(var_226_9[1]) or 0,
			enabled = var_226_9[2] == "1",
			safecast = var_226_9[3] == "1"
		}
	end

	return var_226_1
end

local function var_0_96(arg_228_0)
	if type(arg_228_0) ~= "string" then
		return nil, "No code provided."
	end

	arg_228_0 = arg_228_0:gsub("^%s+", ""):gsub("%s+$", "")

	if #arg_228_0 < #var_0_84 + 4 then
		return nil, "Code is too short or empty."
	end

	if arg_228_0:sub(1, #var_0_84) ~= var_0_84 then
		return nil, "Not an RTCaster code (must start with " .. var_0_84 .. ")."
	end

	local var_228_0, var_228_1, var_228_2 = arg_228_0:sub(#var_0_84 + 1):match("^(%d+)%.(%d+)%.(.+)$")
	local var_228_3, var_228_4 = tonumber(var_228_0), tonumber(var_228_1)

	if not var_228_3 or not var_228_4 or not var_228_2 then
		return nil, "Malformed code."
	end

	if var_228_3 > var_0_85 then
		return nil, "Code is from a newer version and can't be read."
	end

	if var_0_88(var_228_2) ~= var_228_4 then
		return nil, "Code is corrupted (checksum mismatch)."
	end

	local var_228_5

	if not pcall(function()
		var_228_5 = var_0_95(var_228_2)
	end) or type(var_228_5) ~= "table" then
		return nil, "Could not read the code content."
	end

	return var_228_5, nil
end

local function var_0_97(arg_230_0)
	local var_230_0 = g_game.getLocalPlayer()
	local var_230_1 = var_230_0 and translateVocation(var_230_0:getVocation()) or 0
	local var_230_2 = var_0_24(var_0_29)
	local var_230_3 = 0
	local var_230_4 = type(arg_230_0.spells) == "table" and arg_230_0.spells or {}

	for iter_230_0 = 1, #var_230_2.spells do
		local var_230_5 = var_230_4[iter_230_0]
		local var_230_6 = var_230_2.spells[iter_230_0]

		if type(var_230_5) == "table" then
			local var_230_7 = tonumber(var_230_5.id) and var_230_5.id ~= 0 and Spells.getSpellByClientId(var_230_5.id) or nil

			if var_230_7 and not table.contains(var_230_7.vocations, var_230_1) then
				var_230_3 = var_230_3 + 1
				var_230_7 = nil
			end

			if var_230_7 then
				var_230_6.id = var_230_5.id
				var_230_6.percent = var_0_86(var_230_5.percent, 1, 100, 5)
				var_230_6.creatures = var_0_86(var_230_5.creatures, 1, 10, 1)
				var_230_6.priority = var_0_86(var_230_5.priority, 1, 7, iter_230_0)
				var_230_6.repeatEvery = var_0_86(var_230_5.repeatEvery, 0, 3, 0)
				var_230_6.outOfCycle = var_0_87(var_230_5.outOfCycle)
				var_230_6.forceCast = var_0_87(var_230_5.forceCast)
				var_230_6.castMode = var_0_86(var_230_5.castMode, 0, 2, 0)
			end
		end
	end

	local var_230_8 = type(arg_230_0.runes) == "table" and arg_230_0.runes or {}

	for iter_230_1 = 1, #var_230_2.runes do
		local var_230_9 = var_230_8[iter_230_1]
		local var_230_10 = var_230_2.runes[iter_230_1]

		if type(var_230_9) == "table" and (tonumber(var_230_9.id) and var_230_9.id ~= 0 and Spells.getRuneSpellByItem(var_230_9.id) or nil) then
			var_230_10.id = var_230_9.id
			var_230_10.creatures = var_0_86(var_230_9.creatures, 1, 10, 1)
			var_230_10.priority = var_0_86(var_230_9.priority, 1, 7, 5 + iter_230_1)
			var_230_10.forceCast = var_0_87(var_230_9.forceCast)
		end
	end

	local function var_230_11(arg_231_0)
		if not arg_231_0 or arg_231_0 == 0 then
			return 0
		end

		local var_231_0 = var_0_49[var_230_1]

		if not var_231_0 then
			return 0
		end

		for iter_231_0, iter_231_1 in ipairs(var_231_0) do
			local var_231_1 = SpellInfo.Default[iter_231_1]

			if var_231_1 and var_231_1.id == arg_231_0 then
				return arg_231_0
			end
		end

		return 0
	end

	var_230_2.instance = var_230_11(tonumber(arg_230_0.instance))
	var_230_2.aura = var_230_11(tonumber(arg_230_0.aura))

	if arg_230_0.autoTargetMode and var_0_23[arg_230_0.autoTargetMode] ~= nil then
		var_230_2.autoTargetMode = arg_230_0.autoTargetMode
	elseif type(arg_230_0.autoTargetMode) == "number" then
		var_230_2.autoTargetMode = arg_230_0.autoTargetMode
	end

	return var_230_2, var_230_3
end

local function var_0_98(arg_232_0)
	local var_232_0 = 0
	local var_232_1 = g_game.getLocalPlayer()

	if var_232_1 then
		var_232_0 = translateVocation(var_232_1:getVocation())
	end

	if type(arg_232_0.healing) == "table" then
		for iter_232_0, iter_232_1 in ipairs(arg_232_0.healing) do
			if helperConfig.spells[iter_232_0] and type(iter_232_1) == "table" then
				local var_232_2 = tonumber(iter_232_1.id) and iter_232_1.id ~= 0 and Spells.getSpellByClientId(iter_232_1.id) or nil

				if var_232_2 and not table.contains(var_232_2.vocations, var_232_0) then
					var_232_2 = nil
				end

				helperConfig.spells[iter_232_0].id = var_232_2 and iter_232_1.id or 0
				helperConfig.spells[iter_232_0].percent = var_0_86(iter_232_1.percent, 0, 100, 80)
			end
		end
	end

	if type(arg_232_0.potions) == "table" then
		for iter_232_2, iter_232_3 in ipairs(arg_232_0.potions) do
			if helperConfig.potions[iter_232_2] and type(iter_232_3) == "table" then
				local var_232_3 = tonumber(iter_232_3.id) and iter_232_3.id ~= 0 and (isHealthPotion(iter_232_3.id) or isManaPotion(iter_232_3.id))

				helperConfig.potions[iter_232_2].id = var_232_3 and iter_232_3.id or 0
				helperConfig.potions[iter_232_2].percent = var_0_86(iter_232_3.percent, 0, 100, 50)
				helperConfig.potions[iter_232_2].priority = var_0_86(iter_232_3.priority, 0, 2, 0)
			end
		end
	end

	local function var_232_4(arg_233_0, arg_233_1)
		if type(arg_233_1) ~= "table" then
			return
		end

		for iter_233_0, iter_233_1 in ipairs(arg_233_1) do
			if arg_233_0[iter_233_0] and type(iter_233_1) == "table" then
				arg_233_0[iter_233_0].percent = var_0_86(iter_233_1.percent, 0, 100, 0)
				arg_233_0[iter_233_0].enabled = var_0_87(iter_233_1.enabled)
			end
		end
	end

	var_232_4(helperConfig.friendhealing, arg_232_0.friendhealing)
	var_232_4(helperConfig.gransiohealing, arg_232_0.gransiohealing)

	if type(arg_232_0.training) == "table" then
		for iter_232_4, iter_232_5 in ipairs(arg_232_0.training) do
			if helperConfig.training[iter_232_4] and type(iter_232_5) == "table" then
				helperConfig.training[iter_232_4].id = tonumber(iter_232_5.id) or 0
				helperConfig.training[iter_232_4].percent = var_0_86(iter_232_5.percent, 0, 100, 0)
				helperConfig.training[iter_232_4].enabled = var_0_87(iter_232_5.enabled)
			end
		end
	end

	if type(arg_232_0.haste) == "table" then
		for iter_232_6, iter_232_7 in ipairs(arg_232_0.haste) do
			if helperConfig.haste[iter_232_6] and type(iter_232_7) == "table" then
				helperConfig.haste[iter_232_6].id = tonumber(iter_232_7.id) or 0
				helperConfig.haste[iter_232_6].enabled = var_0_87(iter_232_7.enabled)
				helperConfig.haste[iter_232_6].safecast = var_0_87(iter_232_7.safecast)
			end
		end
	end
end

function openImportShooterCodeWindow()
	if var_0_9 then
		var_0_9:destroy()

		var_0_9 = nil
	end

	hide()

	local var_234_0 = g_ui.createWidget("ImportPresetWindow", g_ui.getRootWidget())

	var_0_9 = var_234_0

	var_234_0:raise()
	var_234_0:focus()

	local var_234_1 = var_234_0:recursiveGetChildById("presetName")
	local var_234_2 = var_234_0:recursiveGetChildById("presetCode")
	local var_234_3 = var_234_0:recursiveGetChildById("pasteButton")
	local var_234_4 = var_234_0:recursiveGetChildById("vocWarning")
	local var_234_5 = var_234_0:recursiveGetChildById("importCombat")
	local var_234_6 = var_234_0:recursiveGetChildById("importGlobals")
	local var_234_7 = false

	var_234_1:focus()

	local function var_234_8()
		if not var_234_4 then
			return
		end

		local var_235_0 = var_0_96(var_234_2:getText())
		local var_235_1 = g_game.getLocalPlayer()
		local var_235_2 = var_235_1 and translateVocation(var_235_1:getVocation()) or 0
		local var_235_3 = (var_235_0 ~= nil and (tonumber(var_235_0.voc) or 0) ~= 0 and tonumber(var_235_0.voc) ~= var_235_2) == true

		var_234_4:setVisible(var_235_3)

		if var_235_3 then
			var_234_4:setText("Note: this code was made for a different vocation.\nSpells you can't use will be skipped.")

			if not var_234_7 then
				var_234_7 = true

				var_234_0:setHeight(var_234_0:getHeight() + 53)
			end
		elseif var_234_7 then
			var_234_7 = false

			var_234_0:setHeight(var_234_0:getHeight() - 53)
		end
	end

	var_234_2.onTextChange = var_234_8

	if var_234_3 then
		function var_234_3.onClick()
			var_234_2:setText(g_window.getClipboardText())
			var_234_8()
		end
	end

	function var_234_0.onDestroy()
		if var_0_9 == var_234_0 then
			var_0_9 = nil
		end

		if g_game.isOnline() then
			show()
		end
	end

	local function var_234_9()
		if var_234_0 and not var_234_0:isDestroyed() then
			var_234_0:destroy()
		end
	end

	var_234_0:recursiveGetChildById("cancelButton").onClick = var_234_9
	var_234_0:recursiveGetChildById("confirmButton").onClick = function()
		local var_239_0 = var_234_1:getText()

		if var_0_71(var_239_0) then
			flashShareStatus("Import failed: invalid or duplicate preset name", true)

			return
		end

		local var_239_1, var_239_2 = var_0_96(var_234_2:getText())

		if not var_239_1 then
			flashShareStatus("Import failed: " .. (var_239_2 or "invalid code"), true)

			return
		end

		local var_239_3 = {}

		if var_234_5 and var_234_5:isChecked() then
			local var_239_4, var_239_5 = var_0_97(var_239_1)

			helperConfig.shooterProfiles[var_239_0] = var_239_4

			local var_239_6 = presetsPanel:recursiveGetChildById("presets")

			if var_239_6 then
				var_239_6:addOption(var_239_0)
				var_239_6:setCurrentOption(var_239_0)
			else
				helperConfig.selectedShooterProfile = var_239_0

				loadShooterProfileByName(var_239_0)
			end

			var_239_3[#var_239_3 + 1] = "preset '" .. var_239_0 .. "'" .. (var_239_5 > 0 and " (" .. var_239_5 .. " spell(s) skipped)" or "")
		end

		if var_234_6 and var_234_6:isChecked() then
			var_0_98(var_239_1)
			onLoadHelperData()

			var_239_3[#var_239_3 + 1] = "potions/healing"
		end

		saveSettings()
		var_234_9()

		if #var_239_3 > 0 then
			flashShareStatus("Imported!")
		else
			flashShareStatus("Nothing selected", true)
		end
	end
end

function saveSettings()
	if not g_game.getLocalPlayer() then
		return
	end

	if not LoadedPlayer:isLoaded() then
		return
	end

	local var_240_0 = "/characterdata/" .. LoadedPlayer:getId() .. "/helper.json"
	local var_240_1, var_240_2 = pcall(function()
		return json.encode(helperConfig, 2)
	end)

	if not var_240_1 then
		return onError("Error while saving helper profile settings. Data won't be saved. Details: " .. var_240_2)
	end

	if var_240_2:len() > 104857600 then
		return onError("Something went wrong, file is above 100MB, won't be saved")
	end

	-- writeFileContents nao cria diretorio; mesmo cuidado do game_analyser
	pcall(function()
		g_resources.makeDir("/characterdata")
	end)
	pcall(function()
		g_resources.makeDir("/characterdata/" .. LoadedPlayer:getId())
	end)

	g_resources.writeFileContents(var_240_0, var_240_2)
end

function isValidTrainingSpell(arg_242_0)
	if arg_242_0 == 0 then
		return true
	end

	if not Spells.getSpellByClientId(arg_242_0) then
		return false
	end

	local var_242_0 = translateVocation(var_0_0:getVocation())
	local var_242_1 = modules.gamelib.SpellInfo.Default

	for iter_242_0, iter_242_1 in pairs(var_242_1) do
		if iter_242_1.id == arg_242_0 then
			local var_242_2 = Spells.getGroupIds(iter_242_1)
			local var_242_3 = table.contains(var_242_2, 3) or table.contains(var_242_2, 2)
			local var_242_4 = not var_0_66[iter_242_1.id]
			local var_242_5 = table.contains(iter_242_1.vocations, var_242_0)
			local var_242_6 = not table.contains(var_0_68[var_242_0], iter_242_1.id)

			return var_242_3 and var_242_4 and var_242_5 and var_242_6
		end
	end

	return false
end

function loadSettings()
	local var_243_0 = LoadedPlayer:getId()
	local var_243_1 = "/characterdata/" .. var_243_0 .. "/helper.json"

	helperConfig = {
		currentLockedTargetId = 0,
		autoTargetEnabled = false,
		magicShooterOnHold = false,
		magicShooterHotkeyPriority = false,
		magicShooterStrictOrder = false,
		magicShooterEnabled = false,
		autoChangeGold = false,
		autoReconnect = false,
		autoEatFood = false,
		helperEnabled = true,
		selectedShooterProfile = "Default",
		spells = {
			{
				percent = 80,
				id = 0
			},
			{
				percent = 80,
				id = 0
			},
			{
				percent = 80,
				id = 0
			}
		},
		potions = {
			{
				percent = 50,
				priority = 0,
				id = 0
			},
			{
				percent = 50,
				priority = 0,
				id = 0
			},
			{
				percent = 50,
				priority = 0,
				id = 0
			}
		},
		training = {
			{
				enabled = false,
				percent = 0,
				id = 0
			}
		},
		haste = {
			{
				enabled = false,
				safecast = false,
				id = 0
			}
		},
		friendhealing = {
			{
				enabled = false,
				name = "",
				percent = 0
			},
			{
				enabled = false,
				name = "",
				percent = 0
			}
		},
		gransiohealing = {
			{
				enabled = false,
				name = "",
				percent = 0
			},
			{
				enabled = false,
				name = "",
				percent = 0
			}
		},
		shooterProfiles = {
			Default = var_0_24(var_0_29)
		},
		autoTargetMode = var_0_23.F
	}

	if g_resources.fileExists(var_243_1) then
		local var_243_2, var_243_3 = pcall(function()
			return json.decode(g_resources.readFileContents(var_243_1))
		end)

		if not var_243_2 then
			return false
		end

		helperConfig = var_243_3

		if not var_243_3.spells then
			helperConfig.spells = {
				{
					percent = 80,
					id = 0
				},
				{
					percent = 80,
					id = 0
				},
				{
					percent = 80,
					id = 0
				}
			}
		end

		if #helperConfig.spells < 3 then
			table.insert(helperConfig.spells, {
				percent = 0,
				id = 0
			})
		end

		for iter_243_0, iter_243_1 in pairs(helperConfig.spells) do
			if iter_243_1.percent == 0 then
				iter_243_1.percent = 80
			end
		end

		if not var_243_3.potions then
			helperConfig.potions = {
				{
					percent = 50,
					priority = 0,
					id = 0
				},
				{
					percent = 50,
					priority = 0,
					id = 0
				},
				{
					percent = 50,
					priority = 0,
					id = 0
				}
			}
		end

		for iter_243_2, iter_243_3 in pairs(helperConfig.potions) do
			if iter_243_3.percent == 0 then
				iter_243_3.percent = 50
			end

			if not iter_243_3.priority then
				iter_243_3.priority = 0
			end
		end

		if not var_243_3.training then
			helperConfig.training = {
				{
					enabled = false,
					percent = 0,
					id = 0
				}
			}
		else
			for iter_243_4, iter_243_5 in ipairs(helperConfig.training) do
				if not isValidTrainingSpell(iter_243_5.id) then
					iter_243_5.id = 0
					iter_243_5.percent = 0
					iter_243_5.enabled = false
				end
			end
		end

		if not var_243_3.haste then
			helperConfig.haste = {
				{
					enabled = false,
					safecast = false,
					id = 0
				}
			}
		end

		if not var_243_3.friendhealing then
			helperConfig.friendhealing = {
				{
					enabled = false,
					name = "",
					percent = 0
				},
				{
					enabled = false,
					name = "",
					percent = 0
				}
			}
		end

		if not var_243_3.gransiohealing then
			helperConfig.gransiohealing = {
				{
					enabled = false,
					name = "",
					percent = 0
				},
				{
					enabled = false,
					name = "",
					percent = 0
				}
			}
		end

		if not var_243_3.shooterProfiles then
			var_243_3.selectedShooterProfile = "Default"
			var_243_3.shooterProfiles = {
				Default = var_0_29
			}
		end

		for iter_243_6, iter_243_7 in pairs(helperConfig.shooterProfiles) do
			if not iter_243_7.autoTargetMode then
				iter_243_7.autoTargetMode = var_0_23.F
			end

			if iter_243_7.spells then
				for iter_243_8, iter_243_9 in pairs(iter_243_7.spells) do
					if not iter_243_9.castMode then
						iter_243_9.castMode = 0
					end
				end
			end

			if iter_243_7.runes then
				for iter_243_10, iter_243_11 in pairs(iter_243_7.runes) do
					if not iter_243_11.castMode then
						iter_243_11.castMode = 0
					end
				end
			end
		end

		if not var_243_3.magicShooterStrictOrder then
			helperConfig.magicShooterStrictOrder = false
		end

		if not var_243_3.autoEatFood then
			helperConfig.autoEatFood = false
		end

		if not var_243_3.autoReconnect then
			helperConfig.autoReconnect = false
		end

		if not var_243_3.autoChangeGold then
			helperConfig.autoChangeGold = false
		end

		if not var_243_3.magicShooterEnabled then
			helperConfig.magicShooterEnabled = false
		end

		if not var_243_3.magicShooterOnHold then
			helperConfig.magicShooterOnHold = false
		end

		if not var_243_3.autoTargetEnabled then
			helperConfig.autoTargetEnabled = false
		end

		if not var_243_3.autoTargetMode then
			helperConfig.autoTargetMode = var_0_23.F
		end

		if not var_243_3.currentLockedTargetId then
			helperConfig.currentLockedTargetId = 0
		end

		-- estado do liga/desliga do Helper; perfil antigo (sem o campo) nasce ligado,
		-- que e como o modulo se comportava antes de guardar isso
		if var_243_3.helperEnabled == nil then
			helperConfig.helperEnabled = true
		end

		return true
	end
end

function checkExerciseEvent()
	local var_245_0 = var_0_2:recursiveGetChildById("autoTrainingCheck")

	if not var_245_0:isChecked() then
		return
	end

	local var_245_1 = var_0_2:recursiveGetChildById("autoTrainingItem").potionItem

	if not var_245_1 or var_245_1:getItemId() == 0 then
		return var_245_0:setChecked(false)
	end

	local var_245_2 = var_245_1:getItemId()

	if var_245_2 == 0 then
		return var_245_0:setChecked(false)
	end

	if var_0_0:getInventoryCount(var_245_2, 0) == 0 then
		return var_245_0:setChecked(false)
	end

	local var_245_3 = getExerciseDummy()

	if not var_245_3 then
		helperStatusMessage("No exercise dummy found.")
		var_245_0:setChecked(false)

		return
	end

	g_game.doThing(false)
	g_game.useInventoryItemWith(var_245_2, var_245_3)
	g_game.doThing(true)
end

function getExerciseDummy()
	local var_246_0 = var_0_0:getPosition()
	local var_246_1 = {}

	for iter_246_0, iter_246_1 in pairs(var_0_56) do
		local var_246_2 = g_map.findItemsById(iter_246_1, 5)

		if var_246_2 then
			for iter_246_2, iter_246_3 in pairs(var_246_2) do
				if iter_246_2.z == var_246_0.z then
					var_246_1[#var_246_1 + 1] = {
						position = iter_246_2,
						item = iter_246_3
					}
				end
			end
		end
	end

	table.sort(var_246_1, function(arg_247_0, arg_247_1)
		return var_0_40(var_246_0, arg_247_0.position) < var_0_40(var_246_0, arg_247_1.position)
	end)

	for iter_246_4, iter_246_5 in pairs(var_246_1) do
		if g_map.isSightClear(iter_246_5.position, var_246_0) then
			return iter_246_5.item
		end
	end

	return nil
end

var_0_34.checkExerciseEvent.action = checkExerciseEvent

function assignExerciseEvent(arg_248_0)
	g_mouse.updateGrabber(var_0_3, "target")
	var_0_3:grabMouse()
	var_0_4:hide()
	g_mouse.pushCursor("target")

	function var_0_3.onMouseRelease(arg_249_0, arg_249_1, arg_249_2)
		onAssignExercise(arg_249_0, arg_249_1, arg_249_2, arg_248_0)
	end
end

function onAssignExercise(arg_250_0, arg_250_1, arg_250_2, arg_250_3)
	g_mouse.updateGrabber(var_0_3, "target")
	var_0_3:ungrabMouse()
	g_mouse.popCursor("target")

	var_0_3.onMouseRelease = nil

	var_0_4:show()

	local var_250_0 = g_ui.getRootWidget()

	if not var_250_0 then
		return true
	end

	local var_250_1 = var_250_0:recursiveGetChildByPos(arg_250_1, false)

	if not var_250_1 then
		return true
	end

	local var_250_2 = 0

	if var_250_1:getClassName() == "UIItem" and not var_250_1:isVirtual() then
		local var_250_3 = var_250_1:getItem()

		if var_250_3 then
			var_250_2 = var_250_3:getId()
		end
	end

	if table.find(var_0_57, var_250_2) then
		arg_250_3:setImageSource("/images/ui/item")

		if not arg_250_3:getChildById("potionItem") then
			local var_250_4 = g_ui.createWidget("PotionItem", arg_250_3)

			if var_250_4 then
				var_250_4:setId("potionItem")
			end
		end

		local var_250_5 = arg_250_3:getChildById("potionItem")

		if var_250_5 then
			var_250_5:setItemId(var_250_2)
		end
	else
		modules.game_textmessage.displayFailureMessage(tr("Invalid exercise!"))
	end
end

function onCheckPotionPriority(arg_251_0)
	local var_251_0 = tonumber(arg_251_0:getId():match("%d+"))

	if helperConfig.potions[var_251_0 + 1].priority == 0 then
		return true
	end

	if arg_251_0:getActionId() == 1 then
		arg_251_0:setActionId(2)
		arg_251_0:setImageSource("/images/skin/show-gui-help-blue")
		arg_251_0:setTooltip("This potion is healing mana...")

		helperConfig.potions[var_251_0 + 1].priority = 2
	else
		arg_251_0:setActionId(1)
		arg_251_0:setImageSource("/images/skin/show-gui-help-red")
		arg_251_0:setTooltip("This potion is healing health...")

		helperConfig.potions[var_251_0 + 1].priority = 1
	end
end

function botStatus()
	local var_252_0 = var_0_4.contentPanel:recursiveGetChildById("helperStatus")
	local var_252_1 = var_0_4.contentPanel:recursiveGetChildById("helperStatusLabel")
	local var_252_2 = var_0_5:recursiveGetChildById("helperStatus")

	var_0_16 = not var_0_16

	if var_0_16 then
		var_252_0:setImageSource("/images/store/icon-yes")
		var_252_1:setText("Enabled")
		var_252_2:setText("Active")
		var_252_2:setColor("#44ad25")
		var_252_0:setTooltip(" - Helper Status: Enabled\n\nYou can Enable or Disable the helper using\nthe default hotkey (Pause Break).\n\nAlso you can change the hotkey on settings.")
		modules.game_textmessage.displayFailureMessage(tr("Helper Status: Enabled"))
	else
		var_252_0:setImageSource("/images/store/icon-no")
		var_252_2:setText("Inactive")
		var_252_1:setText("Disabled")
		var_252_2:setColor("#D33C3C")
		var_252_0:setTooltip(" - Helper Status: Disabled\n\nYou can Enable or Disable the helper using\nthe default hotkey (Pause Break).\n\nAlso you can change the hotkey on settings.")
		modules.game_textmessage.displayFailureMessage(tr("Helper Status: Disabled"))
	end

	-- guarda o estado no perfil do personagem: aqui o logout fecha o client (modo
	-- launcher), entao sem isso o init do modulo religa o Helper a cada login
	if helperConfig then
		helperConfig.helperEnabled = var_0_16

		saveSettings()
	end

	if not var_0_5.clickHandlersSetup then
		if var_252_2 then
			function var_252_2.onClick()
				botStatus()
			end

			var_252_2:setTooltip("Click to toggle Helper status")
		end

		local var_252_3 = var_0_5:recursiveGetChildById("shooterStatus")

		if var_252_3 then
			function var_252_3.onClick()
				local var_254_0 = shooterPanel:recursiveGetChildById("enableMagicShooter")

				if var_254_0 then
					var_254_0:setChecked(not var_254_0:isChecked())
					toggleMagicShooter(var_254_0)
				end
			end

			var_252_3:setTooltip("Click to toggle RTCaster")
		end

		local var_252_4 = var_0_5:recursiveGetChildById("targetStatus")

		if var_252_4 then
			function var_252_4.onClick()
				local var_255_0 = shooterPanel:recursiveGetChildById("enableAutoTarget")

				if var_255_0 then
					var_255_0:setChecked(not var_255_0:isChecked())
					toggleAutoTarget(var_255_0)
				end
			end

			var_252_4:setTooltip("Click to toggle Auto Target")
		end

		local var_252_5 = var_0_5:recursiveGetChildById("currentPresetName")

		if var_252_5 then
			function var_252_5.onClick()
				toggleShooterPreset()
			end

			var_252_5:setTooltip("Click to cycle through shooter presets")
		end

		var_0_5.clickHandlersSetup = true
	end

	local var_252_6 = var_0_5:recursiveGetChildById("shooterStatus")

	if var_252_6 then
		var_252_6:setText(helperConfig.magicShooterEnabled and "Active" or "Inactive")
		var_252_6:setColor(helperConfig.magicShooterEnabled and "#44ad25" or "#D33C3C")
	end

	local var_252_7 = var_0_5:recursiveGetChildById("targetStatus")

	if var_252_7 then
		var_252_7:setText(helperConfig.autoTargetEnabled and "Active" or "Inactive")
		var_252_7:setColor(helperConfig.autoTargetEnabled and "#44ad25" or "#D33C3C")
	end

	local var_252_8 = var_0_5:recursiveGetChildById("currentPresetName")

	if var_252_8 then
		var_252_8:setText(helperConfig.selectedShooterProfile)
		var_252_8:setTooltip("Click to cycle through shooter presets")
	end
end

function toggleNextWindow()
	local var_257_0 = {
		"healingMenu",
		"shooterMenu"
	}
	local var_257_1

	for iter_257_0, iter_257_1 in ipairs(var_257_0) do
		if iter_257_1 == menuId then
			var_257_1 = iter_257_0

			break
		end
	end

	var_257_1 = var_257_1 or 1
	menuId = var_257_0[var_257_1 == #var_257_0 and 1 or var_257_1 + 1]

	loadMenu(menuId)
end

function manageHotkeys(arg_258_0)
	var_0_4:hide()

	local var_258_0 = g_ui.createWidget("ActionAssignWindow", rootWidget)

	var_258_0:setText("Enable/Disable State")
	var_258_0:grabKeyboard()

	local var_258_1 = ""
	local var_258_2 = Options.isChatOnEnabled
	local var_258_3 = KeyBind:getKeyBind("Helper", arg_258_0)

	if var_258_3 then
		var_258_1 = var_258_3:getFirstKey()
	end

	var_258_0.display:setText(var_258_1)
	var_258_0.desc:setText("Assign or edit a hotkey to manage Target/Shooter state.")
	var_258_0:setHeight(190)
	g_client.setInputLockWidget(var_258_0)

	function var_258_0.onKeyDown(arg_259_0, arg_259_1, arg_259_2, arg_259_3)
		local var_259_0 = determineKeyComboDesc(arg_259_1, arg_259_2, arg_259_3)
		local var_259_1 = {
			"Shift",
			"Ctrl",
			"Alt"
		}

		if table.contains(var_259_1, var_259_0) then
			arg_259_0.display:setText("")
			arg_259_0.warning:setVisible(false)
			arg_259_0.buttonOk:setEnabled(true)

			return true
		end

		arg_259_0.display:setText(var_259_0)
		arg_259_0.warning:setVisible(false)
		arg_259_0.buttonOk:setEnabled(true)

		if KeyBinds:hotkeyIsUsed(var_259_0) or modules.game_actionbar.isHotkeyUsed(var_259_0, false) or modules.game_actionbar.isHotkeyUsed(var_259_0, true) then
			arg_259_0.warning:setVisible(true)
			arg_259_0.warning:setText("This hotkey is already in use and will be overwritten.")
		end

		if table.contains(blockedKeys, var_259_0) then
			arg_259_0.warning:setVisible(true)
			arg_259_0.warning:setText("This hotkey is already in use and cannot be overwritten.")
			arg_259_0.buttonOk:setEnabled(false)
		end

		return true
	end

	function var_258_0.buttonOk.onClick()
		local var_260_0 = tostring(var_258_0.display:getText())

		if #var_260_0 == 0 then
			if var_258_3 then
				Options.removeActionHotkey(var_258_2 and "chatOn" or "chatOff", var_258_3.jsonName, false)
				KeyBinds:setupAndReset(Options.currentHotkeySetName, var_258_2 and "chatOn" or "chatOff")
			end

			g_client.setInputLockWidget(nil)
			var_258_0:destroy()

			return true
		end

		if KeyBinds:hotkeyIsUsed(var_260_0) and var_260_0 ~= "" then
			local var_260_1 = KeyBind:getKeyBindByHotkey(var_260_0)

			if var_260_1 then
				g_keyboard.unbindKeyDown(var_260_0, nil)
				Options.removeActionHotkey(var_258_2 and "chatOn" or "chatOff", var_260_1.jsonName)
			end
		end

		if modules.game_actionbar.isHotkeyUsedByChat(var_260_0, var_258_2 and "chatOn" or "chatOff") then
			local var_260_2 = modules.game_actionbar.getUsedHotkeyButton(var_260_0)

			if var_260_2 then
				Options.removeHotkey(var_260_2:getId())
				g_keyboard.unbindKeyPress(var_260_0, nil, m_interface.getRootPanel())
				g_keyboard.unbindKeyDown(var_260_0, nil, m_interface.getRootPanel())

				var_260_2.cache.hotkey = nil

				modules.game_actionbar.updateButton(var_260_2)
			end
		end

		m_settings.CustomHotkeys.checkAndRemoveUsedHotkey(var_260_0, var_258_2)

		if var_258_3 then
			Options.updateGeneralHotkey(var_258_2 and "chatOn" or "chatOff", var_258_3.jsonName, var_260_0)
			KeyBinds:setupAndReset(Options.currentHotkeySetName, var_258_2 and "chatOn" or "chatOff")
			var_258_3:setFirstKey(var_260_0)

			var_258_3.firstKey = var_260_0
		end

		var_258_0:destroy()
		g_client.setInputLockWidget(nil)
	end

	function var_258_0.buttonClear.onClick()
		if var_258_3 then
			Options.removeActionHotkey(var_258_2 and "chatOn" or "chatOff", var_258_3.jsonName, false)
			KeyBinds:setupAndReset(Options.currentHotkeySetName, var_258_2 and "chatOn" or "chatOff")
		end

		var_258_0:destroy()
		g_client.setInputLockWidget(nil)
	end

	function var_258_0.onDestroy(arg_262_0)
		var_0_4:show(true)
	end
end

function onDropSpell(arg_263_0, arg_263_1)
	local var_263_0 = Spells.getSpellDataByWords(arg_263_1)

	if not var_263_0 then
		return
	end

	local var_263_1 = string.match(arg_263_0:getId(), "^spellButton%d*")
	local var_263_2 = string.match(arg_263_0:getId(), "^spellTrainingButton")
	local var_263_3 = string.match(arg_263_0:getId(), "^hasteButton")
	local var_263_4 = string.match(arg_263_0:getId(), "^attackSpellButton%d*")
	local var_263_5 = getShooterProfile()

	if var_263_1 then
		onSetupDropSpell(arg_263_0, var_263_0, {
			2
		}, helperConfig.spells)
	elseif var_263_2 or var_263_3 then
		onSetupDropSupport(arg_263_0, var_263_0, var_263_3)
	elseif var_263_4 then
		onSetupDropSpell(arg_263_0, var_263_0, {
			1,
			4,
			8
		}, var_263_5.spells)
	end
end

function onSetupDropSpell(arg_264_0, arg_264_1, arg_264_2, arg_264_3)
	local var_264_0 = Spells.getGroupIds(arg_264_1)

	local function var_264_1(arg_265_0, arg_265_1)
		for iter_265_0, iter_265_1 in ipairs(arg_265_1) do
			if table.contains(arg_265_0, iter_265_1) then
				return true
			end
		end

		return false
	end

	local var_264_2 = arg_264_1.clientId
	local var_264_3 = translateVocation(var_0_0:getVocation())
	local var_264_4 = getShooterProfile()

	if var_264_1(var_264_0, arg_264_2) and table.contains(arg_264_1.vocations, var_264_3) and not var_0_65[var_264_2] then
		local var_264_5 = SpelllistSettings.Default.iconsFolder
		local var_264_6 = Spells.getImageClipNormal(var_264_2, "Default")
		local var_264_7 = Spells.getSpellByClientId(tonumber(var_264_2))

		arg_264_0:setImageSource(var_264_5)
		arg_264_0:setImageClip(var_264_6)
		arg_264_0:setBorderColorTop("#1b1b1b")
		arg_264_0:setBorderColorLeft("#1b1b1b")
		arg_264_0:setBorderColorRight("#757575")
		arg_264_0:setBorderColorBottom("#757575")
		arg_264_0:setBorderWidth(1)
		arg_264_0:setSpellPreviewTooltipById(tonumber(arg_264_1.id), "Spell: " .. arg_264_1.name .. "\nWords: " .. arg_264_1.words)

		local var_264_8 = tonumber(arg_264_0:getId():match("%d+"))

		if arg_264_0:getId():find("attackSpellButton") then
			var_264_4.spells[var_264_8 + 1].id = tonumber(arg_264_1.id)
		else
			arg_264_3[var_264_8 + 1].id = tonumber(arg_264_1.id)
		end

		resetMagicShooterRotation()

		if arg_264_0:getId():find("attackSpellButton") and var_264_7 then
			local var_264_9 = shooterPanel:recursiveGetChildById("countMinCreature" .. var_264_8)
			local var_264_10 = shooterPanel:recursiveGetChildById("conditionSetting" .. var_264_8)
			local var_264_11 = shooterPanel:recursiveGetChildById("selfCast" .. var_264_8)

			if var_264_11 then
				var_264_11:destroy()
			end

			if not table.contains(var_0_58, var_264_7.id) and var_264_10 then
				var_264_10:setTooltip(tr("Cast if have +1 creatures"))
			end

			if (var_264_7.range > 0 or not var_264_7.area) and not table.contains(var_0_58, var_264_7.id) then
				var_264_4.spells[var_264_8 + 1].creatures = 1

				var_264_9:setCurrentOption("1+")
				var_264_9:disable()

				if var_264_10 then
					var_264_10:setChecked(var_264_4.spells[var_264_8 + 1].forceCast)
					var_264_10:setVisible(true)
				end
			else
				var_264_9:enable()

				if var_264_10 then
					var_264_10:setChecked(false)
					var_264_10:setVisible(false)

					var_264_4.spells[var_264_8 + 1].forceCast = false
				end
			end

			setupCastModeBadge(var_264_8, var_264_7)
			setupRepeatBadge(var_264_8, var_264_7)
			setupCycleBadge(var_264_8, var_264_7)
		end
	end
end

function onSetupDropSupport(arg_266_0, arg_266_1, arg_266_2)
	local var_266_0 = translateVocation(var_0_0:getVocation())

	if arg_266_2 and not table.contains(var_0_68[var_266_0], arg_266_1.id) then
		return
	end

	if not arg_266_2 and not table.contains(Spells.getGroupIds(arg_266_1), 3) and not table.contains(Spells.getGroupIds(arg_266_1), 2) then
		return
	end

	if not arg_266_2 and table.contains(var_0_68[var_266_0], arg_266_1.id) then
		return
	end

	local var_266_1 = arg_266_1.clientId

	if table.contains(arg_266_1.vocations, var_266_0) and not var_0_66[arg_266_1.id] then
		local var_266_2 = SpelllistSettings.Default.iconsFolder
		local var_266_3 = Spells.getImageClipNormal(var_266_1, "Default")

		arg_266_0:setImageSource(var_266_2)
		arg_266_0:setImageClip(var_266_3)
		arg_266_0:setBorderColorTop("#1b1b1b")
		arg_266_0:setBorderColorLeft("#1b1b1b")
		arg_266_0:setBorderColorRight("#757575")
		arg_266_0:setBorderColorBottom("#757575")
		arg_266_0:setBorderWidth(1)
		arg_266_0:setSpellPreviewTooltipById(tonumber(arg_266_1.id), "Spell: " .. arg_266_1.name .. "\nWords: " .. arg_266_1.words)

		local var_266_4 = tonumber(arg_266_0:getId():match("%d+"))

		if arg_266_2 then
			helperConfig.haste[1].id = tonumber(arg_266_1.id)
		else
			helperConfig.training[1].id = tonumber(arg_266_1.id)

			if helperConfig.training[1].percent == 0 then
				helperConfig.training[1].percent = 100

				updateTrainingPercent("spellTrainingButton0", helperConfig.training[1].percent)
			end
		end
	end
end

function onSearchTextChange(arg_267_0)
	local var_267_0 = window:recursiveGetChildById("spellList")

	for iter_267_0, iter_267_1 in pairs(var_267_0:getChildren()) do
		if iter_267_1:getText():lower():find(arg_267_0:lower()) or arg_267_0 == "" or #arg_267_0 < 3 then
			iter_267_1:setVisible(true)
		else
			iter_267_1:setVisible(false)
		end
	end

	updateSpellListScrollBar(window)
end

function onClearSearchText()
	window:recursiveGetChildById("searchText"):setText("")
end

function toggleHelperTracker()
	if var_0_5:isVisible() then
		var_0_5:close()
		var_0_5:setParent(nil)
	else
		var_0_5:open()

		if m_interface.addToPanels(var_0_5) then
			var_0_5:getParent():moveChildToIndex(var_0_5, #var_0_5:getParent():getChildren())
		end
	end
end

function showTerms()
	if helperConfig.terms then
		show()
	else
		createHelperRules()
		var_0_6:show()
		var_0_6:focus()
	end
end

function closeTerms()
	var_0_6:hide()
end

function createHelperRules()
	local var_272_0 = var_0_6:recursiveGetChildById("rules")

	if var_272_0 then
		var_272_0:destroyChildren()

		local var_272_1 = "\n           Extended Terms of Conditions for Helper Services\n\n" .. " These Terms of Service establish the conditions under which D FATO GAMES LTDA provides 'Helper' and 'Additional Services' for the online RPG game 'RubinOT.' This document complements the 'RubinOT Service Agreement,' which all users must accept when creating an account.\n\n" .. "2 - Cheating\n\n" .. "2.H - Automations in RTC.\n If the player is using the RTC client and the RTCaster function to attack monsters and/or cast spells is active, they will undergo a standard check by our team. If the player absence is confirmed, a ban will be applied to the player and their account."
		local var_272_2 = g_ui.createWidget("UILabel", var_272_0)

		var_272_2:setText(var_272_1)
		var_272_2:setColor("#c0c0c0")
		var_272_2:setFont("Verdana Bold-11px")
		var_272_2:setTextWrap(true)
		var_272_2:setTextAutoResize(true)
		var_272_2:setMarginRight(10)
		var_272_2:setMarginLeft(10)
		var_272_2:setBackgroundColor("#414141")
	end
end

function onHelperTermCondition(arg_273_0, arg_273_1)
	var_0_6:recursiveGetChildById("next"):setEnabled(arg_273_1)
end

function onHelperTermConditionNext()
	var_0_6:hide()
	show()

	helperConfig.terms = true
end

function hasAcceptedTerms()
	return helperConfig.terms
end

function move(arg_276_0, arg_276_1, arg_276_2, arg_276_3, arg_276_4)
	var_0_5:setParent(arg_276_0)
	var_0_5:open()
	var_0_5:setHeight(arg_276_1)

	if arg_276_3 then
		var_0_5:minimize()
	end

	if arg_276_4 then
		var_0_5:lock(true)
	end

	return var_0_5
end
