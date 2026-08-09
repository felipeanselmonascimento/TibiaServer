HotkeyShortcuts = {
	["Ctrl+F13"] = "CF13",
	["Ctrl+F1"] = "CF1",
	["Ctrl+F12"] = "CF12",
	["Ctrl+F3"] = "CF3",
	Delete = "Del",
	["Ctrl+F2"] = "CF2",
	Insert = "Ins",
	["Ctrl+Alt+F18"] = "CAF18",
	Escape = "Esc",
	["Ctrl+Alt+F20"] = "CAF20",
	["Ctrl+Alt+F24"] = "CAF24",
	["Ctrl+Alt+F22"] = "CAF22",
	["Ctrl+F11"] = "CF11",
	["Ctrl+Alt+F23"] = "CAF23",
	["Ctrl+F10"] = "CF10",
	["Ctrl+Alt+F21"] = "CAF21",
	["Ctrl+F9"] = "CF9",
	["Ctrl+Alt+F19"] = "CAF19",
	["Ctrl+F8"] = "CF8",
	["Ctrl+Alt+F17"] = "CAF17",
	["Ctrl+F7"] = "CF7",
	["Ctrl+F4"] = "CF4",
	["Ctrl+F6"] = "CF6",
	PageUp = "PgUp",
	["Ctrl+F5"] = "CF5",
	["Ctrl+PageUp"] = "CPgUp",
	["Ctrl+Alt+F16"] = "CAF16",
	["Shift+PageUp"] = "SPgUp",
	["Ctrl+Alt+F15"] = "CAF15",
	["Alt+PageUp"] = "APgUp",
	["Ctrl+Alt+F14"] = "CAF14",
	["Num+Plus"] = "N+",
	["Ctrl+Alt+F13"] = "CAF13",
	["Num+Enter"] = "NEnter",
	["Ctrl+Alt+F12"] = "CAF12",
	HalfQuote = "'",
	["Ctrl+Alt+F11"] = "CAF11",
	["Num+/"] = "N/",
	["Ctrl+Alt+F10"] = "CAF10",
	["Num+*"] = "N*",
	["Ctrl+Alt+F9"] = "CAF9",
	["Num+-"] = "N-",
	["Ctrl+Alt+F8"] = "CAF8",
	["Num+,"] = "N,",
	["Ctrl+Alt+F7"] = "CAF7",
	Mouse4 = "MB4",
	["Ctrl+Alt+F6"] = "CAF6",
	Mouse5 = "MB5",
	["Ctrl+Alt+F5"] = "CAF5",
	MouseUp = "MUp",
	["Ctrl+Alt+F4"] = "CAF4",
	MouseDown = "MDown",
	["Ctrl+Alt+F3"] = "CAF3",
	["Ctrl+Alt+F2"] = "CAF2",
	["Ctrl+Alt+F1"] = "CAF1",
	["Shift+F24"] = "SF24",
	["Shift+F23"] = "SF23",
	["Shift+F22"] = "SF22",
	["Shift+F21"] = "SF21",
	["Shift+F20"] = "SF20",
	["Shift+F19"] = "SF19",
	["Shift+F18"] = "SF18",
	["Shift+F17"] = "SF17",
	["Shift+F16"] = "SF16",
	["Shift+F15"] = "SF15",
	["Shift+F14"] = "SF14",
	["Shift+F13"] = "SF13",
	["Shift+F12"] = "SF12",
	["Shift+F11"] = "SF11",
	["Shift+F10"] = "SF10",
	["Shift+F9"] = "SF9",
	["Shift+F8"] = "SF8",
	["Shift+F7"] = "SF7",
	["Shift+F6"] = "SF6",
	["Shift+F5"] = "SF5",
	["Shift+F4"] = "SF4",
	["Shift+F3"] = "SF3",
	["Shift+F2"] = "SF2",
	["Shift+F1"] = "SF1",
	["Ctrl+F24"] = "CF24",
	["Ctrl+F23"] = "CF23",
	["Ctrl+F22"] = "CF22",
	["Ctrl+F21"] = "CF21",
	["Ctrl+F20"] = "CF20",
	["Ctrl+F19"] = "CF19",
	["Ctrl+F18"] = "CF18",
	["Ctrl+F17"] = "CF17",
	["Ctrl+F16"] = "CF16",
	["Ctrl+F15"] = "CF15",
	["Ctrl+F14"] = "CF14"
}

local var_0_0 = {
	[3031] = "gold coin",
	[3035] = "platinum coin",
	[3043] = "crystal coin"
}

