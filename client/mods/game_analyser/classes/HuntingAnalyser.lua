local function var_0_0(arg_1_0)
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

if not HuntingAnalyser then
	HuntingAnalyser = {
		rawXpHour = 0,
		xpHour = 0,
		xpGain = 0,
		rawXPGain = 0,
		startExp = 0,
		session = 0,
		launchTime = 0,
		healingHour = 0,
		healing = 0,
		damageHour = 0,
		damage = 0,
		balance = 0,
		supplies = 0,
		loot = 0,
		killedMonsters = {},
		lootedItems = {},
		suppliesItems = {},
		healingTicks = {},
		damageTicks = {},
		lootedItemsName = {}
	}
	HuntingAnalyser.__index = HuntingAnalyser
end

function HuntingAnalyser.create(arg_2_0)
	HuntingAnalyser.launchTime = 0
	HuntingAnalyser.session = 0
	HuntingAnalyser.startExp = 0
	HuntingAnalyser.rawXPGain = 0
	HuntingAnalyser.xpGain = 0
	HuntingAnalyser.xpHour = 0
	HuntingAnalyser.rawXpHour = 0
	HuntingAnalyser.loot = 0
	HuntingAnalyser.supplies = 0
	HuntingAnalyser.balance = 0
	HuntingAnalyser.damage = 0
	HuntingAnalyser.damageHour = 0
	HuntingAnalyser.healing = 0
	HuntingAnalyser.healingHour = 0
	HuntingAnalyser.killedMonsters = {}
	HuntingAnalyser.lootedItems = {}
	HuntingAnalyser.suppliesItems = {}
	HuntingAnalyser.healingTicks = {}
	HuntingAnalyser.damageTicks = {}
	HuntingAnalyser.lootedItemsName = {}
	HuntingAnalyser.window = openedWindows.huntingButton
end

function onHuntingExtra(arg_3_0)
	if cancelNextRelease then
		cancelNextRelease = false

		return false
	end

	local var_3_0 = g_ui.createWidget("PopupMenu")

	var_3_0:setGameMenu(true)
	var_3_0:addOption(tr("Start New Session"), function()
		modules.game_analyser.startNewSession()
	end)
	var_3_0:addSeparator()
	var_3_0:addCheckBoxOption(tr("Show Raw XP"), function()
		HuntingAnalyser:setShowBaseXp(not HuntingAnalyser.window.contentsPanel.rawXpGain:isVisible())
	end, "", HuntingAnalyser.window.contentsPanel.rawXpGain:isVisible())
	var_3_0:addSeparator()
	var_3_0:addOption(tr("Copy to Clipboard"), function()
		HuntingAnalyser:clipboardData()
	end)
	var_3_0:addOption(tr("Save to File"), function()
		HuntingAnalyser:saveToFile()
	end)
	var_3_0:addOption(tr("Export to Json"), function()
		HuntingAnalyser:saveToJson()
	end)
	var_3_0:display(arg_3_0)

	return true
end

function HuntingAnalyser.reset(arg_9_0)
	HuntingAnalyser.launchTime = g_clock.millis()
	HuntingAnalyser.session = 0
	HuntingAnalyser.startExp = 0
	HuntingAnalyser.rawXPGain = 0
	HuntingAnalyser.xpGain = 0
	HuntingAnalyser.xpHour = 0
	HuntingAnalyser.rawXpHour = 0
	HuntingAnalyser.loot = 0
	HuntingAnalyser.supplies = 0
	HuntingAnalyser.balance = 0
	HuntingAnalyser.damage = 0
	HuntingAnalyser.damageHour = 0
	HuntingAnalyser.healing = 0
	HuntingAnalyser.healingHour = 0
	HuntingAnalyser.killedMonsters = {}
	HuntingAnalyser.lootedItems = {}
	HuntingAnalyser.suppliesItems = {}
	HuntingAnalyser.healingTicks = {}
	HuntingAnalyser.damageTicks = {}
	HuntingAnalyser.lootedItemsName = {}

	HuntingAnalyser:updateWindow()
	g_game.resetExperienceData()
end

