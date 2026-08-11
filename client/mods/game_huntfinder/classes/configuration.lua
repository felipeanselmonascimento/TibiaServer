if not HuntConfig then
	HuntConfig = {
		lowestLevel = 10000,
		highestLevel = 0,
		data = {},
		levelList = {}
	}
	HuntConfig.__index = HuntConfig
end

local var_0_0 = HuntConfig

local function var_0_1(arg_1_0, arg_1_1, arg_1_2)
	if not arg_1_0 then
		return false
	end

	for iter_1_0, iter_1_1 in pairs(arg_1_0) do
		if arg_1_2 then
			if type(iter_1_1) == "string" and type(arg_1_1) == "string" and iter_1_1:lower() == arg_1_1:lower() then
				return true
			end
		elseif iter_1_1 == arg_1_1 then
			return true
		end
	end

	return false
end

function HuntConfig.loadJson(arg_2_0)
	arg_2_0.data = {}

	local var_2_0 = "/json/hunting_places.json"

	if g_resources.fileExists(var_2_0) then
		local var_2_1, var_2_2 = pcall(function()
			return json.decode(g_resources.readFileContents(var_2_0))
		end)

		if not var_2_1 then
			return g_logger.error("Error while reading characterdata file. Details: " .. var_2_2)
		end

		for iter_2_0, iter_2_1 in pairs(var_2_2) do
			local var_2_3 = Hunt:new(iter_2_1)

			if not var_2_3 then
				g_logger.debug(string.format("[HuntConfig] Failed to create hunt with index %d", iter_2_0))
			end

			local var_2_4 = var_2_3:getLevel()

			table.insert(arg_2_0.data, var_2_3)
			table.uniqueInsert(arg_2_0.levelList, var_2_4)

			if var_2_4 > arg_2_0.highestLevel then
				arg_2_0.highestLevel = var_2_4
			elseif var_2_4 < arg_2_0.lowestLevel then
				arg_2_0.lowestLevel = var_2_4
			end
		end
	else
		g_logger.error("Hunt config file not found: " .. var_2_0)
	end
end

function HuntConfig.getHuntByVocation(arg_4_0, arg_4_1, arg_4_2)
	local var_4_0 = {}

	for iter_4_0, iter_4_1 in pairs(arg_4_0.data) do
		local var_4_1 = iter_4_1:getVocations()

		if arg_4_1 == "All" or var_4_1 and #var_4_1 > 0 and var_0_1(var_4_1, arg_4_1, true) and arg_4_2:canDrawHunt(iter_4_1) then
			var_4_0[#var_4_0 + 1] = iter_4_1
		end
	end

	-- TODO(elysera): ordenar por Loot/XP esta quebrado — o gsub("k","000") abaixo e minusculo
	-- e o hunting_places.json inteiro usa K maiusculo ("80K", "5.2KK"), entao tonumber da nil
	-- e todo mundo empata em 0. Corrigir quando reescrevermos o JSON com as rates da Elysera
	-- (aceitar K/KK sem diferenciar caso, ou normalizar o JSON). Os campos Xp/Hour e Loot/Hour
	-- sao texto editorial cru (viram "Raw Exp"/"Profit" no painel) — nada e calculado.
	if HuntFinder.sortType == 1 then
		table.sort(var_4_0, function(arg_5_0, arg_5_1)
			return arg_5_0:getLevel() < arg_5_1:getLevel()
		end)
	elseif HuntFinder.sortType == 2 then
		table.sort(var_4_0, function(arg_6_0, arg_6_1)
			local var_6_0 = arg_6_0:getLootHour():gsub("+", "")
			local var_6_1 = arg_6_1:getLootHour():gsub("+", "")
			local var_6_2 = var_6_0:gsub("N/A", "0")
			local var_6_3 = var_6_1:gsub("N/A", "0")
			local var_6_4 = var_6_2:gsub("k", "000")
			local var_6_5 = var_6_3:gsub("k", "000")

			return (tonumber(var_6_4) or 0) > (tonumber(var_6_5) or 0)
		end)
	elseif HuntFinder.sortType == 3 then
		table.sort(var_4_0, function(arg_7_0, arg_7_1)
			local var_7_0 = arg_7_0:getXPHour():gsub("+", "")
			local var_7_1 = arg_7_1:getXPHour():gsub("+", "")
			local var_7_2 = var_7_0:gsub("k", "000")
			local var_7_3 = var_7_1:gsub("k", "000")

			return (tonumber(var_7_2) or 0) > (tonumber(var_7_3) or 0)
		end)
	end

	return var_4_0
end

function HuntConfig.getHuntsLevelList(arg_8_0)
	return arg_8_0.levelList
end

function HuntConfig.getPlayerFloorLevel(arg_9_0, arg_9_1)
	if arg_9_1 < arg_9_0.lowestLevel then
		return arg_9_0.lowestLevel
	end

	if arg_9_1 > arg_9_0.highestLevel then
		return arg_9_0.highestLevel
	end

	for iter_9_0 = #arg_9_0.levelList, 1, -1 do
		local var_9_0 = arg_9_0.levelList[iter_9_0]

		if var_9_0 < arg_9_1 then
			return var_9_0
		end
	end

	return lowestLevel
end