function getItemNameById(arg_1_0)
	if var_0_0[arg_1_0] then
		return var_0_0[arg_1_0]
	end

	local var_1_0 = g_things.findThingTypeByAttr(ThingAttrMarket, 0)

	for iter_1_0, iter_1_1 in pairs(var_1_0) do
		if iter_1_1:getId() == arg_1_0 then
			local var_1_1 = iter_1_1:getMarketData()

			if not table.empty(var_1_1) then
				return var_1_1.name
			end
		end
	end

	return "Unkown item"
end

function postostring(arg_2_0)
	return arg_2_0.x .. " " .. arg_2_0.y .. " " .. arg_2_0.z
end

function dirtostring(arg_3_0)
	for iter_3_0, iter_3_1 in pairs(Directions) do
		if iter_3_1 == arg_3_0 then
			return iter_3_0
		end
	end
end

function createTexturedBar(arg_4_0, arg_4_1, arg_4_2, arg_4_3, arg_4_4, arg_4_5, arg_4_6, arg_4_7)
	local var_4_0
	local var_4_1
	local var_4_2

	if arg_4_6 == nil and arg_4_7 == nil then
		local var_4_3 = 0

		var_4_1 = 0
		var_4_2 = arg_4_4
	else
		local var_4_4 = arg_4_4 / arg_4_6

		var_4_1 = var_4_4 * arg_4_7
		var_4_2 = var_4_4
	end

	local var_4_5 = arg_4_5:getChildById(arg_4_0)
	local var_4_6 = arg_4_3
	local var_4_7 = arg_4_1 * 100 / arg_4_2 * var_4_6 / 100
	local var_4_8 = round(var_4_7, decimal)

	var_4_5:setId(arg_4_0)
	var_4_5:setHeight(var_4_2)

	if arg_4_2 <= 0 then
		var_4_5:setWidth(arg_4_3)
		var_4_5:setImageClip("0 " .. var_4_1 .. " " .. arg_4_3 .. " " .. var_4_2)
	else
		var_4_5:setWidth(var_4_8)
		var_4_5:setImageClip("0 " .. var_4_1 .. " " .. var_4_8 .. " " .. var_4_2)
	end

	return var_4_5
end

function round(arg_5_0, arg_5_1)
	if arg_5_1 then
		return math.floor(arg_5_0 * 10^arg_5_1 + 0.5) / 10^arg_5_1
	else
		return math.floor(arg_5_0 + 0.5)
	end
end

function math.format(arg_6_0)
	for iter_6_0 = 1, math.floor((string.len(arg_6_0) - 1) / 3) do
		arg_6_0 = string.sub(arg_6_0, 1, -3 * iter_6_0 - iter_6_0) .. "," .. string.sub(arg_6_0, -3 * iter_6_0 - iter_6_0 + 1)
	end

	return arg_6_0
end

function short_text(arg_7_0, arg_7_1)
	if arg_7_1 < #arg_7_0 then
		local var_7_0 = ""

		for iter_7_0 in arg_7_0:gmatch(".") do
			var_7_0 = string.format("%s%s", var_7_0, iter_7_0)

			if arg_7_1 <= #var_7_0 then
				break
			end
		end

		return var_7_0 .. "..."
	else
		return arg_7_0
	end
end

function newline_text_long(arg_8_0, arg_8_1)
	if arg_8_1 < #arg_8_0 then
		local var_8_0 = arg_8_1

		while var_8_0 <= #arg_8_0 and arg_8_0:sub(var_8_0, var_8_0) ~= " " do
			var_8_0 = var_8_0 + 1
		end

		return arg_8_0:sub(1, var_8_0) .. "\n" .. arg_8_0:sub(var_8_0 + 1)
	else
		return arg_8_0
	end
end

local var_0_1 = {
	new = function(arg_9_0, arg_9_1)
		return setmetatable({
			number = arg_9_1
		}, {
			__index = arg_9_0
		})
	end
}

function NewBit(arg_10_0)
	return var_0_1:new(arg_10_0)
end

function hasBitSet(arg_11_0, arg_11_1)
	return bit.band(arg_11_1, arg_11_0) ~= 0
end

function setFlag(arg_12_0, arg_12_1)
	return bit.bor(arg_12_0, arg_12_1)
end

function var_0_1.hasFlag(arg_13_0, arg_13_1)
	return hasBitSet(arg_13_1, arg_13_0.number)
end

function var_0_1.updateFlag(arg_14_0, arg_14_1)
	arg_14_0.number = setFlag(arg_14_0.number, arg_14_1)
end

function var_0_1.updateNumber(arg_15_0, arg_15_1)
	arg_15_0.number = arg_15_1
end

function var_0_1.getNumber(arg_16_0)
	return arg_16_0.number
end

