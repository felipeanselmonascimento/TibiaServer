if not Charm then
	Charm = {}
	Charm.__index = Charm
	Charm.resetPrice = 0
	Charm.data = {}
	Charm.emptySlots = 0
	Charm.selectedCharm = -1
	Charm.monsters = {}
	Charm.selectedType = "majorMenu"
	Charm.raceId = 0
	Charm.listConfig = {
		min = 0,
		visibleLabel = 3,
		labelSize = 36,
		maxFitItems = 0,
		max = 0,
		labels = {}
	}
end

local var_0_0 = Charm

function Charm.reset(arg_1_0)
	arg_1_0.resetPrice = 0
	arg_1_0.data = {}
	arg_1_0.emptySlots = 0
	arg_1_0.selectedCharm = -1
	arg_1_0.monsters = {}
	arg_1_0.raceId = 0
	arg_1_0.selectedType = "majorMenu"
end

local var_0_1 = {
	[1] = "You can assign %d more Charms",
	[2] = "You can assing %d more Charms to creatures.\nBuy a \"Charm Expansion\" to assing your unlocked Charms to\ncreatures nearly unlimitedly and to get 25%% discount whenever\nyou are removing a Charm."
}
local var_0_2 = {
	[0] = "Do you want to unlock the Charm %s? This will cost you %d %s?",
	"Do you want to upgrade the Charm %s? This will cost you %d %s?"
}
local var_0_3 = {
	[0] = {
		name = "Wound",
		description = "Your attacks have a %d%% chance to deal physical damage equal to 5%% of the target's initial hit  points.",
		id = 0,
		prices = {
			[0] = 240,
			360,
			1200
		},
		bonuses = {
			[0] = 5,
			10,
			11
		}
	},
	{
		name = "Enflame",
		description = "Your attacks have a %d%% chance to deal fire damage equal to 5%% of the target's initial hit  points.",
		id = 1,
		prices = {
			[0] = 400,
			600,
			2000
		},
		bonuses = {
			[0] = 5,
			10,
			11
		}
	},
	{
		name = "Poison",
		description = "Your attacks have a %d%% chance to deal earth damage equal to 5%% of the target's initial hit  points.",
		id = 2,
		prices = {
			[0] = 240,
			360,
			1200
		},
		bonuses = {
			[0] = 5,
			10,
			11
		}
	},
	{
		name = "Freeze",
		description = "Your attacks have a %d%% chance to deal ice damage equal to 5%% of the target's initial hit  points.",
		id = 3,
		prices = {
			[0] = 320,
			480,
			1600
		},
		bonuses = {
			[0] = 5,
			10,
			11
		}
	},
	{
		name = "Zap",
		description = "Your attacks have a %d%% chance to deal energy damage equal to 5%% of the target's initial hit  points.",
		id = 4,
		prices = {
			[0] = 320,
			480,
			1600
		},
		bonuses = {
			[0] = 5,
			10,
			11
		}
	},
	{
		name = "Curse",
		description = "Your attacks have a %d%% chance to deal death damage equal to 5%% of the target's initial hit  points.",
		id = 5,
		prices = {
			[0] = 360,
			540,
			1800
		},
		bonuses = {
			[0] = 5,
			10,
			11
		}
	},
	[7] = {
		name = "Parry",
		description = "Each time you take damage, you have a %d%% chance to reflect it back to the aggressor.",
		id = 7,
		prices = {
			[0] = 400,
			600,
			2000
		},
		bonuses = {
			[0] = 5,
			10,
			11
		}
	},
	[8] = {
		name = "Dodge",
		description = "Grants a %d%% chance to dodge an attack.",
		id = 8,
		prices = {
			[0] = 240,
			360,
			1200
		},
		bonuses = {
			[0] = 5,
			10,
			11
		}
	},
	[15] = {
		name = "Low Blow",
		description = "Adds %d%% critical hit chance to attacks with critical hit weapons.",
		id = 15,
		prices = {
			[0] = 800,
			1200,
			4000
		},
		bonuses = {
			[0] = 4,
			8,
			9
		}
	},
	[16] = {
		name = "Divine Wrath",
		description = "Your attacks have a %d%% chance to deal holy damage equal to 5%% of the target's initial hit  points.",
		id = 16,
		prices = {
			[0] = 600,
			900,
			3000
		},
		bonuses = {
			[0] = 5,
			10,
			11
		}
	},
	[19] = {
		name = "Savage Blow",
		description = "Adds %d%% critical extra damage to attacks with critical hit weapons.",
		id = 19,
		prices = {
			[0] = 800,
			1200,
			4000
		},
		bonuses = {
			[0] = 20,
			40,
			44
		}
	},
	[22] = {
		name = "Carnage",
		description = "Killing a monster has %d%% chance to deal physical damage equal to 15%% of its maximum health to all monsters in small radius.",
		id = 22,
		prices = {
			[0] = 600,
			900,
			3000
		},
		bonuses = {
			[0] = 10,
			20,
			22
		}
	},
	[23] = {
		name = "Overpower",
		description = "Your attacks have a %d%% chance to deal damage equal to 5%% of your maximum health.",
		id = 23,
		prices = {
			[0] = 600,
			900,
			3000
		},
		bonuses = {
			[0] = 5,
			10,
			11
		}
	},
	[24] = {
		name = "Overflux",
		description = "Your attacks have a %d%% chance to deal damage equal to 2.5%% of your maximum mana.",
		id = 24,
		prices = {
			[0] = 600,
			900,
			3000
		},
		bonuses = {
			[0] = 5,
			10,
			11
		}
	}
}
local var_0_4 = {
	[6] = {
		name = "Cripple",
		description = "Your attacks have a %d%% chance to paralyse the target for 10 seconds.",
		id = 6,
		prices = {
			[0] = 100,
			150,
			225
		},
		bonuses = {
			[0] = 6,
			9,
			12
		}
	},
	[9] = {
		name = "Adrenaline Burst",
		description = "Each time you're hit you have a %d%% chance to trigger a burst of adrenaline, boosting your speed by 150%% for 10 seconds.",
		id = 9,
		prices = {
			[0] = 100,
			150,
			225
		},
		bonuses = {
			[0] = 6,
			9,
			12
		}
	},
	[10] = {
		name = "Numb",
		description = "After being attacked, you have a %d%% chance to paralyse the aggressor for 10 seconds.",
		id = 10,
		prices = {
			[0] = 100,
			150,
			225
		},
		bonuses = {
			[0] = 6,
			9,
			12
		}
	},
	[11] = {
		name = "Cleanse",
		description = "Each time you're hit, you have a %d%% chance to cleanse one random negative status effect and gain temporary immunity to it for 11 seconds",
		id = 11,
		prices = {
			[0] = 100,
			150,
			225
		},
		bonuses = {
			[0] = 6,
			9,
			12
		}
	},
	[12] = {
		name = "Bless",
		description = "Blesses you, reducing skill and experience loss by %d%% when killed by the chosen creature.",
		id = 12,
		prices = {
			[0] = 100,
			150,
			225
		},
		bonuses = {
			[0] = 6,
			9,
			12
		}
	},
	[13] = {
		name = "Scavenge",
		description = "Increases your chance of successfully skinning/ dusting a skinnable/ dustable creature by %d%%.",
		id = 13,
		prices = {
			[0] = 100,
			150,
			225
		},
		bonuses = {
			[0] = 60,
			90,
			120
		}
	},
	[14] = {
		name = "Gut",
		description = "Gutting the creature yiels %d%% more creature products.",
		id = 14,
		prices = {
			[0] = 100,
			150,
			225
		},
		bonuses = {
			[0] = 6,
			9,
			12
		}
	},
	[17] = {
		name = "Vampiric Embrace",
		description = "Increases your current life leech by %.1f%%.",
		id = 17,
		prices = {
			[0] = 100,
			150,
			225
		},
		bonuses = {
			[0] = 1.6,
			2.4,
			3.2
		}
	},
	[18] = {
		name = "Void's Call",
		description = "Increases your current mana leech by %.1f%%.",
		id = 18,
		prices = {
			[0] = 100,
			150,
			225
		},
		bonuses = {
			[0] = 0.8,
			1.2,
			1.6
		}
	},
	[20] = {
		name = "Fatal Hold",
		description = "Your attacks have a %d%% chance to prevent creatures from fleeing due to low health for 30 seconds.",
		id = 20,
		prices = {
			[0] = 100,
			150,
			225
		},
		bonuses = {
			[0] = 30,
			45,
			60
		}
	},
	[21] = {
		name = "Void Inversion",
		description = " %d%% chance to gain mana instead of losing it when taking mana drain damage.",
		id = 21,
		prices = {
			[0] = 100,
			150,
			225
		},
		bonuses = {
			[0] = 20,
			30,
			40
		}
	}
}

