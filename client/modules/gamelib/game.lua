function g_game.getRsa()
	return G.currentRsa
end

function g_game.findPlayerItem(arg_2_0, arg_2_1)
	local var_2_0 = g_game.getLocalPlayer()

	if var_2_0 then
		for iter_2_0 = InventorySlotFirst, InventorySlotLast do
			local var_2_1 = var_2_0:getInventoryItem(iter_2_0)

			if var_2_1 and var_2_1:getId() == arg_2_0 and (arg_2_1 == -1 or var_2_1:getCountOrSubType() == arg_2_1) then
				return var_2_1
			end
		end
	end

	return g_game.findItemInContainers(arg_2_0, arg_2_1)
end

function g_game.chooseRsa(arg_3_0)
	if G.currentRsa ~= CIPSOFT_RSA and G.currentRsa ~= OTSERV_RSA then
		return
	end

	if arg_3_0:ends(".tibia.com") or arg_3_0:ends(".cipsoft.com") then
		g_game.setRsa(CIPSOFT_RSA)

		if g_app.getOs() == "windows" then
			g_game.setCustomOs(OsTypes.Windows)
		else
			g_game.setCustomOs(OsTypes.Linux)
		end
	else
		if G.currentRsa == CIPSOFT_RSA then
			g_game.setCustomOs(-1)
		end

		g_game.setRsa(OTSERV_RSA)
	end

	if g_game.getClientVersion() <= 760 then
		g_game.setCustomOs(2)
	end
end

function g_game.setRsa(arg_4_0, arg_4_1)
	arg_4_1 = arg_4_1 or "65537"

	g_crypt.rsaSetPublicKey(arg_4_0, arg_4_1)

	G.currentRsa = arg_4_0
end

function g_game.isOfficialTibia()
	return G.currentRsa == CIPSOFT_RSA
end

function g_game.getSupportedClients()
	return {
		740,
		741,
		750,
		760,
		770,
		772,
		780,
		781,
		782,
		790,
		792,
		800,
		810,
		811,
		820,
		821,
		822,
		830,
		831,
		840,
		842,
		850,
		853,
		854,
		855,
		857,
		860,
		861,
		862,
		870,
		871,
		900,
		910,
		920,
		931,
		940,
		943,
		944,
		951,
		952,
		953,
		954,
		960,
		961,
		963,
		970,
		971,
		972,
		973,
		980,
		981,
		982,
		983,
		984,
		985,
		986,
		1000,
		1001,
		1002,
		1010,
		1011,
		1012,
		1013,
		1020,
		1021,
		1022,
		1030,
		1031,
		1032,
		1033,
		1034,
		1035,
		1036,
		1037,
		1038,
		1039,
		1040,
		1041,
		1050,
		1051,
		1052,
		1053,
		1054,
		1055,
		1056,
		1057,
		1058,
		1059,
		1060,
		1061,
		1062,
		1063,
		1064,
		1070,
		1071,
		1072,
		1073,
		1074,
		1075,
		1076,
		1080,
		1081,
		1082,
		1090,
		1091,
		1092,
		1093,
		1094,
		1095,
		1096,
		1097,
		1098,
		1099,
		1312
	}
end

function g_game.getClientProtocolVersion(arg_7_0)
	return ({
		[982] = 974,
		[985] = 977,
		[981] = 973,
		[983] = 975,
		[1001] = 979,
		[1002] = 980,
		[984] = 976,
		[986] = 978,
		[980] = 971
	})[arg_7_0] or arg_7_0
end

if not G.currentRsa then
	g_game.setRsa(OTSERV_RSA)
end

function g_game.getVocationName(arg_8_0)
	if arg_8_0 == 1 then
		return "Knight"
	elseif arg_8_0 == 2 then
		return "Paladin"
	elseif arg_8_0 == 3 then
		return "Sorcerer"
	elseif arg_8_0 == 4 then
		return "Druid"
	elseif arg_8_0 == 5 then
		return "Monk"
	elseif arg_8_0 == 11 then
		return "Elite Knight"
	elseif arg_8_0 == 12 then
		return "Royal Paladin"
	elseif arg_8_0 == 13 then
		return "Master Sorcerer"
	elseif arg_8_0 == 14 then
		return "Elder Druid"
	elseif arg_8_0 == 15 then
		return "Exalted Monk"
	else
		return "None"
	end
end

function g_game.getVocationNameBase(arg_9_0)
	if arg_9_0 == 1 or arg_9_0 == 11 then
		return "Knight"
	elseif arg_9_0 == 2 or arg_9_0 == 12 then
		return "Paladin"
	elseif arg_9_0 == 3 or arg_9_0 == 13 then
		return "Sorcerer"
	elseif arg_9_0 == 4 or arg_9_0 == 14 then
		return "Druid"
	elseif arg_9_0 == 5 or arg_9_0 == 15 then
		return "Monk"
	else
		return "None"
	end
end

function g_game.isNpcOrSafeFight(arg_10_0)
	if type(arg_10_0) ~= "number" then
		return false
	end

	local var_10_0 = g_map.getCreatureById(arg_10_0)

	if not var_10_0 then
		return false
	end

	if var_10_0:isMonster() or var_10_0:isPlayer() then
		return true
	elseif var_10_0:isNpc() then
		return false
	else
		return false
	end
end

function g_map.isVisiblePosition(arg_11_0)
	local var_11_0 = g_game.getLocalPlayer()

	if not var_11_0 or not arg_11_0 then
		return false
	end

	local var_11_1 = var_11_0:getPosition()

	if not var_11_1 then
		return false
	end

	if math.abs(var_11_1.x - arg_11_0.x) >= 8 or math.abs(var_11_1.y - arg_11_0.y) > 5 or arg_11_0.z ~= var_11_1.z then
		return false
	end

	return true
end

function getCrashBytes(arg_12_0)
	local var_12_0 = base64.decode(arg_12_0)
	local var_12_1 = {}

	for iter_12_0 = 1, #var_12_0 do
		var_12_1[iter_12_0] = string.byte(var_12_0, iter_12_0)
	end

	return var_12_1
end
