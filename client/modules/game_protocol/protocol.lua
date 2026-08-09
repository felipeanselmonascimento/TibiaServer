local var_0_0
local var_0_1 = {
	UpdateCoinBalance = 223,
	isUpdateCoinBalance = 242,
	SpecialContainer = 42,
	KillTracker = 209,
	UpdateSupplyTracker = 206,
	UpdateTrackerAnalyzer = 204,
	UpdateLootTracker = 207,
	OpenStashSupply = 41,
	BestiaryTrackerTab = 185,
	BestiaryTracker = 217,
	BestiaryCharmsData = 216,
	BestiaryMonsterData = 215,
	BestiaryOverview = 214,
	BestiaryData = 213,
	RestingAreaState = 169,
	DailyRewardHistory = 229,
	DailyRewardBasic = 228,
	CloseRewardWall = 227,
	OpenRewardWall = 226,
	DailyRewardCollectionState = 222,
	TeamFinderLeader = 44,
	TeamFinderList = 45,
	Inspection = 118,
	Highscores = 177,
	Tutorial = 220,
	CyclopediaCharacterInfo = 218,
	TournamentLeaderBoard = 197,
	LootContainer = 192,
	LootStats = 207,
	ClientCheck = 99,
	GameNews = 152,
	PartyAnalyzer = 43
}
local var_0_2 = 1
local var_0_3 = 2
local var_0_4 = 3
local var_0_5 = 4
local var_0_6 = 1
local var_0_7 = 1
local var_0_8 = 2
local var_0_9 = 1
local var_0_10 = 2
local var_0_11 = 3

function init()
	connect(g_game, {
		onEnterGame = registerProtocol,
		onPendingGame = registerProtocol,
		onGameEnd = unregisterProtocol
	})

	if g_game.isOnline() then
		registerProtocol()
	end
end

function terminate()
	disconnect(g_game, {
		onEnterGame = registerProtocol,
		onPendingGame = registerProtocol,
		onGameEnd = unregisterProtocol
	})
	unregisterProtocol()
end

