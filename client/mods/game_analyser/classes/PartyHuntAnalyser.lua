if not PartyHuntAnalyser then
	PartyHuntAnalyser = {
		leader = false,
		balance = 0,
		supplies = 0,
		loot = 0,
		leaderID = 0,
		lootType = 0,
		session = 0,
		launchTime = 0,
		membersData = {},
		membersName = {}
	}
	PartyHuntAnalyser.__index = PartyHuntAnalyser
end

local var_0_0 = false

function PartyHuntAnalyser.create()
	PartyHuntAnalyser.launchTime = g_clock.millis()
	PartyHuntAnalyser.session = 0
	PartyHuntAnalyser.lootType = PriceTypeEnum.Market
	PartyHuntAnalyser.leaderID = 0
	PartyHuntAnalyser.leader = false
	PartyHuntAnalyser.loot = 0
	PartyHuntAnalyser.supplies = 0
	PartyHuntAnalyser.balance = 0
	PartyHuntAnalyser.event = nil
	PartyHuntAnalyser.membersData = {}
	PartyHuntAnalyser.membersName = {}
	PartyHuntAnalyser.window = openedWindows.partyButton
end

function PartyHuntAnalyser.startEvent(arg_2_0)
	PartyHuntAnalyser.session = 0

	if PartyHuntAnalyser.event then
		PartyHuntAnalyser.event:cancel()
	end
end

function PartyHuntAnalyser.reset(arg_3_0)
	PartyHuntAnalyser.launchTime = g_clock.millis()
	PartyHuntAnalyser.session = 0
	PartyHuntAnalyser.lootType = PriceTypeEnum.Market
	PartyHuntAnalyser.leaderID = 0
	PartyHuntAnalyser.leader = false
	PartyHuntAnalyser.loot = 0
	PartyHuntAnalyser.supplies = 0
	PartyHuntAnalyser.balance = 0
	PartyHuntAnalyser.membersData = {}
	PartyHuntAnalyser.membersName = {}

	if PartyHuntAnalyser.event then
		PartyHuntAnalyser.event:cancel()
	end

	PartyHuntAnalyser.window:getChildById("contentsPanel").party:destroyChildren()
	PartyHuntAnalyser:updateWindow(true, true)
end

function PartyHuntAnalyser.updateWindow(arg_4_0, arg_4_1, arg_4_2)
	if not PartyHuntAnalyser.window:isVisible() and not arg_4_2 then
		return
	end

	local var_4_0 = PartyHuntAnalyser.window.contentsPanel

	var_4_0.lootType:setText(PartyHuntAnalyser.lootType == PriceTypeEnum.Market and "Market" or "Leader")

	local var_4_1 = math.max(1, PartyHuntAnalyser.session)
	local var_4_2 = math.floor(var_4_1 / 3600)
	local var_4_3 = math.floor(var_4_1 % 3600 / 60)

	var_4_0.session:setText(string.format("%02d:%02dh", var_4_2, var_4_3))

	if not arg_4_1 then
		return
	end

	local var_4_4 = 0
	local var_4_5 = 0
	local var_4_6 = 0

	for iter_4_0, iter_4_1 in pairs(PartyHuntAnalyser.membersData) do
		local var_4_7 = var_4_0.party:getChildById(iter_4_0)

		if not var_4_7 then
			if iter_4_0 == PartyHuntAnalyser.leaderID then
				var_4_7 = g_ui.createWidget("LeaderInfo", var_4_0.party)
			else
				var_4_7 = g_ui.createWidget("Info", var_4_0.party)
			end
		end

		var_4_6 = var_4_6 + 1
		var_4_4 = var_4_4 + iter_4_1[1]
		var_4_5 = var_4_5 + iter_4_1[2]

		local var_4_8 = iter_4_1[1] - iter_4_1[2]
		local var_4_9 = PartyHuntAnalyser.membersName[iter_4_0] or "Unknow"

		var_4_7.name:setText(var_4_9)

		if not iter_4_1[5] then
			var_4_7.name:setColor("$var-cip-inactive-color")
		end

		var_4_7.balance:setText(comma_value(var_4_8))
		var_4_7.balance:setColor(var_4_8 >= 0 and "$var-text-cip-color-green" or "$var-text-cip-color-orange")
		var_4_7.damage:setText(comma_value(iter_4_1[3]))
		var_4_7.healing:setText(comma_value(iter_4_1[4]))
		var_4_7:setId(iter_4_0)

		local var_4_10 = {}

		setStringColor(var_4_10, tr("Loot: %s ", comma_value(iter_4_1[1])), "#3f3f3f")
		setStringColor(var_4_10, "$\n", "yellow")
		setStringColor(var_4_10, tr("Supplies: %s ", comma_value(iter_4_1[2])), "#3f3f3f")
		setStringColor(var_4_10, "$\n", "yellow")
		setStringColor(var_4_10, tr("Balance: %s ", comma_value(var_4_8)), "#3f3f3f")
		setStringColor(var_4_10, "$", "yellow")
		var_4_7.balance:setTooltip(var_4_10)
	end

	var_4_0.party:setHeight(40 + var_4_6 * 61)

	local var_4_11 = var_4_4 - var_4_5

	PartyHuntAnalyser.loot = var_4_4
	PartyHuntAnalyser.supplies = var_4_5
	PartyHuntAnalyser.balance = var_4_11

	var_4_0.loot:setText(formatMoney(var_4_4, ","))
	var_4_0.supplies:setText(formatMoney(var_4_5, ","))
	var_4_0.balance:setText(comma_value(var_4_11))
	var_4_0.balance:setColor(var_4_11 >= 0 and "$var-text-cip-color-green" or "$var-text-cip-color-orange")
