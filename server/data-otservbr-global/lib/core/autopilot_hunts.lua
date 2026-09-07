-- GERADO por tools/gen_autopilot_hunts.py — nao editar a mao (regerar depois de mudar spawns/NPCs)
AutopilotHunts = AutopilotHunts or {}

AutopilotHunts["newhaven"] = {
	name = "Newhaven - Muglex",
	description = "Os muglex da superficie de Newhaven. Para quem acabou de nascer.",
	town = "NEWHAVEN",
	temple = Position(32544, 32515, 7),
	minLevel = 1, maxLevel = 15,
	hpPotionPercent = 50,
	monsters = { ["Muglex Clan Footman"] = true, ["Muglex Clan Assassin"] = true },
	supplies = {
		{ id = 266, name = "health potion", want = 5, min = 1 },
	},
	shop = { npc = "Avriel", position = Position(32554, 32505, 7),
		-- o que o NPC vende (id -> preco)
		sells = { [3578] = 5, [3723] = 6, [3003] = 50, [3294] = 30, [3286] = 90, [3277] = 10, [3338] = 75, [266] = 50, [268] = 56, [21352] = 20, [21351] = 25, [21470] = 2 },
		-- o que o NPC compra do jogador (id -> preco)
		buys = { [3578] = 2, [3723] = 2, [3003] = 8, [3294] = 10, [3286] = 30, [3277] = 3, [3338] = 20, [3274] = 7, [3462] = 5, [3337] = 5, [3285] = 51, [3359] = 150, [3372] = 49, [3375] = 16, [3409] = 80, [3049] = 200, [3081] = 500, [3059] = 30, [3066] = 100, [3074] = 100, [7991] = 150, [7992] = 25, [8095] = 36, [3571] = 150, [50257] = 1, [51119] = 10 },
	},
	-- 25 waypoints = centros de spawn dos monstros da hunt, em rota de vizinho mais proximo
	waypoints = {
		Position(32560, 32480, 7),
		Position(32555, 32474, 7),
		Position(32550, 32464, 7),
		Position(32545, 32470, 7),
		Position(32533, 32468, 7),
		Position(32531, 32457, 7),
		Position(32531, 32450, 7),
		Position(32522, 32442, 7),
		Position(32525, 32435, 7),
		Position(32524, 32426, 7),
		Position(32526, 32420, 7),
		Position(32530, 32414, 7),
		Position(32536, 32418, 7),
		Position(32543, 32410, 7),
		Position(32548, 32424, 7),
		Position(32548, 32432, 7),
		Position(32551, 32440, 7),
		Position(32538, 32438, 7),
		Position(32516, 32430, 7),
		Position(32561, 32416, 7),
		Position(32614, 32467, 7),
		Position(32620, 32457, 7),
		Position(32625, 32450, 7),
		Position(32590, 32475, 7),
		Position(32572, 32474, 7),
	},
}