function Charm.setResetPanelVisibility(arg_2_0, arg_2_1)
	local var_2_0 = VisibleCyclopediaPanel:recursiveGetChildById("resetContent")

	var_2_0:getChildById("resetText"):setVisible(arg_2_1)
	var_2_0:getChildById("openStore"):setVisible(arg_2_1)
	var_2_0:getChildById("infoHover"):setVisible(arg_2_1)
end

function Charm.configureWidget(arg_3_0, arg_3_1, arg_3_2)
	local var_3_0 = g_ui.createWidget("CharmWidget", arg_3_2)

	var_3_0:setText(arg_3_1.name)
	var_3_0:setId(arg_3_1.id)
	var_3_0:recursiveGetChildById("charmImage"):setImageSource("/images/game/cyclopedia/monster-bonus-effects/monster-bonus-effects-" .. arg_3_1.id)
	var_3_0:recursiveGetChildById("charmImage"):setTooltip(string.todivide(arg_3_1.name .. ": " .. string.format(arg_3_1.description, arg_3_1.bonuses[math.max(0, arg_3_1.level - 1)]), 10))

	local var_3_1 = arg_3_1.creatureId

	if var_3_1 ~= 0 then
		local var_3_2 = g_things.getMonsterList()[var_3_1]

		var_3_0:recursiveGetChildById("creature"):setOutfit({
			type = var_3_2[2],
			auxType = var_3_2[3],
			head = var_3_2[4],
			body = var_3_2[5],
			legs = var_3_2[6],
			feet = var_3_2[7],
			addons = var_3_2[8]
		})
	end

	return var_3_0