ObjectCategory = {
	OBJECTCATEGORY_DISTANCEWEAPONS = 19,
	OBJECTCATEGORY_CLUBS = 18,
	OBJECTCATEGORY_AXES = 17,
	OBJECTCATEGORY_AMMO = 16,
	OBJECTCATEGORY_VALUABLES = 15,
	OBJECTCATEGORY_TOOLS = 14,
	OBJECTCATEGORY_SHIELDS = 13,
	OBJECTCATEGORY_RUNES = 12,
	OBJECTCATEGORY_RINGS = 11,
	OBJECTCATEGORY_POTIONS = 10,
	OBJECTCATEGORY_OTHERS = 9,
	OBJECTCATEGORY_LEGS = 8,
	OBJECTCATEGORY_HELMETS = 7,
	OBJECTCATEGORY_FOOD = 6,
	OBJECTCATEGORY_DECORATION = 5,
	OBJECTCATEGORY_CONTAINERS = 4,
	OBJECTCATEGORY_BOOTS = 3,
	OBJECTCATEGORY_NECKLACES = 2,
	OBJECTCATEGORY_ARMORS = 1,
	OBJECTCATEGORY_NONE = 0,
	OBJECTCATEGORY_LAST = 31,
	OBJECTCATEGORY_FIRST = 1,
	OBJECTCATEGORY_DEFAULT = 31,
	OBJECTCATEGORY_GOLD = 30,
	OBJECTCATEGORY_FIST = 27,
	OBJECTCATEGORY_QUIVER = 25,
	OBJECTCATEGORY_CREATUREPRODUCTS = 24,
	OBJECTCATEGORY_TIBIACOINS = 23,
	OBJECTCATEGORY_PREMIUMSCROLLS = 22,
	OBJECTCATEGORY_WANDS = 21,
	OBJECTCATEGORY_SWORDS = 20
}
ObjectCategoryOrder = {
	ObjectCategory.OBJECTCATEGORY_DEFAULT,
	ObjectCategory.OBJECTCATEGORY_GOLD,
	ObjectCategory.OBJECTCATEGORY_ARMORS,
	ObjectCategory.OBJECTCATEGORY_NECKLACES,
	ObjectCategory.OBJECTCATEGORY_BOOTS,
	ObjectCategory.OBJECTCATEGORY_CONTAINERS,
	ObjectCategory.OBJECTCATEGORY_CREATUREPRODUCTS,
	ObjectCategory.OBJECTCATEGORY_DECORATION,
	ObjectCategory.OBJECTCATEGORY_FOOD,
	ObjectCategory.OBJECTCATEGORY_HELMETS,
	ObjectCategory.OBJECTCATEGORY_LEGS,
	ObjectCategory.OBJECTCATEGORY_OTHERS,
	ObjectCategory.OBJECTCATEGORY_POTIONS,
	ObjectCategory.OBJECTCATEGORY_RINGS,
	ObjectCategory.OBJECTCATEGORY_RUNES,
	ObjectCategory.OBJECTCATEGORY_SHIELDS,
	ObjectCategory.OBJECTCATEGORY_TOOLS,
	ObjectCategory.OBJECTCATEGORY_VALUABLES,
	ObjectCategory.OBJECTCATEGORY_AMMO,
	ObjectCategory.OBJECTCATEGORY_AXES,
	ObjectCategory.OBJECTCATEGORY_CLUBS,
	ObjectCategory.OBJECTCATEGORY_DISTANCEWEAPONS,
	ObjectCategory.OBJECTCATEGORY_FIST,
	ObjectCategory.OBJECTCATEGORY_SWORDS,
	ObjectCategory.OBJECTCATEGORY_WANDS,
	ObjectCategory.OBJECTCATEGORY_QUIVER
}

function getObjectCategoryName(arg_17_0)
	if arg_17_0 == ObjectCategory.OBJECTCATEGORY_QUIVER then
		return "Quivers"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_WANDS then
		return "Weapons:\nWands"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_SWORDS then
		return "Weapons:\nSwords"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_DISTANCEWEAPONS then
		return "Weapons:\nDistance"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_CLUBS then
		return "Weapons:\nClubs"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_AXES then
		return "Weapons:\nAxes"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_AMMO then
		return "Weapons:\nAmmo"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_FIST then
		return "Weapons:\nFist"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_VALUABLES then
		return "Valuables"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_TOOLS then
		return "Tools"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_SHIELDS then
		return "Shields"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_RUNES then
		return "Runes"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_RINGS then
		return "Rings"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_POTIONS then
		return "Potions"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_OTHERS then
		return "Others"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_LEGS then
		return "Legs"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_HELMETS then
		return "Helmets\nand Hats"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_FOOD then
		return "Food"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_DECORATION then
		return "Decoration"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_CREATUREPRODUCTS then
		return "Creature\nProducts"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_CONTAINERS then
		return "Containers"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_BOOTS then
		return "Boots"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_NECKLACES then
		return "Amulets"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_ARMORS then
		return "Armors"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_GOLD then
		return "Gold"
	elseif arg_17_0 == ObjectCategory.OBJECTCATEGORY_DEFAULT then
		return "Unassigned"
	else
		return ""
	end