end

function PartyHuntAnalyser.onPartyAnalyzer(arg_5_0, arg_5_1, arg_5_2, arg_5_3, arg_5_4, arg_5_5)
	PartyHuntAnalyser.session = arg_5_1
	PartyHuntAnalyser.leaderID = arg_5_2
	PartyHuntAnalyser.lootType = arg_5_3
	PartyHuntAnalyser.membersData = arg_5_4
	PartyHuntAnalyser.membersName = arg_5_5

	if PartyHuntAnalyser.event then
		PartyHuntAnalyser.event:cancel()
	end

	PartyHuntAnalyser.event = cycleEvent(function()
		if not g_game.isOnline() then
			return
		end

		PartyHuntAnalyser.session = PartyHuntAnalyser.session + 1

		PartyHuntAnalyser:updateWindow(false)
	end, 1000)

	PartyHuntAnalyser:updateWindow(true)

	PartyHuntAnalyser.leader = g_game.getLocalPlayer():getId() == arg_5_2
end

function getLeaderLootType()
	return PartyHuntAnalyser.lootType
end

function isLeaderParty()
	local var_8_0 = g_game.getLocalPlayer()

	return table.contains({
		ShieldYellow,
		ShieldYellowSharedExp,
		ShieldYellowNoSharedExpBlink
	}, var_8_0:getShield())
end

function onPartyHuntExtra(arg_9_0)
	if cancelNextRelease then
		cancelNextRelease = false

		return false
	end

	local var_9_0 = g_game.getLocalPlayer()

	if not var_9_0 then
		return false
	end

	local var_9_1 = g_ui.createWidget("PopupMenu")

	var_9_1:setGameMenu(true)

	if table.contains({
		ShieldYellow,
		ShieldYellowSharedExp,
		ShieldYellowNoSharedExpBlink
	}, var_9_0:getShield()) then
		local var_9_2 = PartyHuntAnalyser.lootType == PriceTypeEnum.Market and "Leader" or "Market"

		var_9_1:addOption(tr("Reset Data of Current Party Session"), function()
			g_game.sendPartyResetSession()
		end)
		var_9_1:addOption(tr("Use %s Prices", var_9_2), function()
			g_game.sendPartyLootType(PartyHuntAnalyser.lootType == PriceTypeEnum.Market and PriceTypeEnum.Leader or PriceTypeEnum.Market)

			if PartyHuntAnalyser.lootType == PriceTypeEnum.Market then
				modules.game_cyclopedia.CyclopediaItems.sendPartyLootItems()
			end
		end)
		var_9_1:addSeparator()
	elseif var_9_0:getShield() == ShieldNone then
		var_9_1:addOption(tr("Reset Data of Last Session"), function()
			PartyHuntAnalyser:reset()
			PartyHuntAnalyser:startEvent()
		end)
	end

	var_9_1:addOption(tr("Copy to Clipboard"), function()
		PartyHuntAnalyser:clipboardData()
	end)
	var_9_1:addOption(tr("Copy to LootSplitter"), function()
		PartyHuntAnalyser:lootSplitter()
	end)
	var_9_1:display(arg_9_0)

	return true