end

function Charm.configureCharmPanel(arg_4_0)
	local var_4_0 = VisibleCyclopediaPanel:recursiveGetChildById("charmListPanel")

	var_4_0:destroyChildren()

	local var_4_1 = {}

	if arg_4_0.selectedType == "majorMenu" then
		var_4_1 = var_0_3
	else
		var_4_1 = var_0_4
	end

	local var_4_2 = {}
	local var_4_3 = {}

	for iter_4_0, iter_4_1 in pairs(arg_4_0.data) do
		local var_4_4 = var_4_1[iter_4_1.id]

		if var_4_4 then
			var_4_4.level = iter_4_1.level
			var_4_4.creatureId = iter_4_1.creatureId
			var_4_4.removePrice = iter_4_1.removePrice

			if iter_4_1.level > 0 then
				table.insert(var_4_2, var_4_4)
			else
				table.insert(var_4_3, var_4_4)
			end
		end
	end

	table.sort(var_4_2, function(arg_5_0, arg_5_1)
		return arg_5_0.name < arg_5_1.name
	end)
	table.sort(var_4_3, function(arg_6_0, arg_6_1)
		return arg_6_0.name < arg_6_1.name
	end)

	local var_4_5

	for iter_4_2, iter_4_3 in ipairs(var_4_2) do
		local var_4_6 = arg_4_0:configureWidget(iter_4_3, var_4_0)

		var_4_6:recursiveGetChildById("opacityItem"):setVisible(false)

		local var_4_7 = var_4_6:recursiveGetChildById("level")

		if iter_4_3.level > 0 then
			var_4_7:setImageSource("/images/game/cyclopedia/ui/backdrop_charmgrade" .. iter_4_3.level)
		end

		if not var_4_5 or arg_4_0.selectedCharm == iter_4_3.id then
			var_4_5 = var_4_6
		end
	end

	for iter_4_4, iter_4_5 in ipairs(var_4_3) do
		local var_4_8 = arg_4_0:configureWidget(iter_4_5, var_4_0)

		if not var_4_5 or arg_4_0.selectedCharm == iter_4_5.id then
			var_4_5 = var_4_8
		end
	end

	if var_4_5 then
		arg_4_0:setupContentPanel(var_4_5)
		var_4_5:focus()
	end
end