end

function updateFlags(arg_18_0, arg_18_1)
	if not arg_18_1 then
		return
	end

	local var_18_0 = arg_18_1.quicklootflags

	if var_18_0 then
		var_18_0:setVisible(false)
	end

	if var_18_0 and arg_18_0 and arg_18_0:isContainer() and (arg_18_0:getQuickLootFlags() > 0 or arg_18_0:getObtainFlags() > 0) then
		var_18_0:setVisible(false)

		local var_18_1 = "Loot container for:"

		for iter_18_0 = ObjectCategory.OBJECTCATEGORY_LAST, ObjectCategory.OBJECTCATEGORY_FIRST, -1 do
			if arg_18_0:getQuickLootFlags() > 0 and hasBitSet(bit.lshift(1, iter_18_0), arg_18_0:getQuickLootFlags()) then
				var_18_1 = var_18_1 .. "\n" .. getObjectCategoryName(iter_18_0)
			end
		end

		if arg_18_0:getObtainFlags() > 0 then
			var_18_1 = var_18_1 .. "\n\nObtain container for:"

			for iter_18_1 = ObjectCategory.OBJECTCATEGORY_LAST, ObjectCategory.OBJECTCATEGORY_FIRST, -1 do
				if hasBitSet(bit.lshift(1, iter_18_1), arg_18_0:getObtainFlags()) then
					var_18_1 = var_18_1 .. "\n" .. getObjectCategoryName(iter_18_1)
				end
			end
		end

		var_18_0:setVisible(true)
		var_18_0:setTooltip(var_18_1)
	end
end

function isStash(arg_19_0)
	return arg_19_0:getId() == 28750
end

function isGoldCoin(arg_20_0)
	if var_0_0[arg_20_0] then
		return true
	end

	return false
end

function dumpvar(arg_21_0)
	local var_21_0 = {}
	local var_21_1 = ""
	local var_21_2 = "    "

	local function var_21_3(arg_22_0, arg_22_1)
		local var_22_0 = type(arg_22_0)
		local var_22_1 = tostring(arg_22_0)

		if var_22_0 == "table" then
			if var_21_0[var_22_1] then
				var_21_1 = var_21_1 .. "<" .. var_22_1 .. ">\n"
			else
				var_21_0[var_22_1] = (var_21_0[var_22_1] or 0) + 1
				var_21_1 = var_21_1 .. "(" .. var_22_1 .. ") {\n"

				for iter_22_0, iter_22_1 in pairs(arg_22_0) do
					var_21_1 = var_21_1 .. string.rep(var_21_2, arg_22_1 + 1) .. "[" .. iter_22_0 .. "] => "

					var_21_3(iter_22_1, arg_22_1 + 1)
				end

				var_21_1 = var_21_1 .. string.rep(var_21_2, arg_22_1) .. "}\n"
			end
		elseif var_22_0 == "number" then
			var_21_1 = var_21_1 .. "(" .. var_22_0 .. ") " .. var_22_1 .. "\n"
		else
			var_21_1 = var_21_1 .. "(" .. var_22_0 .. ") \"" .. var_22_1 .. "\"\n"
		end
	end

	var_21_3(arg_21_0, 0)

	return var_21_1
end

function formatMoney(arg_23_0, arg_23_1)
	if not arg_23_0 then
		return "0"
	end

	local var_23_0 = string.format("%%1%s%%2", arg_23_1)
	local var_23_1 = arg_23_0

	repeat
		var_23_1, k = string.gsub(var_23_1, "^(-?%d+)(%d%d%d)", var_23_0)
	until k == 0

	return var_23_1
end

function matchText(arg_24_0, arg_24_1)
	arg_24_0 = arg_24_0:lower()
	arg_24_1 = arg_24_1:lower()

	if arg_24_0 == arg_24_1 then
		return true
	end

	if #arg_24_0 >= 1 and arg_24_1:find(arg_24_0, 1, true) then
		return true
	end

	return false
end

function convertSkillPercent(arg_25_0, arg_25_1)
	if arg_25_1 == nil then
		arg_25_1 = true
	end

	local var_25_0 = math.floor(arg_25_0 / 100)
	local var_25_1 = arg_25_0 % 100

	if var_25_1 == 0 then
		return tostring(var_25_0) .. ""
	elseif arg_25_1 then
		return string.format("%d.%02d%%", var_25_0, var_25_1)
	else
		return string.format("%d.%02d", var_25_0, var_25_1)
	end
end

function formatPercentU16(arg_26_0)
	local var_26_0 = math.floor(arg_26_0 / 100)
	local var_26_1 = arg_26_0 % 100

	return string.format("%d.%02d%%", var_26_0, var_26_1)