end

local function var_0_1()
	local var_15_0 = math.max(1, PartyHuntAnalyser.session)
	local var_15_1 = math.floor(var_15_0 / 3600)
	local var_15_2 = math.floor(var_15_0 % 3600 / 60)
	local var_15_3 = {}

	if PartyHuntAnalyser.session > 0 then
		var_15_3[#var_15_3 + 1] = "Session data: From " .. os.date("%Y-%m-%d, %H:%M:%S", os.time() - PartyHuntAnalyser.session) .. " to " .. os.date("%Y-%m-%d, %H:%M:%S")
	end

	var_15_3[#var_15_3 + 1] = "Session: " .. string.format("%02d:%02dh", var_15_1, var_15_2)
	var_15_3[#var_15_3 + 1] = "Loot Type: " .. (PartyHuntAnalyser.lootType ~= PriceTypeEnum.Market and "Leader" or "Market")
	var_15_3[#var_15_3 + 1] = "Loot: " .. comma_value(PartyHuntAnalyser.loot)
	var_15_3[#var_15_3 + 1] = "Supplies: " .. comma_value(PartyHuntAnalyser.supplies)
	var_15_3[#var_15_3 + 1] = "Balance: " .. comma_value(PartyHuntAnalyser.balance)

	for iter_15_0, iter_15_1 in pairs(PartyHuntAnalyser.membersData) do
		local var_15_4 = PartyHuntAnalyser.membersName[iter_15_0] or "Unknow"

		var_15_3[#var_15_3 + 1] = var_15_4 .. (iter_15_0 == PartyHuntAnalyser.leaderID and " (Leader)" or "")
		var_15_3[#var_15_3 + 1] = "\tLoot: " .. comma_value(iter_15_1[1])
		var_15_3[#var_15_3 + 1] = "\tSupplies: " .. comma_value(iter_15_1[2])
		var_15_3[#var_15_3 + 1] = "\tBalance: " .. comma_value(iter_15_1[1] - iter_15_1[2])
		var_15_3[#var_15_3 + 1] = "\tDamage: " .. comma_value(iter_15_1[3])
		var_15_3[#var_15_3 + 1] = "\tHealing: " .. comma_value(iter_15_1[4])
	end

	return table.concat(var_15_3, "\n")
end

function PartyHuntAnalyser.clipboardData(arg_16_0)
	g_window.setClipboardText(var_0_1())
end

function PartyHuntAnalyser.lootSplitter(arg_17_0)
	modules.game_lootsplitter.lootsplitter.contentPanel:getChildById("huntLogContent"):setText(var_0_1())
	modules.game_lootsplitter.onGenerateButtonClick()
	modules.game_lootsplitter.show(true)
end

function onShieldChange(arg_18_0, arg_18_1)
	if arg_18_0 == g_game.getLocalPlayer() then
		if table.contains({
			ShieldYellow,
			ShieldYellowSharedExp,
			ShieldYellowNoSharedExpBlink
		}, arg_18_1) and not var_0_0 then
			PartyHuntAnalyser.leader = true
			var_0_0 = true

			g_game.doThing(false)
			g_game.sendPartyLootPrice({})
			g_game.doThing(true)
		elseif arg_18_1 == 0 and var_0_0 then
			PartyHuntAnalyser.leader = false
			var_0_0 = false
			PartyHuntAnalyser.session = 0

			if PartyHuntAnalyser.event then
				PartyHuntAnalyser.event:cancel()
			end
		end
	end
end

function onPartyMembersChange(arg_19_0, arg_19_1)
	if #arg_19_1 == 0 then
		PartyHuntAnalyser:reset()

		local var_19_0 = PartyHuntAnalyser.window.contentsPanel

		if var_19_0 then
			var_19_0.party:destroyChildren()
			var_19_0.party:setHeight(61)
		end
	end
end