function Charm.configureCreatureList(arg_7_0, arg_7_1)
	local var_7_0 = arg_7_0.selectedType == "majorMenu"
	local var_7_1 = VisibleCyclopediaPanel:recursiveGetChildById("monsterList")

	var_7_1:destroyChildren()

	for iter_7_0, iter_7_1 in pairs(arg_7_1) do
		if var_7_0 and iter_7_1 < 2 or not var_7_0 and (iter_7_1 == 0 or iter_7_1 == 2) then
			local var_7_2 = g_things.getMonsterByID(iter_7_0)

			if var_7_2 then
				local var_7_3 = g_ui.createWidget("CharmListLabel", var_7_1)

				var_7_3:setText(string.capitalize(var_7_2))
				var_7_3:setId(iter_7_0)
			end
		end
	end
end

function Charm.onCharmData(arg_8_0, arg_8_1, arg_8_2, arg_8_3)
	Charm.resetPrice = arg_8_0
	Charm.data = arg_8_1
	Charm.emptySlots = arg_8_2
	Charm.monsters = arg_8_3

	for iter_8_0, iter_8_1 in pairs(var_0_0.data) do
		local var_8_0 = var_0_3[iter_8_1.id]

		if var_8_0 then
			var_8_0.level = iter_8_1.level
			var_8_0.creatureId = iter_8_1.creatureId
			var_8_0.removePrice = iter_8_1.removePrice
		end
	end

	for iter_8_2, iter_8_3 in pairs(var_0_0.data) do
		local var_8_1 = var_0_4[iter_8_3.id]

		if var_8_1 then
			var_8_1.level = iter_8_3.level
			var_8_1.creatureId = iter_8_3.creatureId
			var_8_1.removePrice = iter_8_3.removePrice
		end
	end

	g_game.doThing(false)
	g_game.requestResource(ResourceBank)
	g_game.doThing(true)
	g_game.doThing(false)
	g_game.requestResource(ResourceInventary)
	g_game.doThing(true)

	if not VisibleCyclopediaPanel or VisibleCyclopediaPanel:getId() ~= "charmDataPanel" then
		return
	end

	local var_8_2 = VisibleCyclopediaPanel:recursiveGetChildById("resetContent")

	var_0_0:setResetPanelVisibility(arg_8_2 < 255)

	if arg_8_2 < 255 then
		var_8_2:getChildById("resetText"):setText(string.format(var_0_1[1], arg_8_2))
		var_8_2:getChildById("infoHover"):setTooltip(string.format(var_0_1[2], arg_8_2))
	end

	VisibleCyclopediaPanel:recursiveGetChildById("goldResetAmount"):setText(comma_value(arg_8_0))
	var_0_0:configureCharmPanel()
	var_0_0:configureCreatureList(var_0_0.monsters)
	var_0_0:loadMenu(var_0_0.selectedType)
end

function Charm.requestData(arg_9_0)
	g_game.requestCharmData()
end

function Charm.loadMenu(arg_10_0, arg_10_1)
	local var_10_0 = VisibleCyclopediaPanel:recursiveGetChildById(arg_10_0.selectedType)

	if var_10_0 then
		var_10_0:setOn(false)
	end

	arg_10_0.selectedType = arg_10_1

	VisibleCyclopediaPanel:recursiveGetChildById(arg_10_1):setOn(true)
	arg_10_0:configureCharmPanel()

	local var_10_1 = VisibleCyclopediaPanel:recursiveGetChildById("charmBgSlot"):recursiveGetChildById("imagetType")

	if arg_10_1 == "majorMenu" then
		var_10_1:setImageSource("/images/game/cyclopedia/ui/charm-points")
	else
		var_10_1:setImageSource("/images/game/cyclopedia/ui/minor-charm-echoes")
	end
end

function Charm.getCharm(arg_11_0, arg_11_1)
	local var_11_0 = {}

	if arg_11_0.selectedType == "majorMenu" then
		var_11_0 = var_0_3
	else
		var_11_0 = var_0_4
	end

	local var_11_1 = var_11_0[arg_11_1]

	if not var_11_1 then
		return
	end

	return var_11_1
end