function registerProtocol()
	if var_0_0 ~= nil or not g_game.getFeature(GameTibia12Protocol) then
		return
	end

	var_0_0 = {}

	registerOpcode(var_0_1.TeamFinderLeader, function(arg_4_0, arg_4_1)
		if arg_4_1:getU8() > 0 then
			return
		end

		arg_4_1:getU16()
		arg_4_1:getU16()
		arg_4_1:getU8()
		arg_4_1:getU16()
		arg_4_1:getU16()
		arg_4_1:getU32()

		local var_4_0 = arg_4_1:getU8()

		arg_4_1:getU16()

		if var_4_0 == 2 then
			arg_4_1:getU16()
		end

		local var_4_1 = arg_4_1:getU16()

		for iter_4_0 = 1, var_4_1 do
			arg_4_1:getU32()
			arg_4_1:getString()
			arg_4_1:getU16()
			arg_4_1:getU8()
			arg_4_1:getU8()
		end
	end)
	registerOpcode(var_0_1.TeamFinderList, function(arg_5_0, arg_5_1)
		arg_5_1:getU8()

		local var_5_0 = arg_5_1:getU32()

		for iter_5_0 = 1, var_5_0 do
			arg_5_1:getU32()
			arg_5_1:addString()
			arg_5_1:getU16()
			arg_5_1:getU16()
			arg_5_1:getU8()
			arg_5_1:getU16()
			arg_5_1:getU16()
			arg_5_1:getU32()

			local var_5_1 = arg_5_1:getU8()

			arg_5_1:getU16()

			if var_5_1 == 2 then
				arg_5_1:getU16()
			end

			arg_5_1:getU8()
		end
	end)
	registerOpcode(var_0_1.Inspection, function(arg_6_0, arg_6_1)
		local var_6_0 = arg_6_1:getU8()

		if g_game.getProtocolVersion() >= 1230 then
			arg_6_1:getU8()
		end

		local var_6_1 = arg_6_1:getU8()

		for iter_6_0 = 1, var_6_1 do
			if var_6_0 > 0 then
				arg_6_1:getU8()
			end

			arg_6_1:getString()
			readAddItem(arg_6_1)

			local var_6_2 = arg_6_1:getU8()

			for iter_6_1 = 1, var_6_2 do
				arg_6_1:getU16()
			end

			local var_6_3 = arg_6_1:getU8()

			for iter_6_2 = 1, var_6_3 do
				arg_6_1:getString()
				arg_6_1:getString()
			end
		end

		if var_6_0 > 0 then
			arg_6_1:getString()

			if arg_6_1:getU16() ~= 0 then
				arg_6_1:getU8()
				arg_6_1:getU8()
				arg_6_1:getU8()
				arg_6_1:getU8()
				arg_6_1:getU8()
			else
				arg_6_1:getU16()
			end

			local var_6_4 = arg_6_1:getU8()

			for iter_6_3 = 1, var_6_4 do
				arg_6_1:getString()
				arg_6_1:getString()
			end
		end
	end)
	registerOpcode(var_0_1.Highscores, function(arg_7_0, arg_7_1)
		arg_7_1:getU8()

		local var_7_0 = arg_7_1:getU8()

		for iter_7_0 = 1, var_7_0 do
			arg_7_1:getString()
		end

		arg_7_1:getString()

		local var_7_1 = arg_7_1:getU8()

		for iter_7_1 = 1, var_7_1 do
			arg_7_1:getU32()
			arg_7_1:getString()
		end

		arg_7_1:getU32()

		local var_7_2 = arg_7_1:getU8()

		for iter_7_2 = 1, var_7_2 do
			arg_7_1:getU8()
			arg_7_1:getString()
		end

		arg_7_1:getU8()
		arg_7_1:getU16()
		arg_7_1:getU16()

		local var_7_3 = arg_7_1:getU8()

		for iter_7_3 = 1, var_7_3 do
			arg_7_1:getU32()
			arg_7_1:getString()
			arg_7_1:getString()
			arg_7_1:getU8()
			arg_7_1:getString()
			arg_7_1:getU16()
			arg_7_1:getU8()
			arg_7_1:getU64()
		end

		arg_7_1:getU8()
		arg_7_1:getU8()
		arg_7_1:getU8()
		arg_7_1:getU32()
	end)
	registerOpcode(var_0_1.Tutorial, function(arg_8_0, arg_8_1)
		arg_8_1:getU8()
	end)
	registerOpcode(var_0_1.CyclopediaCharacterInfo, function(arg_9_0, arg_9_1)
		local var_9_0 = arg_9_1:getU8()

		if g_game.getProtocolVersion() >= 1215 and arg_9_1:getU8() > 0 then
			-- block empty
		end

		if var_9_0 == 0 then
			arg_9_1:getString()
			arg_9_1:getString()
			arg_9_1:getU16()

			if arg_9_1:getU16() ~= 0 then
				arg_9_1:getU8()
				arg_9_1:getU8()
				arg_9_1:getU8()
				arg_9_1:getU8()
				arg_9_1:getU8()
			else
				arg_9_1:getU16()
			end

			arg_9_1:getU8()

			if g_game.getProtocolVersion() >= 1220 then
				arg_9_1:getU8()
				arg_9_1:getString()
			end
		elseif var_9_0 == 1 then
			arg_9_1:getU64()
			arg_9_1:getU16()
			arg_9_1:getU8()
			arg_9_1:getU16()
			arg_9_1:getU32()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU8()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU8()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU32()
			arg_9_1:getU32()
			arg_9_1:getU32()

			local var_9_1 = arg_9_1:getU8()

			for iter_9_0 = 1, var_9_1 do
				arg_9_1:getU8()
				arg_9_1:getU16()
				arg_9_1:getU16()
				arg_9_1:getU16()
				arg_9_1:getU16()
			end

			if g_game.getProtocolVersion() < 1215 then
				arg_9_1:getU16()
				arg_9_1:getString()
				arg_9_1:getString()
				arg_9_1:getU16()

				if arg_9_1:getU16() ~= 0 then
					arg_9_1:getU8()
					arg_9_1:getU8()
					arg_9_1:getU8()
					arg_9_1:getU8()
					arg_9_1:getU8()
				else
					arg_9_1:getU16()
				end
			end
		elseif var_9_0 == 2 then
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU16()
			arg_9_1:getU8()
			arg_9_1:getU8()
			arg_9_1:getU16()
			arg_9_1:getU8()
			arg_9_1:getU8()
			arg_9_1:getU8()
			arg_9_1:getU16()
			arg_9_1:getU16()

			local var_9_2 = arg_9_1:getU8()

			for iter_9_1 = 1, var_9_2 do
				arg_9_1:getU8()
				arg_9_1:getU8()
			end
		elseif var_9_0 == 3 then
			arg_9_1:getU16()
			arg_9_1:getU16()

			local var_9_3 = arg_9_1:getU16()

			for iter_9_2 = 1, var_9_3 do
				arg_9_1:getU32()
				arg_9_1:getString()
			end
		elseif var_9_0 == 4 then
			arg_9_1:getU16()
			arg_9_1:getU16()

			local var_9_4 = arg_9_1:getU16()

			for iter_9_3 = 1, var_9_4 do
				arg_9_1:getU32()
				arg_9_1:getString()
				arg_9_1:getU8()
			end
		elseif var_9_0 == 5 then
			arg_9_1:getU16()
			arg_9_1:getU16()

			local var_9_5 = arg_9_1:getU16()

			for iter_9_4 = 1, var_9_5 do
				arg_9_1:getU16()
				arg_9_1:getU32()

				if arg_9_1:getU8() > 0 then
					arg_9_1:getString()
					arg_9_1:getString()
					arg_9_1:getU8()
				end
			end
		elseif var_9_0 == 6 then
			local var_9_6 = arg_9_1:getU16()

			for iter_9_5 = 1, var_9_6 do
				arg_9_1:getU16()
				arg_9_1:getU32()
			end
		elseif var_9_0 == 7 then
			local var_9_7 = arg_9_1:getU16()

			for iter_9_6 = 1, var_9_7 do
				arg_9_1:getU16()
				arg_9_1:getString()
				arg_9_1:getU8()
				arg_9_1:getU8()
				arg_9_1:getU32()
			end

			arg_9_1:getU8()
			arg_9_1:getU8()
			arg_9_1:getU8()
			arg_9_1:getU8()

			local var_9_8 = arg_9_1:getU16()

			for iter_9_7 = 1, var_9_8 do
				arg_9_1:getU16()
				arg_9_1:getString()
				arg_9_1:getU8()
				arg_9_1:getU8()
				arg_9_1:getU32()
			end

			if g_game.getProtocolVersion() >= 1260 then
				arg_9_1:getU8()
				arg_9_1:getU8()
				arg_9_1:getU8()
				arg_9_1:getU8()
			end
		elseif var_9_0 == 8 then
			arg_9_1:getU32()
			arg_9_1:getU32()

			local var_9_9 = arg_9_1:getU8()

			for iter_9_8 = 1, var_9_9 do
				arg_9_1:getString()
				arg_9_1:getU8()
			end

			arg_9_1:getU8()
			arg_9_1:getU8()
			arg_9_1:getU8()
			arg_9_1:getU8()
			arg_9_1:getU8()

			local var_9_10 = arg_9_1:getU8()

			for iter_9_9 = 1, var_9_10 do
				arg_9_1:getU8()
			end

			local var_9_11 = arg_9_1:getU8()

			for iter_9_10 = 1, var_9_11 do
				arg_9_1:getU8()
			end

			arg_9_1:getU16()
		elseif var_9_0 == 9 then
			local var_9_12 = arg_9_1:getU8()

			for iter_9_11 = 1, var_9_12 do
				arg_9_1:getU8()
				arg_9_1:getString()
				readAddItem(arg_9_1)

				local var_9_13 = arg_9_1:getU8()

				for iter_9_12 = 1, var_9_13 do
					arg_9_1:getU16()
				end

				local var_9_14 = arg_9_1:getU8()

				for iter_9_13 = 1, var_9_14 do
					arg_9_1:getString()
					arg_9_1:getString()
				end
			end

			arg_9_1:getString()

			if arg_9_1:getU16() ~= 0 then
				arg_9_1:getU8()
				arg_9_1:getU8()
				arg_9_1:getU8()
				arg_9_1:getU8()
				arg_9_1:getU8()
			else
				arg_9_1:getU16()
			end

			local var_9_15 = arg_9_1:getU8()

			for iter_9_14 = 1, var_9_15 do
				arg_9_1:getString()
				arg_9_1:getString()
			end
		elseif var_9_0 == 10 then
			if arg_9_1:getU8() > 0 then
				arg_9_1:getU8()
				arg_9_1:getU8()
				arg_9_1:getString()

				local var_9_16 = arg_9_1:getU8()

				for iter_9_15 = 1, var_9_16 do
					arg_9_1:getU32()
					arg_9_1:getString()
				end
			end
		elseif var_9_0 == 11 then
			arg_9_1:getU8()

			local var_9_17 = arg_9_1:getU8()

			for iter_9_16 = 1, var_9_17 do
				arg_9_1:getU8()
				arg_9_1:getString()
				arg_9_1:getString()
				arg_9_1:getU8()
				arg_9_1:getU8()
			end
		end
	end)
	registerOpcode(var_0_1.TournamentLeaderBoard, function(arg_10_0, arg_10_1)
		arg_10_1:getU16()

		local var_10_0 = arg_10_1:getU8()

		for iter_10_0 = 1, var_10_0 do
			arg_10_1:getString()
		end

		arg_10_1:getString()
		arg_10_1:getU16()
		arg_10_1:getU16()
		arg_10_1:getU16()

		local var_10_1 = arg_10_1:getU8()

		for iter_10_1 = 1, var_10_1 do
			arg_10_1:getU32()
			arg_10_1:getU32()
			arg_10_1:getString()
			arg_10_1:getU8()
			arg_10_1:getU64()
			arg_10_1:getU8()
			arg_10_1:getU8()
		end

		arg_10_1:getU8()
		arg_10_1:getString()
	end)
	registerOpcode(var_0_1.LootContainer, function(arg_11_0, arg_11_1)
		arg_11_1:getU8()

		local var_11_0 = arg_11_1:getU8()

		for iter_11_0 = 1, var_11_0 do
			arg_11_1:getU8()
			arg_11_1:getU16()
		end
	end)
	registerOpcode(var_0_1.LootStats, function(arg_12_0, arg_12_1)
		readAddItem(arg_12_1)
		arg_12_1:getString()
	end)
	registerOpcode(var_0_1.ClientCheck, function(arg_13_0, arg_13_1)
		local var_13_0 = arg_13_1:getU32()

		for iter_13_0 = 1, var_13_0 do
			arg_13_1:getU8()
		end
	end)
	registerOpcode(var_0_1.GameNews, function(arg_14_0, arg_14_1)
		arg_14_1:getU32()
		arg_14_1:getU8()
	end)
	registerOpcode(var_0_1.PartyAnalyzer, function(arg_15_0, arg_15_1)
		arg_15_1:getU32()
		arg_15_1:getU32()
		arg_15_1:getU8()

		local var_15_0 = arg_15_1:getU8()

		for iter_15_0 = 1, var_15_0 do
			arg_15_1:getU32()
			arg_15_1:getU8()
			arg_15_1:getU64()
			arg_15_1:getU64()
			arg_15_1:getU64()
			arg_15_1:getU64()
		end

		arg_15_1:getU8()

		local var_15_1 = arg_15_1:getU8()

		for iter_15_1 = 1, var_15_1 do
			arg_15_1:getU32()
			arg_15_1:getString()
		end
	end)
	registerOpcode(var_0_1.UpdateCoinBalance, function(arg_16_0, arg_16_1)
		arg_16_1:getU8()
		arg_16_1:getU32()
		arg_16_1:getU32()

		if g_game.getProtocolVersion() >= 1220 then
			arg_16_1:getU32()
			arg_16_1:getU32()
		end
	end)
	registerOpcode(var_0_1.isUpdateCoinBalance, function(arg_17_0, arg_17_1)
		arg_17_1:getU8()
	end)
	registerOpcode(var_0_1.SpecialContainer, function(arg_18_0, arg_18_1)
		local var_18_0 = arg_18_1:getU8()
		local var_18_1 = arg_18_1:getU8()
	end)
	registerOpcode(var_0_1.KillTracker, function(arg_19_0, arg_19_1)
		arg_19_1:getString()
		arg_19_1:getU16()
		arg_19_1:getU8()
		arg_19_1:getU8()
		arg_19_1:getU8()
		arg_19_1:getU8()
		arg_19_1:getU8()

		local var_19_0 = arg_19_1:getU8()

		if var_19_0 > 0 then
			for iter_19_0 = 1, var_19_0 do
				readAddItem(arg_19_1)
			end
		end
	end)
	registerOpcode(var_0_1.UpdateSupplyTracker, function(arg_20_0, arg_20_1)
		arg_20_1:getU16()
	end)
	registerOpcode(var_0_1.UpdateTrackerAnalyzer, function(arg_21_0, arg_21_1)
		local var_21_0 = arg_21_1:getU8()

		arg_21_1:getU32()

		if var_21_0 > 0 then
			arg_21_1:getU8()

			if var_21_0 > 1 then
				arg_21_1:getString()
			end
		end
	end)
	registerOpcode(var_0_1.UpdateLootTracker, function(arg_22_0, arg_22_1)
		readAddItem(arg_22_1)
		arg_22_1:getString()
	end)
	registerOpcode(var_0_1.OpenStashSupply, function(arg_23_0, arg_23_1)
		local var_23_0 = arg_23_1:getU16()

		for iter_23_0 = 1, var_23_0 do
			arg_23_1:getU16()
			arg_23_1:getU32()
		end

		arg_23_1:getU16()
	end)
	registerOpcode(var_0_1.OpenRewardWall, function(arg_24_0, arg_24_1)
		arg_24_1:getU8()
		arg_24_1:getU32()
		arg_24_1:getU8()

		if arg_24_1:getU8() > 0 then
			arg_24_1:getString()
		end

		arg_24_1:getU32()
		arg_24_1:getU16()
		arg_24_1:getU16()
	end)
	registerOpcode(var_0_1.CloseRewardWall, function(arg_25_0, arg_25_1)
		return
	end)
	registerOpcode(var_0_1.DailyRewardBasic, function(arg_26_0, arg_26_1)
		local var_26_0 = arg_26_1:getU8()

		for iter_26_0 = 1, var_26_0 do
			readDailyReward(arg_26_1)
			readDailyReward(arg_26_1)
		end

		local var_26_1 = arg_26_1:getU8()

		for iter_26_1 = 1, var_26_1 do
			arg_26_1:getString()
			arg_26_1:getU8()
		end

		arg_26_1:getU8()
	end)
	registerOpcode(var_0_1.DailyRewardHistory, function(arg_27_0, arg_27_1)
		local var_27_0 = arg_27_1:getU8()

		for iter_27_0 = 1, var_27_0 do
			arg_27_1:getU32()
			arg_27_1:getU8()
			arg_27_1:getString()
			arg_27_1:getU16()
		end
	end)
	registerOpcode(var_0_1.BestiaryTrackerTab, function(arg_28_0, arg_28_1)
		local var_28_0 = arg_28_1:getU8()

		for iter_28_0 = 1, var_28_0 do
			arg_28_1:getU16()
			arg_28_1:getU32()
			arg_28_1:getU16()
			arg_28_1:getU16()
			arg_28_1:getU16()
			arg_28_1:getU8()
		end
	end)
