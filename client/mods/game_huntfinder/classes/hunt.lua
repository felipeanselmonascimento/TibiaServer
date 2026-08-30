if not Hunt then
	Hunt = {
		LootHour = "",
		XPHour = "",
		Level = 0,
		Name = "",
		RecommendedImbues = "",
		RouteRequirements = "",
		PremiumRequired = false,
		Location = "",
		Type = {},
		Vocation = {},
		RecommendedSupplies = {},
		ValuableDrops = {},
		Monsters = {},
		WayPath = {},
		RoutePath = {},
		Equipments = {}
	}
	Hunt.__index = Hunt
end

function Hunt.new(arg_1_0, arg_1_1)
	return setmetatable({
		Name = arg_1_1.Name,
		Level = tonumber(arg_1_1.Level),
		Type = arg_1_1.Type or {},
		XPHour = arg_1_1["Xp/Hour"],
		LootHour = arg_1_1["Loot/Hour"],
		Location = arg_1_1.Location,
		Vocation = arg_1_1.Vocation or {},
		PremiumRequired = arg_1_1.PremiumRequired,
		RouteRequirements = arg_1_1.RouteRequirements,
		RecommendedImbues = arg_1_1.RecommendedImbues,
		RecommendedSupplies = arg_1_1.RecommendedSupplies,
		ValuableDrops = arg_1_1.ValuableDrops,
		Monsters = arg_1_1.Monsters,
		WayPath = arg_1_1.WayPath,
		RoutePath = arg_1_1.RoutePath,
		Equipments = arg_1_1.Equipments
	}, Hunt)
end

function Hunt.getName(arg_2_0)
	return arg_2_0.Name
end

function Hunt.getLevel(arg_3_0)
	return arg_3_0.Level
end

function Hunt.getType(arg_4_0)
	return arg_4_0.Type
end

function Hunt.getXPHour(arg_5_0)
	return arg_5_0.XPHour
end

function Hunt.getLootHour(arg_6_0)
	return arg_6_0.LootHour
end

function Hunt.getLocation(arg_7_0)
	return arg_7_0.Location
end

function Hunt.getVocations(arg_8_0)
	return arg_8_0.Vocation
end

function Hunt.getPremiumRequired(arg_9_0)
	return arg_9_0.PremiumRequired
end

function Hunt.getRouteRequirements(arg_10_0)
	return arg_10_0.RouteRequirements
end

function Hunt.getRecommendedImbues(arg_11_0)
	return arg_11_0.RecommendedImbues
end

function Hunt.getRecommendedSupplies(arg_12_0)
	return arg_12_0.RecommendedSupplies
end

function Hunt.getValuableDrops(arg_13_0)
	return arg_13_0.ValuableDrops
end

function Hunt.getMonsters(arg_14_0)
	return arg_14_0.Monsters
end

function Hunt.getWayPath(arg_15_0)
	return arg_15_0.WayPath
end

function Hunt.getRoutePath(arg_16_0)
	return arg_16_0.RoutePath
end

function Hunt.getEquipments(arg_17_0)
	return arg_17_0.Equipments
end

function Hunt.getPosition(arg_18_0)
	return arg_18_0.WayPath.Position and arg_18_0.WayPath.Position or {
		z = 0,
		y = 0,
		x = 0
	}
end

function Hunt.getTemplePosition(arg_19_0)
	return arg_19_0.WayPath.TemplePosition and arg_19_0.WayPath.TemplePosition or {
		z = 0,
		y = 0,
		x = 0
	}
end

function Hunt.getCoordinates(arg_20_0)
	return arg_20_0.WayPath.Coordinates and arg_20_0.WayPath.Coordinates or {}
end

function Hunt.getRouteCoordinates(arg_21_0)
	return arg_21_0.RoutePath.Coordinates and arg_21_0.RoutePath.Coordinates or {}
end

-- Devolve os imbuements da vocacao no formato do huntfinder v2 deles: uma lista de
-- `{name = , count = }`, com repetido virando contagem (o "2x" no canto do slot).
-- O json ainda e o v1, onde a repeticao aparece como item duplicado na lista --
-- ex.: Abandoned Sewers pede "Dragon Hide" duas vezes.
function Hunt.getRecommendedImbuesByVocation(arg_22_0, arg_22_1)
	local var_22_0 = arg_22_0.RecommendedImbues[arg_22_1]

	if not var_22_0 and (arg_22_1 == "Druid" or arg_22_1 == "Sorcerer") then
		var_22_0 = arg_22_0.RecommendedImbues.Mage
	end

	if not var_22_0 then
		return {}
	end

	local entradas, porNome = {}, {}

	for _, nome in ipairs(var_22_0) do
		-- o json tem "lich shroud" e "Lich Shroud" em hunts diferentes
		local chave = nome:lower()
		local entrada = porNome[chave]

		if entrada then
			entrada.count = entrada.count + 1
		else
			entrada = { name = nome, count = 1 }
			porNome[chave] = entrada
			entradas[#entradas + 1] = entrada
		end
	end

	return entradas
end

function Hunt.getRecommendedSuppliesByVocation(arg_23_0, arg_23_1)
	local var_23_0 = arg_23_0.RecommendedSupplies[arg_23_1]

	if var_23_0 then
		return var_23_0
	end

	if arg_23_1 == "Druid" or arg_23_1 == "Sorcerer" then
		return arg_23_0.RecommendedSupplies.Mage or {}
	end

	return {}
end

function Hunt.getEquipmentsByVocation(arg_24_0, arg_24_1)
	local var_24_0 = arg_24_0.Equipments[arg_24_1]

	if var_24_0 then
		return var_24_0
	end

	if arg_24_1 == "Druid" or arg_24_1 == "Sorcerer" then
		return arg_24_0.Equipments.Mage or {}
	end

	return {}
end