function Charm.setupContentPanel(arg_12_0, arg_12_1)
	local var_12_0 = arg_12_0:getCharm(tonumber(arg_12_1:getId()))

	if not var_12_0 then
		return
	end

	if not VisibleCyclopediaPanel or VisibleCyclopediaPanel:getId() ~= "charmDataPanel" then
		return
	end

	local var_12_1 = g_game.getLocalPlayer()
	local var_12_2 = var_12_1:getResourceValue(ResourceBank)
	local var_12_3 = var_12_1:getResourceValue(ResourceInventary)

	cyclopediaWindow:recursiveGetChildById("coinsAmount"):setText(comma_value(var_12_2 + var_12_3))

	local var_12_4 = VisibleCyclopediaPanel:recursiveGetChildById("charmContent")

	arg_12_0.selectedCharm = var_12_0.id

	local var_12_5 = var_12_0.level

	var_12_4:recursiveGetChildById("informationText"):setText(string.format(var_12_0.description, var_12_0.bonuses[math.max(0, var_12_5 - 1)]))
	VisibleCyclopediaPanel:recursiveGetChildById("title"):setText(var_12_0.name)

	local var_12_6 = var_12_4:recursiveGetChildById("charmImage")

	var_12_6:setImageSource("/images/game/cyclopedia/monster-bonus-effects/monster-bonus-effects-" .. var_12_0.id)
	var_12_6:setTooltip(string.todivide(var_12_0.name .. ": " .. string.format(var_12_0.description, var_12_0.bonuses[math.max(0, var_12_0.level - 1)]), 10))

	local var_12_7 = var_12_4:recursiveGetChildById("unlockButton")

	var_12_7:setEnabled(true)

	if var_12_5 == 0 then
		var_12_7:setText("Unlock")
	elseif var_12_5 < 3 then
		var_12_7:setText("Upgrade to " .. var_12_0.bonuses[math.max(0, var_12_5)] .. "%")
	else
		var_12_7:setEnabled(false)
		var_12_7:setText("Fully Unlocked")
	end

	local var_12_8 = var_12_4:recursiveGetChildById("clearButton")

	var_12_8:setEnabled(var_12_0.creatureId ~= 0)

	if var_12_5 < 3 then
		local var_12_9 = var_12_0.prices[math.max(0, var_12_5)]

		var_12_4:recursiveGetChildById("charmInfoAmount"):setText(comma_value(var_12_9))
	else
		var_12_4:recursiveGetChildById("charmInfoAmount"):setText(0)
	end

	local var_12_10 = var_12_0.prices[math.max(0, var_12_0.level)]
	local var_12_11 = var_12_4:recursiveGetChildById("charmInfoAmount")
	local var_12_12 = g_game.getLocalPlayer()

	if var_12_12 and var_12_10 then
		if arg_12_0.selectedType == "majorMenu" then
			if var_12_10 > var_12_12:getResourceValue(ResourceCharmBalance) then
				var_12_11:setColor("$var-text-cip-store-red")
				var_12_7:setEnabled(false)
			else
				var_12_11:setColor("$var-text-cip-color")
			end
		elseif var_12_10 > var_12_12:getResourceValue(ResourceEchoeBalance) then
			var_12_11:setColor("$var-text-cip-store-red")
			var_12_7:setEnabled(false)
		else
			var_12_11:setColor("$var-text-cip-color")
		end
	end

	if var_12_12 and arg_12_0.resetPrice > var_12_12:getResourceValue(ResourceBank) + var_12_12:getResourceValue(ResourceInventary) then
		VisibleCyclopediaPanel:recursiveGetChildById("goldResetAmount"):setColor("$var-text-cip-store-red")
		VisibleCyclopediaPanel:recursiveGetChildById("resetCharmsButton"):setEnabled(false)
	else
		VisibleCyclopediaPanel:recursiveGetChildById("goldResetAmount"):setColor("$var-text-cip-color")
		VisibleCyclopediaPanel:recursiveGetChildById("resetCharmsButton"):setEnabled(true)
	end

	local var_12_13 = var_12_4:recursiveGetChildById("level")

	if var_12_0.level > 0 then
		var_12_13:setVisible(true)
		var_12_13:setImageSource("/images/game/cyclopedia/ui/backdrop_charmgrade" .. var_12_0.level)
	else
		var_12_13:setVisible(false)
	end

	if var_12_0.creatureId ~= 0 then
		arg_12_0:configureCreatureList({
			[var_12_0.creatureId] = 0
		})
	elseif var_12_0.level > 0 then
		arg_12_0:configureCreatureList(arg_12_0.monsters)
	else
		arg_12_0:configureCreatureList({})
	end

	VisibleCyclopediaPanel:recursiveGetChildById("selectCreatureButton"):setEnabled(false)
	VisibleCyclopediaPanel:recursiveGetChildById("creature"):setOutfit({
		type = 0
	})

	local var_12_14 = g_game.getLocalPlayer()
	local var_12_15 = var_12_14:getResourceValue(ResourceBank)
	local var_12_16 = var_12_14:getResourceValue(ResourceInventary)
	local var_12_17 = var_12_4:recursiveGetChildById("goldClearAmount")

	if var_12_0.creatureId ~= 0 then
		var_12_17:setText(comma_value(var_12_0.removePrice))

		if var_12_0.removePrice > var_12_15 + var_12_16 then
			var_12_17:setColor("$var-text-cip-store-red")
			var_12_8:setEnabled(false)
		else
			var_12_17:setColor("$var-text-cip-color")
			var_12_8:setEnabled(true)
		end
	else
		var_12_17:setText("0")
		var_12_17:setColor("$var-text-cip-color")
		var_12_8:setEnabled(false)
	end