end

function readAddItem(arg_29_0)
	arg_29_0:getU16()

	if g_game.getProtocolVersion() < 1150 then
		arg_29_0:getU8()
	end

	local var_29_0 = arg_29_0:getU8()

	if g_game.getProtocolVersion() > 1150 then
		if var_29_0 == 1 then
			arg_29_0:getU32()
		end

		if g_game.getProtocolVersion() >= 1260 and arg_29_0:getU8() == 1 then
			arg_29_0:getU32()
		end
	else
		arg_29_0:getU8()
	end
end

function unregisterProtocol()
	if var_0_0 == nil then
		return
	end

	for iter_30_0, iter_30_1 in ipairs(var_0_0) do
		ProtocolGame.unregisterOpcode(iter_30_1)
	end

	var_0_0 = nil
end

function registerOpcode(arg_31_0, arg_31_1)
	if var_0_0[arg_31_0] ~= nil then
		error("Duplicated registed opcode: " .. arg_31_0)
	end

	var_0_0[arg_31_0] = arg_31_1

	ProtocolGame.registerOpcode(arg_31_0, arg_31_1)
end

function readDailyReward(arg_32_0)
	local var_32_0 = arg_32_0:getU8()

	if var_32_0 == 1 then
		arg_32_0:getU8()

		local var_32_1 = arg_32_0:getU8()

		for iter_32_0 = 1, var_32_1 do
			arg_32_0:getU16()
			arg_32_0:getString()
			arg_32_0:getU32()
		end
	elseif var_32_0 == 2 then
		arg_32_0:getU8()

		local var_32_2 = arg_32_0:getU8()

		if var_32_2 == var_0_10 then
			arg_32_0:getU8()
		elseif var_32_2 == var_0_11 then
			arg_32_0:getU16()
		end
	end
end
