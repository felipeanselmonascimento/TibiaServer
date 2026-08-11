-- No cliente do RubinOT o g_things.getMonsterByName ja devolve a ficha pronta para o
-- setOutfit (id + campos do outfit no mesmo nivel). Aqui o C++ devolve o RaceType cru
-- (getMonsterRaceByName, com o outfit aninhado), entao a planificacao mora aqui.
function g_things.getMonsterByName(name)
	if not name or name == "" then
		return { id = 0 }
	end

	local race = g_things.getMonsterRaceByName(name)

	if not race or not race.raceId or race.raceId == 0 then
		return { id = 0 }
	end

	local outfit = race.outfit or {}

	return {
		id = race.raceId,
		name = race.name,
		type = outfit.type,
		auxType = outfit.auxType,
		head = outfit.head,
		body = outfit.body,
		legs = outfit.legs,
		feet = outfit.feet,
		addons = outfit.addons
	}
end