end

function Charm.onFocusChange(arg_13_0, arg_13_1, arg_13_2)
	if not arg_13_2 then
		return
	end

	scheduleEvent(function()
		arg_13_0:setupContentPanel(arg_13_1)
	end, 100)
end

function Charm.onResourceBalance()
	if not cyclopediaWindow or not cyclopediaWindow:isVisible() then
		return
	end

	local var_15_0 = g_game.getLocalPlayer()
	local var_15_1 = var_15_0:getResourceValue(ResourceBank)
	local var_15_2 = var_15_0:getResourceValue(ResourceInventary)
	local var_15_3 = var_15_0:getResourceValue(ResourceCharmBalance)
	local var_15_4 = var_15_0:getResourceValue(ResourceEchoeBalance)
	local var_15_5 = var_15_0:getResourceValue(ResourceMaxCharmBalance)
	local var_15_6 = var_15_0:getResourceValue(ResourceMaxEchoeBalance)

	cyclopediaWindow:recursiveGetChildById("minorCharmAmount"):setText(var_15_4 .. " / " .. var_15_6)
	cyclopediaWindow:recursiveGetChildById("charmAmount"):setText(var_15_3 .. " / " .. var_15_5)
	cyclopediaWindow:recursiveGetChildById("coinsAmount"):setText(comma_value(var_15_1 + var_15_2))
end

function Charm.upgradeCharm(arg_16_0)
	if not arg_16_0:getCharm(arg_16_0.selectedCharm) then
		return
	end

	g_game.charmUnlock(arg_16_0.selectedCharm)
end

function Charm.onUpgradeCharm(arg_17_0)
	if arg_17_0.askWindow then
		return true
	end

	local var_17_0 = arg_17_0:getCharm(arg_17_0.selectedCharm)

	if not var_17_0 then
		return
	end

	local var_17_1 = var_17_0.level

	if var_17_1 == 3 then
		return
	end

	local function var_17_2()
		g_client.setInputLockWidget(nil)
		arg_17_0.askWindow:destroy()

		arg_17_0.askWindow = nil

		Charm:upgradeCharm()
		cyclopediaWindow:setVisible(true)
	end

	local function var_17_3()
		g_client.setInputLockWidget(nil)
		arg_17_0.askWindow:destroy()

		arg_17_0.askWindow = nil

		cyclopediaWindow:setVisible(true)
	end

	local var_17_4 = ""
	local var_17_5 = "Confirm Unlocking of Charm"

	if var_17_1 == 0 then
		var_17_4 = string.format(var_0_2[0], var_17_0.name, var_17_0.prices[0], "Charm Points")
	elseif var_17_1 == 1 then
		var_17_4 = string.format(var_0_2[1], var_17_0.name, var_17_0.prices[1], "Charm Points")
		var_17_5 = "Confirm Upgrading of Charm"
	elseif var_17_1 == 2 then
		var_17_4 = string.format(var_0_2[1], var_17_0.name, var_17_0.prices[2], "Charm Points")
		var_17_5 = "Confirm Upgrading of Charm"
	end

	arg_17_0.askWindow = displayGeneralBox(var_17_5, var_17_4, {
		{
			text = tr("Yes"),
			callback = var_17_2
		},
		{
			text = tr("No"),
			callback = var_17_3
		}
	}, var_17_2, var_17_3)

	cyclopediaWindow:setVisible(false)
	g_client.setInputLockWidget(arg_17_0.askWindow)

	return true