function HuntingAnalyser.setupStartExp(arg_10_0, arg_10_1)
	if HuntingAnalyser.startExp == 0 then
		HuntingAnalyser.launchTime = g_clock.millis()
		HuntingAnalyser.startExp = arg_10_1
	end
end

local function var_0_1(arg_11_0)
	local var_11_0 = HuntingAnalyser.session

	if var_11_0 == 0 then
		return 0
	end

	local var_11_1 = math.max(1, os.time() - var_11_0)

	if var_11_1 <= 0 then
		return 0
	end

	if var_11_1 < 3600 then
		return arg_11_0
	end

	local var_11_2 = arg_11_0 / var_11_1 * 3600

	return math.floor(var_11_2 + 0.5)
end

function HuntingAnalyser.updateWindow(arg_12_0, arg_12_1)
	if not HuntingAnalyser.window:isVisible() and not arg_12_1 then
		return
	end

	if not g_game.getLocalPlayer() then
		return
	end

	local var_12_0 = HuntingAnalyser.window.contentsPanel
	local var_12_1 = HuntingAnalyser.session

	if var_12_1 == 0 then
		var_12_0.session:setText("00:00h")
	else
		local var_12_2 = math.max(1, os.time() - var_12_1)
		local var_12_3 = math.floor(var_12_2 / 3600)
		local var_12_4 = math.floor(var_12_2 % 3600 / 60)
		local var_12_5 = string.format("%02d:%02dh", var_12_3, var_12_4)

		if var_12_5 ~= var_12_0.session:getText() then
			var_12_0.session:setText(var_12_5)
		end
	end

	local var_12_6 = HuntingAnalyser.xpGain

	if not var_12_0.xpGain.lastExperience or var_12_0.xpGain.lastExperience ~= var_12_6 then
		if var_12_6 > 1000000 then
			var_12_0.xpGain:setText(formatMoney(tokformat(var_12_6), ","))
		else
			var_12_0.xpGain:setText(formatMoney(var_12_6, ","))
		end

		var_12_0.xpGain.lastExperience = var_12_6
	end

	local var_12_7 = math.floor((g_clock.millis() - HuntingAnalyser.launchTime) / 1000)

	HuntingAnalyser.xpHour = g_game.getHuntingHourExperience()

	if HuntingAnalyser.xpHour ~= HuntingAnalyser.xpHour then
		HuntingAnalyser.xpHour = 0
	end

	if not var_12_0.xpHour.lastValue or var_12_0.xpHour.lastValue ~= HuntingAnalyser.xpHour then
		if HuntingAnalyser.xpHour > 10000000 then
			var_12_0.xpHour:setText(formatMoney(tokformat(HuntingAnalyser.xpHour), ","))
		else
			var_12_0.xpHour:setText(formatMoney(HuntingAnalyser.xpHour, ","))
		end

		var_12_0.xpHour.lastValue = HuntingAnalyser.xpHour
	end

	local var_12_8 = HuntingAnalyser.rawXPGain

	HuntingAnalyser.rawXpHour = g_game.getHuntingHourRawExperience()

	if not var_12_0.rawXpGain.lastValue or var_12_0.rawXpGain.lastValue ~= var_12_8 then
		if var_12_8 > 10000000 then
			var_12_0.rawXpGain:setText(formatMoney(tokformat(var_12_8), ","))
		else
			var_12_0.rawXpGain:setText(formatMoney(var_12_8, ","))
		end

		var_12_0.rawXpGain.lastValue = var_12_8
	end

	if not var_12_0.rawXpHour.lastValue or var_12_0.rawXpHour.lastValue ~= HuntingAnalyser.rawXpHour then
		if HuntingAnalyser.rawXpHour > 10000000 then
			var_12_0.rawXpHour:setText(formatMoney(tokformat(HuntingAnalyser.rawXpHour), ","))
		else
			var_12_0.rawXpHour:setText(formatMoney(HuntingAnalyser.rawXpHour, ","))
		end

		var_12_0.rawXpHour.lastValue = HuntingAnalyser.rawXpHour
	end

	if not var_12_0.loot.lastValue or var_12_0.loot.lastValue ~= HuntingAnalyser.loot then
		if HuntingAnalyser.loot > 1000000 then
			var_12_0.loot:setText(formatMoney(tokformat(HuntingAnalyser.loot), ","))
		else
			var_12_0.loot:setText(formatMoney(HuntingAnalyser.loot, ","))
		end

		var_12_0.loot.lastValue = HuntingAnalyser.loot
	end

	if not var_12_0.supplies.lastValue or var_12_0.supplies.lastValue ~= HuntingAnalyser.supplies then
		if HuntingAnalyser.supplies > 1000000 then
			var_12_0.supplies:setText(formatMoney(tokformat(HuntingAnalyser.supplies), ","))
		else
			var_12_0.supplies:setText(formatMoney(HuntingAnalyser.supplies, ","))
		end

		var_12_0.supplies.lastValue = HuntingAnalyser.supplies
	end

	HuntingAnalyser:checkBalance()

	if not var_12_0.balance.lastValue or var_12_0.balance.lastValue ~= HuntingAnalyser.balance then
		if HuntingAnalyser.balance > 1000000 then
			var_12_0.balance:setText(formatMoney(tokformat(HuntingAnalyser.balance), ","))
		else
			var_12_0.balance:setText(comma_value(HuntingAnalyser.balance))
		end

		var_12_0.balance.lastValue = HuntingAnalyser.balance
	end

	var_12_0.balance:setColor(HuntingAnalyser.balance >= 0 and "$var-text-cip-color-green" or "$var-text-cip-color-orange")

	if not var_12_0.damage.lastValue or var_12_0.damage.lastValue ~= HuntingAnalyser.damage then
		if HuntingAnalyser.damage > 1000000 then
			var_12_0.damage:setText(formatMoney(tokformat(HuntingAnalyser.damage), ","))
		else
			var_12_0.damage:setText(formatMoney(HuntingAnalyser.damage, ","))
		end

		var_12_0.damage.lastValue = HuntingAnalyser.damage
	end

	local var_12_9 = var_0_1(HuntingAnalyser.damage)

	if not var_12_0.damageHour.lastValue or var_12_0.damageHour.lastValue ~= var_12_9 then
		HuntingAnalyser.damageHour = var_12_9

		if HuntingAnalyser.damageHour > 1000000 then
			var_12_0.damageHour:setText(formatMoney(tokformat(HuntingAnalyser.damageHour), ","))
		else
			var_12_0.damageHour:setText(formatMoney(HuntingAnalyser.damageHour, ","))
		end

		var_12_0.damageHour.lastValue = HuntingAnalyser.damageHour
	end

	if not var_12_0.healing.lastValue or var_12_0.healing.lastValue ~= HuntingAnalyser.healing then
		if HuntingAnalyser.healing > 1000000 then
			var_12_0.healing:setText(formatMoney(tokformat(HuntingAnalyser.healing), ","))
		else
			var_12_0.healing:setText(formatMoney(HuntingAnalyser.healing, ","))
		end

		var_12_0.healing.lastValue = HuntingAnalyser.healing
	end

	local var_12_10 = var_0_0(HuntingAnalyser.healingTicks)

	if var_12_10 ~= var_12_10 or var_12_10 == math.huge or var_12_10 < 0 then
		var_12_10 = 0
	end

	HuntingAnalyser.healingHour = math.max(tonumber(HuntingAnalyser.healingHour) or 0, var_12_10)

	if not var_12_0.healHour.lastValue or var_12_0.healHour.lastValue ~= HuntingAnalyser.healingHour then
		if HuntingAnalyser.healingHour > 1000000 then
			var_12_0.healHour:setText(formatMoney(tokformat(HuntingAnalyser.healingHour), ","))
		else
			var_12_0.healHour:setText(formatMoney(HuntingAnalyser.healingHour, ","))
		end

		var_12_0.healHour.lastValue = HuntingAnalyser.healingHour
	end

	if table.empty(HuntingAnalyser.killedMonsters) then
		var_12_0.killedMonsters.monster:setText("None")
		var_12_0.killedMonsters.monster:setHeight(20)
		var_12_0.killedMonsters:setHeight(20)
	else
		local var_12_11 = {}

		for iter_12_0, iter_12_1 in pairs(HuntingAnalyser.killedMonsters) do
			var_12_11[#var_12_11 + 1] = string.format("%dx %s", iter_12_1, iter_12_0)
		end

		var_12_0.killedMonsters.monster:setText(table.concat(var_12_11, "\n"))
		var_12_0.killedMonsters.monster:setHeight(15 * #var_12_11)
		var_12_0.killedMonsters:setHeight(15 * #var_12_11)
	end

	if table.empty(HuntingAnalyser.lootedItemsName) then
		var_12_0.lootedItems.loot:setText("None")
		var_12_0.lootedItems.loot:setHeight(20)
		var_12_0.lootedItems:setHeight(20)
	else
		local var_12_12 = {}

		for iter_12_2, iter_12_3 in pairs(HuntingAnalyser.lootedItemsName) do
			var_12_12[#var_12_12 + 1] = string.format("%dx %s", iter_12_3, iter_12_2)
		end

		var_12_0.lootedItems.loot:setText(table.concat(var_12_12, "\n"))
		var_12_0.lootedItems.loot:setHeight(15 * #var_12_12)
		var_12_0.lootedItems:setHeight(15 * #var_12_12)
	end
end

function HuntingAnalyser.getLaunchTime(arg_13_0)
	return HuntingAnalyser.launchTime
end

function HuntingAnalyser.getSession(arg_14_0)
	return HuntingAnalyser.session
end

function HuntingAnalyser.getStartExp(arg_15_0)
	return HuntingAnalyser.startExp
end

function HuntingAnalyser.getRawXPGain(arg_16_0)
	return HuntingAnalyser.rawXPGain
end

function HuntingAnalyser.getXpGain(arg_17_0)
	return HuntingAnalyser.xpGain
end

function HuntingAnalyser.getXpHour(arg_18_0)
	return HuntingAnalyser.xpHour
end

function HuntingAnalyser.getLoot(arg_19_0)
	return HuntingAnalyser.loot
end

function HuntingAnalyser.getSupplies(arg_20_0)
	return HuntingAnalyser.supplies
end

function HuntingAnalyser.getBalance(arg_21_0)
	return HuntingAnalyser.balance
end

function HuntingAnalyser.getDamage(arg_22_0)
	return HuntingAnalyser.damage
end

function HuntingAnalyser.getDamageHour(arg_23_0)
	return HuntingAnalyser.damageHour
end

function HuntingAnalyser.getHealing(arg_24_0)
	return HuntingAnalyser.healing
end

function HuntingAnalyser.getHealingHour(arg_25_0)
	return HuntingAnalyser.healingHour
end

function HuntingAnalyser.getKilledMonsters(arg_26_0)
	return HuntingAnalyser.killedMonsters
end

function HuntingAnalyser.getLootedItems(arg_27_0)
	return HuntingAnalyser.lootedItems
end

function HuntingAnalyser.getSuppliesItems(arg_28_0)
	return HuntingAnalyser.suppliesItems
end

function HuntingAnalyser.getHealingTicks(arg_29_0)
	return HuntingAnalyser.healingTicks
end

function HuntingAnalyser.getDamageTicks(arg_30_0)
	return HuntingAnalyser.damageTicks
end

function HuntingAnalyser.setLaunchTime(arg_31_0, arg_31_1)
	HuntingAnalyser.launchTime = arg_31_1
end

function HuntingAnalyser.setSession(arg_32_0, arg_32_1)
	HuntingAnalyser.session = arg_32_1
end

function HuntingAnalyser.setStartExp(arg_33_0, arg_33_1)
	HuntingAnalyser.startExp = arg_33_1
end

function HuntingAnalyser.setRawXPGain(arg_34_0, arg_34_1)
	HuntingAnalyser.rawXPGain = arg_34_1
end

function HuntingAnalyser.setXpGain(arg_35_0, arg_35_1)
	HuntingAnalyser.xpGain = arg_35_1
end

function HuntingAnalyser.setXpHour(arg_36_0, arg_36_1)
	HuntingAnalyser.xpHour = arg_36_1
end

function HuntingAnalyser.setLoot(arg_37_0, arg_37_1)
	HuntingAnalyser.loot = arg_37_1
end

function HuntingAnalyser.setSupplies(arg_38_0, arg_38_1)
	HuntingAnalyser.supplies = arg_38_1
end

function HuntingAnalyser.setBalance(arg_39_0, arg_39_1)
	HuntingAnalyser.balance = arg_39_1
end

function HuntingAnalyser.setDamage(arg_40_0, arg_40_1)
	HuntingAnalyser.damage = arg_40_1
end

function HuntingAnalyser.setDamageHour(arg_41_0, arg_41_1)
	HuntingAnalyser.damageHour = arg_41_1
end

function HuntingAnalyser.setHealing(arg_42_0, arg_42_1)
	HuntingAnalyser.healing = arg_42_1
end

function HuntingAnalyser.setHealingHour(arg_43_0, arg_43_1)
	HuntingAnalyser.healingHour = arg_43_1
end

function HuntingAnalyser.setKilledMonsters(arg_44_0, arg_44_1)
	HuntingAnalyser.killedMonsters = arg_44_1
end

function HuntingAnalyser.setLootedItems(arg_45_0, arg_45_1)
	HuntingAnalyser.lootedItems = arg_45_1
end

function HuntingAnalyser.setSuppliesItems(arg_46_0, arg_46_1)
	HuntingAnalyser.suppliesItems = arg_46_1
end

function HuntingAnalyser.setHealingTicks(arg_47_0, arg_47_1)
	HuntingAnalyser.healingTicks = arg_47_1
end

function HuntingAnalyser.setDamageTicks(arg_48_0, arg_48_1)
	HuntingAnalyser.damageTicks = arg_48_1
end

function HuntingAnalyser.addRawXPGain(arg_49_0, arg_49_1)
	HuntingAnalyser.rawXPGain = HuntingAnalyser.rawXPGain + arg_49_1
end

function HuntingAnalyser.addXpGain(arg_50_0, arg_50_1)
	HuntingAnalyser.xpGain = HuntingAnalyser.xpGain + arg_50_1
end

function HuntingAnalyser.addLootedItems(arg_51_0, arg_51_1, arg_51_2)
	local var_51_0 = arg_51_1:getId()
	local var_51_1 = arg_51_1:getCount()
	local var_51_2 = HuntingAnalyser.lootedItems[var_51_0]

	if not var_51_2 then
		local var_51_3 = modules.game_cyclopedia.CyclopediaItems.getCurrentItemValue(arg_51_1)

		HuntingAnalyser.loot = HuntingAnalyser.loot + var_51_3 * var_51_1
		HuntingAnalyser.lootedItems[var_51_0] = {
			itemId = var_51_0,
			name = arg_51_2,
			count = var_51_1,
			price = var_51_3
		}
	else
		var_51_2.count = var_51_2.count + var_51_1
		HuntingAnalyser.loot = HuntingAnalyser.loot + var_51_2.price * var_51_1
	end

	if not HuntingAnalyser.lootedItemsName[arg_51_2] then
		HuntingAnalyser.lootedItemsName[arg_51_2] = 0
	end

	HuntingAnalyser.lootedItemsName[arg_51_2] = HuntingAnalyser.lootedItemsName[arg_51_2] + var_51_1
end

function HuntingAnalyser.addSuppliesItems(arg_52_0, arg_52_1)
	local var_52_0 = HuntingAnalyser.suppliesItems[arg_52_1]

	if not HuntingAnalyser.suppliesItems[arg_52_1] then
		local var_52_1 = Item.create(arg_52_1, 1)
		local var_52_2 = var_52_1:getDefaultBuyPrice()

		if var_52_2 == 0 then
			var_52_2 = var_52_1:getAverageMarketValue()
		end

		HuntingAnalyser.suppliesItems[arg_52_1] = {
			count = 0,
			price = var_52_2
		}
		var_52_0 = HuntingAnalyser.suppliesItems[arg_52_1]

		local var_52_3
	end

	var_52_0.count = var_52_0.count + 1
	HuntingAnalyser.supplies = HuntingAnalyser.supplies + var_52_0.price
end

function HuntingAnalyser.updateLootedItemValue(arg_53_0, arg_53_1, arg_53_2)
	local var_53_0 = HuntingAnalyser.lootedItems[arg_53_1]

	if not var_53_0 then
		return
	end

	local var_53_1 = var_53_0.price * var_53_0.count
	local var_53_2 = arg_53_2 * var_53_0.count

	HuntingAnalyser.loot = HuntingAnalyser.loot - var_53_1 + var_53_2
	var_53_0.price = arg_53_2
end

function HuntingAnalyser.checkBalance(arg_54_0)
	HuntingAnalyser.balance = HuntingAnalyser.loot + HuntingAnalyser.supplies * -1
end

function HuntingAnalyser.addHealing(arg_55_0, arg_55_1)
	HuntingAnalyser.healing = HuntingAnalyser.healing + arg_55_1
	HuntingAnalyser.healingTicks[#HuntingAnalyser.healingTicks + 1] = {
		amount = arg_55_1,
		tick = g_clock.millis()
	}
end

function HuntingAnalyser.addDealDamage(arg_56_0, arg_56_1)
	HuntingAnalyser.damage = HuntingAnalyser.damage + arg_56_1
	HuntingAnalyser.damageTicks[#HuntingAnalyser.damageTicks + 1] = {
		amount = arg_56_1,
		tick = g_clock.millis()
	}
end

function HuntingAnalyser.addMonsterKilled(arg_57_0, arg_57_1)
	if not HuntingAnalyser.killedMonsters[arg_57_1] then
		HuntingAnalyser.killedMonsters[arg_57_1] = 0
	end

	HuntingAnalyser.killedMonsters[arg_57_1] = HuntingAnalyser.killedMonsters[arg_57_1] + 1
end

local function var_0_2()
	local var_58_0 = math.max(1, os.time() - HuntingAnalyser.session)
	local var_58_1 = math.floor(var_58_0 / 3600)
	local var_58_2 = math.floor(var_58_0 % 3600 / 60)
	local var_58_3 = {}

	var_58_3[#var_58_3 + 1] = "Session data: From " .. os.date("%Y-%m-%d, %H:%M:%S", HuntingAnalyser.session) .. " to " .. os.date("%Y-%m-%d, %H:%M:%S")
	var_58_3[#var_58_3 + 1] = "Session: " .. string.format("%02d:%02dh", var_58_1, var_58_2)
	var_58_3[#var_58_3 + 1] = "Raw XP Gain: " .. format_thousand(HuntingAnalyser.rawXPGain)
	var_58_3[#var_58_3 + 1] = "XP Gain: " .. format_thousand(HuntingAnalyser.xpGain)
	var_58_3[#var_58_3 + 1] = "XP/h: " .. format_thousand(HuntingAnalyser.xpHour)
	var_58_3[#var_58_3 + 1] = "Raw XP/h: " .. format_thousand(HuntingAnalyser.rawXpHour)
	var_58_3[#var_58_3 + 1] = "Loot: " .. format_thousand(HuntingAnalyser.loot)
	var_58_3[#var_58_3 + 1] = "Supplies: " .. format_thousand(HuntingAnalyser.supplies)
	var_58_3[#var_58_3 + 1] = "Balance: " .. format_thousand(HuntingAnalyser.balance)
	var_58_3[#var_58_3 + 1] = "Damage: " .. format_thousand(HuntingAnalyser.damage)
	var_58_3[#var_58_3 + 1] = "Damage/h: " .. format_thousand(HuntingAnalyser.damageHour)
	var_58_3[#var_58_3 + 1] = "Healing: " .. format_thousand(HuntingAnalyser.healing)
	var_58_3[#var_58_3 + 1] = "Healing/h: " .. format_thousand(HuntingAnalyser.healingHour)

	if table.empty(HuntingAnalyser.killedMonsters) then
		var_58_3[#var_58_3 + 1] = "Killed Monsters: \n\tNone"
	else
		local var_58_4 = {}

		for iter_58_0, iter_58_1 in pairs(HuntingAnalyser.killedMonsters) do
			var_58_4[#var_58_4 + 1] = string.format("\t%dx %s", iter_58_1, iter_58_0)
		end

		var_58_3[#var_58_3 + 1] = "Killed Monsters: \n" .. table.concat(var_58_4, "\n")
	end

	if table.empty(HuntingAnalyser.lootedItemsName) then
		var_58_3[#var_58_3 + 1] = "Looted Items: \n\tNone"
	else
		local var_58_5 = {}

		for iter_58_2, iter_58_3 in pairs(HuntingAnalyser.lootedItemsName) do
			var_58_5[#var_58_5 + 1] = string.format("\t%dx %s", iter_58_3, iter_58_2)
		end

		var_58_3[#var_58_3 + 1] = "Looted Items: \n" .. table.concat(var_58_5, "\n")
	end

	return table.concat(var_58_3, "\n")
end

function HuntingAnalyser.clipboardData(arg_59_0)
	g_window.setClipboardText(var_0_2())
end

function HuntingAnalyser.saveToFile(arg_60_0)
	local var_60_0 = var_0_2()
	local var_60_1 = "Hunting_Session_" .. os.date("%Y-%m-%d", HuntingAnalyser.session) .. "_" .. numtostr(HuntingAnalyser.session / 1000) .. ".txt"

	g_resources.writeFileContents(var_60_1, var_60_0)
	modules.game_textmessage.displayStatusMessage(tr("Hunting Session data has been saved to location '%s'", var_60_1))
end

function HuntingAnalyser.saveToJson(arg_61_0)
	local var_61_0 = {
		Balance = formatMoney(HuntingAnalyser.balance, ","),
		Damage = formatMoney(HuntingAnalyser.damage, ","),
		DamageHour = formatMoney(HuntingAnalyser.damageHour, ","),
		Healing = formatMoney(HuntingAnalyser.healing, ","),
		HealingHour = formatMoney(HuntingAnalyser.healingHour, ","),
		KilledMonsters = {}
	}

	if not table.empty(HuntingAnalyser.killedMonsters) then
		for iter_61_0, iter_61_1 in pairs(HuntingAnalyser.killedMonsters) do
			var_61_0.KilledMonsters[#var_61_0.KilledMonsters + 1] = {
				Count = iter_61_1,
				Name = iter_61_0
			}
		end
	end

	var_61_0.Loot = formatMoney(HuntingAnalyser.loot, ",")
	var_61_0.LootedItems = {}

	if not table.empty(HuntingAnalyser.lootedItemsName) then
		for iter_61_2, iter_61_3 in pairs(HuntingAnalyser.lootedItemsName) do
			var_61_0.LootedItems[#var_61_0.LootedItems + 1] = {
				Count = iter_61_3,
				Name = iter_61_2
			}
		end
	end

	var_61_0.RawXPGain = formatMoney(HuntingAnalyser.rawXPGain, ",")
	var_61_0.SessionEnd = os.date("%Y-%m-%d, %H:%M:%S")

	local var_61_1 = math.max(1, os.time() - HuntingAnalyser.session)
	local var_61_2 = math.floor(var_61_1 / 3600)
	local var_61_3 = math.floor(var_61_1 % 3600 / 60)

	var_61_0.SessionLength = string.format("%02d:%02dh", var_61_2, var_61_3)
	var_61_0.SessionStart = os.date("%Y-%m-%d, %H:%M:%S", HuntingAnalyser.session)
	var_61_0.Supplies = formatMoney(HuntingAnalyser.supplies, ",")
	var_61_0.XPGain = formatMoney(HuntingAnalyser.xpGain, ",")
	var_61_0.XPGainHour = formatMoney(HuntingAnalyser.xpHour, ",")
	var_61_0.RawXPGainHour = formatMoney(HuntingAnalyser.rawXpHour, ",")

	local var_61_4 = "Hunting_Session_" .. os.date("%Y-%m-%d", HuntingAnalyser.session) .. "_" .. numtostr(HuntingAnalyser.session / 1000) .. ".json"
	local var_61_5, var_61_6 = pcall(function()
		return json.encode(var_61_0, 2)
	end)

	if not var_61_5 then
		return onError("Error while saving hunting analyzer profile settings. Data won't be saved. Details: " .. var_61_6)
	end

	if var_61_6:len() > 104857600 then
		return onError("Something went wrong, file is above 100MB, won't be saved")
	end

	g_resources.writeFileContents(var_61_4, var_61_6)
	modules.game_textmessage.displayStatusMessage(tr("Hunting Session data has been saved to location '%s'", var_61_4))
end

function HuntingAnalyser.setShowBaseXp(arg_63_0, arg_63_1)
	HuntingAnalyser.window.contentsPanel.rawXpLabel:setVisible(arg_63_1)
	HuntingAnalyser.window.contentsPanel.rawXpGain:setVisible(arg_63_1)

	HuntingAnalyser.showBaseXp = arg_63_1

	if HuntingAnalyser.showBaseXp then
		HuntingAnalyser.window.contentsPanel.xpGain:addAnchor(AnchorTop, "rawXpGain", AnchorBottom)
		HuntingAnalyser.window.contentsPanel.xpLabel:addAnchor(AnchorTop, "rawXpLabel", AnchorBottom)
	else
		HuntingAnalyser.window.contentsPanel.xpGain:addAnchor(AnchorTop, "session", AnchorBottom)
		HuntingAnalyser.window.contentsPanel.xpLabel:addAnchor(AnchorTop, "sessionLabel", AnchorBottom)
	end

	HuntingAnalyser.window.contentsPanel.rawXpHourLabel:setVisible(arg_63_1)
	HuntingAnalyser.window.contentsPanel.rawXpHour:setVisible(arg_63_1)

	if HuntingAnalyser.showBaseXp then
		HuntingAnalyser.window.contentsPanel.xpHour:addAnchor(AnchorTop, "rawXpHour", AnchorBottom)
		HuntingAnalyser.window.contentsPanel.xpHourLabel:addAnchor(AnchorTop, "rawXpHourLabel", AnchorBottom)
	else
		HuntingAnalyser.window.contentsPanel.xpHour:addAnchor(AnchorTop, "xpGain", AnchorBottom)
		HuntingAnalyser.window.contentsPanel.xpHourLabel:addAnchor(AnchorTop, "xpLabel", AnchorBottom)
	end
end

function HuntingAnalyser.loadConfigJson(arg_64_0)
	local var_64_0 = g_game.getLocalPlayer()

	if not var_64_0 then
		return
	end

	HuntingAnalyser.showBaseXp = false

	local var_64_1 = "/characterdata/" .. var_64_0:getId() .. "/huntingsessionanalyser.json"

	if g_resources.fileExists(var_64_1) then
		local var_64_2, var_64_3 = pcall(function()
			return json.decode(g_resources.readFileContents(var_64_1))
		end)

		if not var_64_2 then
			return g_logger.error("Error while reading characterdata file. Details: " .. var_64_3)
		end

		HuntingAnalyser.showBaseXp = var_64_3.showBaseXp
	end

	HuntingAnalyser:setShowBaseXp(HuntingAnalyser.showBaseXp)
end

function HuntingAnalyser.saveConfigJson(arg_66_0)
	local var_66_0 = {
		showBaseXp = HuntingAnalyser.showBaseXp
	}

	if not LoadedPlayer:isLoaded() then
		return
	end

	local var_66_1 = "/characterdata/" .. LoadedPlayer:getId() .. "/huntingsessionanalyser.json"
	local var_66_2, var_66_3 = pcall(function()
		return json.encode(var_66_0, 2)
	end)

	if not var_66_2 then
		return g_logger.error("Error while saving profile HuntingAnalyzer. Data won't be saved. Details: " .. var_66_3)
	end

	if var_66_3:len() > 104857600 then
		return g_logger.error("Something went wrong, file is above 100MB, won't be saved")
	end

	g_resources.writeFileContents(var_66_1, var_66_3)
end