end

function formatTimeBySeconds(arg_27_0)
	local var_27_0 = math.floor(arg_27_0 / 3600)
	local var_27_1 = arg_27_0 % 3600
	local var_27_2 = math.floor(var_27_1 / 60)

	return string.format("%02d:%02d", var_27_0, var_27_2)
end

function formatTimeBySecondsExtended(arg_28_0)
	local var_28_0 = math.floor(arg_28_0 / 3600)
	local var_28_1 = arg_28_0 % 3600
	local var_28_2 = math.floor(var_28_1 / 60)
	local var_28_3 = var_28_1 % 60

	return string.format("%02d:%02d:%02d", var_28_0, var_28_2, var_28_3)
end

function formatTimeByMinutes(arg_29_0)
	local var_29_0 = arg_29_0 * 60
	local var_29_1 = math.floor(var_29_0 / 3600)
	local var_29_2 = var_29_0 % 3600
	local var_29_3 = math.floor(var_29_2 / 60)

	return string.format("%02d:%02d", var_29_1, var_29_3)
end

function math.cround(arg_30_0, arg_30_1)
	return math.floor(arg_30_0 / arg_30_1) * arg_30_1
end

function getCombatName(arg_31_0)
	return ({
		"Physical",
		"Fire",
		"Earth",
		"Energy",
		"Ice",
		"Holy",
		"Death",
		"Healing",
		"Drown",
		"Life Drain",
		"Mana Drain",
		"Agony"
	})[arg_31_0 + 1]
end

function getVocationId(arg_32_0)
	if string.find(arg_32_0:lower(), "knight") then
		return 8
	elseif string.find(arg_32_0:lower(), "paladin") then
		return 7
	elseif string.find(arg_32_0:lower(), "sorcerer") then
		return 5
	elseif string.find(arg_32_0:lower(), "druid") then
		return 6
	elseif string.find(arg_32_0:lower(), "monk") then
		return 9
	end

	return 0
end

function getVocationSt(arg_33_0)
	if arg_33_0 == 1 then
		return "K0"
	elseif arg_33_0 == 2 then
		return "P0"
	elseif arg_33_0 == 3 then
		return "S0"
	elseif arg_33_0 == 4 then
		return "D0"
	elseif arg_33_0 == 5 then
		return "M0"
	end

	return "N"
end

function getItemPriceColor(arg_34_0)
	if arg_34_0 >= 1000000 then
		return "item-gold"
	elseif arg_34_0 >= 100000 then
		return "item-purple"
	elseif arg_34_0 >= 10000 then
		return "item-blue"
	elseif arg_34_0 >= 1000 then
		return "item-green"
	elseif arg_34_0 >= 1 then
		return "item-gray"
	end

	return ""
end

function format_thousand(arg_35_0)
	if not arg_35_0 then
		return 0
	end

	local var_35_0 = string.format("%d", math.floor(arg_35_0))
	local var_35_1 = string.len(var_35_0) % 3

	if var_35_1 == 0 then
		var_35_1 = 3
	end

	return string.sub(var_35_0, 1, var_35_1) .. string.gsub(string.sub(var_35_0, var_35_1 + 1), "(...)", ".%1")
end

function translateDisplayHotkey(arg_36_0)
	local var_36_0 = g_keyboard.displayCombo(arg_36_0)

	if var_36_0 ~= arg_36_0 then
		return var_36_0
	end

	if HotkeyShortcuts[arg_36_0] then
		arg_36_0 = HotkeyShortcuts[arg_36_0]
	elseif string.len(arg_36_0) > 5 then
		arg_36_0 = "..." .. string.sub(arg_36_0, string.len(arg_36_0) - 2, string.len(arg_36_0))
	end

	return arg_36_0
end

function translateVocation(arg_37_0)
	if arg_37_0 == 1 or arg_37_0 == 11 then
		return 8
	elseif arg_37_0 == 2 or arg_37_0 == 12 then
		return 7
	elseif arg_37_0 == 3 or arg_37_0 == 13 then
		return 5
	elseif arg_37_0 == 4 or arg_37_0 == 14 then
		return 6
	elseif arg_37_0 == 5 or arg_37_0 == 15 then
		return 9
	end

	return 0
end

function translateWheelVocation(arg_38_0)
	if arg_38_0 == 1 or arg_38_0 == 11 then
		return 1
	elseif arg_38_0 == 2 or arg_38_0 == 12 then
		return 2
	elseif arg_38_0 == 3 or arg_38_0 == 13 then
		return 3
	elseif arg_38_0 == 4 or arg_38_0 == 14 then
		return 4
	elseif arg_38_0 == 5 or arg_38_0 == 15 then
		return 5
	end

	return 0
end