end

function Charm.resetAllCharm(arg_20_0)
	g_game.resetAllCharm()

	return true
end

function Charm.onResetAllCharm(arg_21_0)
	if arg_21_0.askWindow then
		return true
	end

	local function var_21_0()
		g_client.setInputLockWidget(nil)
		arg_21_0.askWindow:destroy()

		arg_21_0.askWindow = nil

		arg_21_0:resetAllCharm()
		cyclopediaWindow:setVisible(true)
	end

	local function var_21_1()
		g_client.setInputLockWidget(nil)
		arg_21_0.askWindow:destroy()

		arg_21_0.askWindow = nil

		cyclopediaWindow:setVisible(true)
	end

	local var_21_2 = string.format("Do you want to reset all Charms? This will cost you %s gold?", comma_value(arg_21_0.resetPrice))
	local var_21_3 = "Confirm Reset of Charms"

	arg_21_0.askWindow = displayGeneralBox(var_21_3, var_21_2, {
		{
			text = tr("Yes"),
			callback = var_21_0
		},
		{
			text = tr("No"),
			callback = var_21_1
		}
	}, var_21_0, var_21_1)

	cyclopediaWindow:setVisible(false)
	g_client.setInputLockWidget(arg_21_0.askWindow)

	return true
end

function Charm.onMonsterFocusChange(arg_24_0, arg_24_1, arg_24_2)
	if not arg_24_2 then
		return
	end

	local var_24_0 = VisibleCyclopediaPanel:recursiveGetChildById("creature")
	local var_24_1 = tonumber(arg_24_1:getId())

	arg_24_0.raceId = var_24_1

	local var_24_2 = g_things.getMonsterList()[var_24_1]

	var_24_0:setOutfit({
		type = var_24_2[2],
		auxType = var_24_2[3],
		head = var_24_2[4],
		body = var_24_2[5],
		legs = var_24_2[6],
		feet = var_24_2[7],
		addons = var_24_2[8]
	})

	local var_24_3 = VisibleCyclopediaPanel:recursiveGetChildById("selectCreatureButton")
	local var_24_4 = arg_24_0:getCharm(arg_24_0.selectedCharm)

	if var_24_4 and (var_24_4.level == 0 or var_24_4.creatureId ~= 0) then
		var_24_3:setEnabled(false)

		return
	end

	var_24_3:setEnabled(true)
end

function Charm.selectCreature(arg_25_0)
	if not arg_25_0:getCharm(arg_25_0.selectedCharm) then
		return
	end

	if not arg_25_0.monsters[arg_25_0.raceId] then
		return
	end

	g_game.charmSelect(arg_25_0.selectedCharm, arg_25_0.raceId)
end

function Charm.onSelectCreature(arg_26_0)
	if arg_26_0.askWindow then
		return true
	end

	local var_26_0 = arg_26_0:getCharm(arg_26_0.selectedCharm)

	if not var_26_0 then
		return
	end

	local function var_26_1()
		g_client.setInputLockWidget(nil)
		arg_26_0.askWindow:destroy()

		arg_26_0.askWindow = nil

		arg_26_0:selectCreature()
		cyclopediaWindow:setVisible(true)
	end

	local function var_26_2()
		g_client.setInputLockWidget(nil)
		arg_26_0.askWindow:destroy()

		arg_26_0.askWindow = nil

		cyclopediaWindow:setVisible(true)
	end

	local var_26_3 = string.format("Do you want to use the Charm %s for this creature?", var_26_0.name)
	local var_26_4 = "Confirm Selected Charms"

	arg_26_0.askWindow = displayGeneralBox(var_26_4, var_26_3, {
		{
			text = tr("Yes"),
			callback = var_26_1
		},
		{
			text = tr("No"),
			callback = var_26_2
		}
	}, var_26_1, var_26_2)

	cyclopediaWindow:setVisible(false)
	g_client.setInputLockWidget(arg_26_0.askWindow)

	return true
end

function Charm.clearCharm(arg_29_0)
	if not arg_29_0:getCharm(arg_29_0.selectedCharm) then
		return
	end

	g_game.charmRemove(arg_29_0.selectedCharm)
