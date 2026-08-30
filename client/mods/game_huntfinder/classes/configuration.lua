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

-- "Xp/Hour"/"Loot/Hour" sao texto editorial do json ("80K", "5.2KK", "1.2kk", "N/A"),
-- nada e calculado. Ordenar por eles exige converter, e o codigo deles fazia
-- gsub("k","000") MINUSCULO enquanto o json inteiro usa K maiusculo: tonumber dava
-- nil, todo mundo empatava em 0 e ordenar por XP/Loot simplesmente nao fazia nada.
-- Aqui K/KK/M entram sem diferenciar caso, e a virgula decimal tambem.
function HuntConfig.parseRate(texto)
	if type(texto) ~= "string" then
		return 0
	end

	local numero, sufixo = texto:gsub("[%s+]", ""):match("^([%d%.,]+)([kKmM]*)")

	if not numero then
		return 0
	end

	local valor = tonumber((numero:gsub(",", ".")))

	if not valor then
		return 0
	end

	sufixo = sufixo:lower()

	if sufixo == "kk" or sufixo == "m" then
		return valor * 1000000
	elseif sufixo == "k" then
		return valor * 1000
	end

	return valor
end

function HuntConfig.getHuntByVocation(arg_4_0, arg_4_1, arg_4_2)
	local var_4_0 = {}

	for iter_4_0, iter_4_1 in pairs(arg_4_0.data) do
		local var_4_1 = iter_4_1:getVocations()

		if arg_4_1 == "All" or var_4_1 and #var_4_1 > 0 and var_0_1(var_4_1, arg_4_1, true) and arg_4_2:canDrawHunt(iter_4_1) then
			var_4_0[#var_4_0 + 1] = iter_4_1
		end
	end

	if HuntFinder.sortType == 1 then
		table.sort(var_4_0, function(arg_5_0, arg_5_1)
			return arg_5_0:getLevel() < arg_5_1:getLevel()
		end)
	elseif HuntFinder.sortType == 2 then
		table.sort(var_4_0, function(arg_6_0, arg_6_1)
			return HuntConfig.parseRate(arg_6_0:getLootHour()) > HuntConfig.parseRate(arg_6_1:getLootHour())
		end)
	elseif HuntFinder.sortType == 3 then
		table.sort(var_4_0, function(arg_7_0, arg_7_1)
			return HuntConfig.parseRate(arg_7_0:getXPHour()) > HuntConfig.parseRate(arg_7_1:getXPHour())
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