function translateVocationName(arg_39_0)
	if arg_39_0 == 1 or arg_39_0 == 11 then
		return "Knight"
	elseif arg_39_0 == 2 or arg_39_0 == 12 then
		return "Paladin"
	elseif arg_39_0 == 3 or arg_39_0 == 13 then
		return "Sorcerer"
	elseif arg_39_0 == 4 or arg_39_0 == 14 then
		return "Druid"
	elseif arg_39_0 == 5 or arg_39_0 == 15 then
		return "Monk"
	end

	return "Rookie"
end

function hasLink(arg_40_0)
	local var_40_0 = ".ac.ad.ae.aero.af.ag.ai.al.am.an.ao.aq.ar.arpa.as.asia.at.au\n .aw.ax.az.ba.bb.bd.be.bf.bg.bh.bi.biz.bj.bm.bn.bo.br.bs.bt.bv.bw.by.bz.ca\n .cat.cc.cd.cf.cg.ch.ci.ck.cl.cm.cn.co.com.coop.cr.cs.cu.cv.cx.cy.cz.dd.de\n .dj.dk.dm.do.dz.ec.edu.ee.eg.eh.er.es.et.eu.fi.firm.fj.fk.fm.fo.fr.fx.ga\n .gb.gd.ge.gf.gh.gi.gl.gm.gn.gov.gp.gq.gr.gs.gt.gu.gw.gy.hk.hm.hn.hr.ht.hu\n .id.ie.il.im.in.info.int.io.iq.ir.is.it.je.jm.jo.jobs.jp.ke.kg.kh.ki.km.kn\n .kp.kr.kw.ky.kz.la.lb.lc.li.lk.lr.ls.lt.lu.lv.ly.ma.mc.md.me.mg.mh.mil.mk\n .ml.mm.mn.mo.mobi.mp.mq.mr.ms.mt.mu.museum.mv.mw.mx.my.mz.na.name.nato.nc\n .ne.net.nf.ng.ni.nl.no.nom.np.nr.nt.nu.nz.om.org.pa.pe.pf.pg.ph.pk.pl.pm\n .pn.post.pr.pro.ps.pt.pw.py.qa.re.ro.ru.rw.sa.sb.sc.sd.se.sg.sh.si.sj.sk\n .sl.sm.sn.so.sr.ss.st.store.su.sv.sy.sz.tc.td.tel.tf.tg.th.tj.tk.tl.tm.tn\n .to.tp.tr.travel.tt.tv.tw.tz.ua.ug.uk.um.us.uy.va.vc.ve.vg.vi.vn.vu.web.wf\n .ws.xxx.ye.yt.yu.za.zm.zr.zw"
	local var_40_1 = {}

	for iter_40_0 in var_40_0:gmatch("%w+") do
		var_40_1[iter_40_0] = true
	end

	local function var_40_2(arg_41_0, arg_41_1, arg_41_2, arg_41_3)
		return math.max(arg_41_0 + 0, arg_41_1 + 0, arg_41_2 + 0, arg_41_3 + 0)
	end

	local var_40_3 = {
		["http://"] = 0,
		["https://"] = 0,
		["ftp://"] = 0,
		[""] = 0
	}
	local var_40_4 = {}

	for iter_40_1, iter_40_2, iter_40_3, iter_40_4, iter_40_5, iter_40_6, iter_40_7, iter_40_8, iter_40_9 in arg_40_0:gmatch("()(([%w_.~!*:@&+$/?%%#-]-)(%w[-.%w]*%.)(%w+)(:?)(%d*)(/?)([%w_.~!*:@&+$/?%%#=-]*))") do
		if var_40_3[iter_40_3:lower()] == (1 - #iter_40_8) * #iter_40_9 and not iter_40_4:find("%W%W") and (iter_40_6 == "" or iter_40_7 ~= "" and iter_40_7 + 0 < 65536) and (var_40_1[iter_40_5:lower()] or iter_40_5:find("^%d+$") and iter_40_4:find("^%d+%.%d+%.%d+%.$") and var_40_2(iter_40_5, iter_40_4:match("^(%d+)%.(%d+)%.(%d+)%.$")) < 256) then
			var_40_4[iter_40_1] = true

			return true
		end
	end

	for iter_40_10, iter_40_11, iter_40_12, iter_40_13, iter_40_14, iter_40_15, iter_40_16, iter_40_17 in arg_40_0:gmatch("()((%f[%w]%a+://)(%w[-.%w]*)(:?)(%d*)(/?)([%w_.~!*:@&+$/?%%#=-]*))") do
		if not var_40_4[iter_40_10] and not (iter_40_13 .. "."):find("%W%W") and var_40_3[iter_40_12:lower()] == (1 - #iter_40_16) * #iter_40_17 and (iter_40_14 == "" or iter_40_15 ~= "" and iter_40_15 + 0 < 65536) then
			return true
		end
	end

	return false
end

function tryCatch(arg_42_0, ...)
	local var_42_0 = "lua"
	local var_42_1 = debug.getinfo(2, "Sl")

	if var_42_1 then
		var_42_0 = var_42_1.short_src .. ":" .. var_42_1.currentline
	end

	local var_42_2, var_42_3 = pcall(arg_42_0, ...)

	if not var_42_2 then
		print(var_42_0 .. ": " .. var_42_3)

		return nil, var_42_3
	end

	return var_42_3
end

function getNextDay(arg_43_0, arg_43_1, arg_43_2)
	local function var_43_0(arg_44_0)
		if arg_44_0 % 4 == 0 and arg_44_0 % 100 ~= 0 or arg_44_0 % 400 == 0 then
			return true
		else
			return false
		end
	end

	local var_43_1 = {
		31,
		var_43_0(arg_43_2) and 29 or 28,
		31,
		30,
		31,
		30,
		31,
		31,
		30,
		31,
		30,
		31
	}

	arg_43_0 = arg_43_0 + 1

	if arg_43_0 > var_43_1[arg_43_1] then
		arg_43_0 = 1
		arg_43_1 = arg_43_1 + 1

		if arg_43_1 > 12 then
			arg_43_1 = 1
			arg_43_2 = arg_43_2 + 1
		end
	end

	return arg_43_0, arg_43_1, arg_43_2
end

function onError(arg_45_0)
	g_logger.error(arg_45_0)
end

function normalize_value(arg_46_0, arg_46_1)
	if arg_46_0 == math.huge or arg_46_0 == -math.huge or arg_46_0 ~= arg_46_0 then
		return arg_46_1 or 0
	else
		return arg_46_0
	end
end

function getFramePosition(arg_47_0, arg_47_1, arg_47_2, arg_47_3)
	local var_47_0 = 64
	local var_47_1 = 64
	local var_47_2 = 21

	if arg_47_0 == 0 then
		return "0 0"
	end

	local var_47_3 = arg_47_0 - 1
	local var_47_4 = math.floor(var_47_3 / arg_47_3) + 1

	return var_47_3 % arg_47_3 * var_47_0 .. " " .. var_47_4 * var_47_1
end

function format_cnpj(arg_48_0)
	arg_48_0 = string.gsub(arg_48_0, "%D", "")

	if #arg_48_0 > 14 then
		arg_48_0 = string.sub(arg_48_0, 1, 14)
	end

	if #arg_48_0 == 14 then
		arg_48_0 = string.sub(arg_48_0, 1, 2) .. "." .. string.sub(arg_48_0, 3, 5) .. "." .. string.sub(arg_48_0, 6, 8) .. "/" .. string.sub(arg_48_0, 9, 12) .. "-" .. string.sub(arg_48_0, 13, 14)
	end

	return arg_48_0
end

function format_cpf(arg_49_0)
	arg_49_0 = string.gsub(arg_49_0, "%D", "")

	if #arg_49_0 > 11 then
		arg_49_0 = string.sub(arg_49_0, 1, 11)
	end

	if #arg_49_0 == 11 then
		arg_49_0 = string.sub(arg_49_0, 1, 3) .. "." .. string.sub(arg_49_0, 4, 6) .. "." .. string.sub(arg_49_0, 7, 9) .. "-" .. string.sub(arg_49_0, 10, 11)
	end

	return arg_49_0
end

function getTimeInWords(arg_50_0)
	local var_50_0 = math.floor(arg_50_0 / 3600)
	local var_50_1 = math.floor(arg_50_0 % 3600 / 60)
	local var_50_2 = arg_50_0 % 60

	local function var_50_3(arg_51_0, arg_51_1, arg_51_2)
		return arg_51_0 == 1 and arg_51_1 or arg_51_2
	end

	local var_50_4 = {}

	if var_50_0 > 0 then
		table.insert(var_50_4, var_50_0 .. "h")
	end

	if var_50_1 > 0 then
		table.insert(var_50_4, var_50_1 .. "min")
	end

	if var_50_2 > 0 or #var_50_4 == 0 then
		if var_50_1 < 1 then
			table.insert(var_50_4, var_50_2 .. " " .. var_50_3(var_50_2, "second", "seconds"))
		else
			table.insert(var_50_4, var_50_2 .. "s")
		end
	end

	return table.concat(var_50_4, " ")
end

function getTimeInShortWords(arg_52_0)
	local var_52_0 = math.floor(arg_52_0 / 60)
	local var_52_1 = arg_52_0 % 60

	return string.format("%02d:%02d", var_52_0, var_52_1)
end

function wrapTextByWords(arg_53_0, arg_53_1)
	local var_53_0 = {}
	local var_53_1 = 1

	while var_53_1 <= #arg_53_0 do
		local var_53_2 = arg_53_0:sub(var_53_1, var_53_1 + arg_53_1 - 1)

		if arg_53_1 > #var_53_2 then
			table.insert(var_53_0, var_53_2)

			break
		end

		local var_53_3 = var_53_2:match("^.*()[%s,%.;:!?%-]")

		if var_53_3 and var_53_3 > 1 then
			local var_53_4 = arg_53_0:sub(var_53_1, var_53_1 + var_53_3 - 1):gsub("[%s,%.;:!?%-]+$", "")

			table.insert(var_53_0, var_53_4)

			var_53_1 = var_53_1 + var_53_3
		else
			table.insert(var_53_0, var_53_2)

			var_53_1 = var_53_1 + arg_53_1
		end
	end

	return table.concat(var_53_0, "\n")
end

function getElementName(arg_54_0)
	return ({
		[0] = "Physical",
		"Fire",
		"Earth",
		"Energy",
		"Ice",
		"Holy",
		"Death",
		"Healing",
		"Drown",
		"Life Drain",
		"Mana Drain",
		"Agony"
	})[arg_54_0] or "Unknown"
end

function finishWatchBroadcast()
	if not g_game.isOnline() then
		return
	end

	modules.game_console.g_chat:reopenChannels()
	modules.game_trackers.reopenImbuementPanel()
	modules.game_quickloot.reloadLootWhiteList()
end

function checkChangeWorldStatus()
	local var_56_0 = m_interface.getRootPanel()
	local var_56_1 = m_interface.getCleanBackground()
	local var_56_2 = modules.client_login:getBackground()

	if not var_56_1:isVisible() then
		return
	end

	if var_56_1:isVisible() then
		if g_game.isOnline() then
			var_56_0:setVisible(true)
		else
			var_56_2:hide()
			modules.client_topmenu.getTopMenu():setVisible(true)
			CharacterList.show()
		end

		var_56_0:setOpacity(1)
		g_effects.fadeOut(var_56_1, 1000, 0, true)
		g_client.setInputLockWidget(nil)
	end
end

function executeChangeWorld(arg_57_0, arg_57_1, arg_57_2)
	local var_57_0 = m_interface.getRootPanel()
	local var_57_1 = m_interface.getCleanBackground()

	if not arg_57_2 then
		g_effects.fadeOut(var_57_0, 1200)

		if not var_57_1:isVisible() then
			g_effects.fadeIn(var_57_1, 1200)
		end
	else
		var_57_0:setVisible(false)
		var_57_1:setOpacity(1)
		var_57_1:setVisible(true)
	end

	modules.client_topmenu.getTopMenu():setVisible(false)
	g_client.setInputLockWidget(var_57_1)
	scheduleEvent(function()
		rootWidget:moveChildToIndex(var_57_1, rootWidget:getChildCount())
		CharacterList.doLoginNeutral(arg_57_0, arg_57_1)
		modules.client_login.hide()
	end, 1300)
	scheduleEvent(function()
		checkChangeWorldStatus()
	end, 15000)
end

function executeWatchLiveMatch(arg_60_0)
	local var_60_0 = g_game.getLocalPlayer()

	if not var_60_0 then
		return
	end

	local var_60_1 = var_60_0:getName()
	local var_60_2 = g_game.getWorldName()
	local var_60_3 = g_game.getVocationNameBase(var_60_0:getVocation())
	local var_60_4 = m_interface.getRootPanel()
	local var_60_5 = m_interface.getCleanBackground()

	g_client.setInputLockWidget(var_60_5)
	g_effects.fadeOut(var_60_4, 800)
	g_effects.fadeIn(var_60_5, 800)
	scheduleEvent(function()
		modules.client_topmenu.getTopMenu():setVisible(false)
		rootWidget:moveChildToIndex(var_60_5, rootWidget:getChildCount())
	end, 800)
	scheduleEvent(function()
		g_game.connectToLiveMatch(arg_60_0, var_60_1, var_60_2, var_60_3)
	end, 1100)
	scheduleEvent(function()
		checkChangeWorldStatus()
	end, 15000)
end

function getGeneralItemName(arg_64_0)
	local var_64_0 = g_things.getCyclopediaItemName(arg_64_0)

	if not var_64_0 or string.empty(var_64_0) then
		local var_64_1 = g_things.getThingType(arg_64_0)

		if var_64_1 then
			local var_64_2 = var_64_1:getMarketData()

			if var_64_2 then
				var_64_0 = var_64_2.name
			end
		end
	end

	if not var_64_0 or string.empty(var_64_0) then
		local var_64_3 = Item.create(arg_64_0, 0)

		if var_64_3 then
			var_64_0 = var_64_3:getName()
		end
	end

	return (not var_64_0 or string.empty(var_64_0)) and "Unknown Item" or var_64_0
end