end

function Charm.onClearCharm(arg_30_0)
	if arg_30_0.askWindow then
		return true
	end

	local var_30_0 = arg_30_0:getCharm(arg_30_0.selectedCharm)

	if not var_30_0 then
		return
	end

	local function var_30_1()
		g_client.setInputLockWidget(nil)
		arg_30_0.askWindow:destroy()

		arg_30_0.askWindow = nil

		arg_30_0:clearCharm()
		cyclopediaWindow:setVisible(true)
	end

	local function var_30_2()
		g_client.setInputLockWidget(nil)
		arg_30_0.askWindow:destroy()

		arg_30_0.askWindow = nil

		cyclopediaWindow:setVisible(true)
	end

	local var_30_3 = string.format("Do you want to remove the Charm %s from this creature? This will cost you %s gold pieces.", var_30_0.name, comma_value(var_30_0.removePrice))
	local var_30_4 = "Confirm Charm Removal"

	arg_30_0.askWindow = displayGeneralBox(var_30_4, var_30_3, {
		{
			text = tr("Yes"),
			callback = var_30_1
		},
		{
			text = tr("No"),
			callback = var_30_2
		}
	}, var_30_1, var_30_2)

	cyclopediaWindow:setVisible(false)
	g_client.setInputLockWidget(arg_30_0.askWindow)

	return true
end

function Charm.onSearchTextChange(arg_33_0, arg_33_1)
	local var_33_0 = VisibleCyclopediaPanel:recursiveGetChildById("monsterList")

	for iter_33_0, iter_33_1 in pairs(var_33_0:getChildren()) do
		if iter_33_1:getText():lower():find(arg_33_1:lower()) or arg_33_1 == "" or #arg_33_1 < 3 then
			iter_33_1:setVisible(true)
		else
			iter_33_1:setVisible(false)
		end
	end
end

function Charm.onClearSearchText(arg_34_0)
	VisibleCyclopediaPanel:recursiveGetChildById("searchTextCharm"):setText("")
end

function Charm.getEmptyMajorSlots(arg_35_0)
	local var_35_0 = {}

	for iter_35_0, iter_35_1 in pairs(var_0_3) do
		if iter_35_1.level > 0 and iter_35_1.creatureId == 0 then
			table.insert(var_35_0, iter_35_1)
		end
	end

	return var_35_0
end

function Charm.getEmptyMinorSlots(arg_36_0)
	local var_36_0 = {}

	for iter_36_0, iter_36_1 in pairs(var_0_4) do
		if iter_36_1.level > 0 and iter_36_1.creatureId == 0 then
			table.insert(var_36_0, iter_36_1)
		end
	end

	return var_36_0
end

function Charm.getMajorCharm(arg_37_0, arg_37_1)
	for iter_37_0, iter_37_1 in pairs(var_0_3) do
		if iter_37_1.creatureId == arg_37_1 then
			return iter_37_1
		end
	end

	return {
		id = -1
	}
end

function Charm.getMinorCharm(arg_38_0, arg_38_1)
	for iter_38_0, iter_38_1 in pairs(var_0_4) do
		if iter_38_1.creatureId == arg_38_1 then
			return iter_38_1
		end
	end

	return {
		id = -1
	}
end

function Charm.getCharmCost(arg_39_0, arg_39_1)
	local var_39_0 = var_0_3[arg_39_1] or var_0_4[arg_39_1]

	if not var_39_0 then
		return 0
	end

	return var_39_0.removePrice
end

function Charm.getCharmByName(arg_40_0, arg_40_1)
	for iter_40_0, iter_40_1 in pairs(var_0_3) do
		if iter_40_1.name:lower() == arg_40_1:lower() then
			return iter_40_1
		end
	end

	for iter_40_2, iter_40_3 in pairs(var_0_4) do
		if iter_40_3.name:lower() == arg_40_1:lower() then
			return iter_40_3
		end
	end

	return nil
end

function Charm.getCharmById(arg_41_0, arg_41_1)
	if var_0_3[arg_41_1] then
		return var_0_3[arg_41_1]
	end

	if var_0_4[arg_41_1] then
		return var_0_4[arg_41_1]
	end

	return nil
end

function Charm.redirectToStore(arg_42_0)
	cyclopediaWindow:setVisible(false)
	modules.game_prey.storeRedirect(3)
end
