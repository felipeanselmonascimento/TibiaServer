if not RealMap then
	RealMap = {
		loaded = false,
		settings = {}
	}
end

local var_0_0 = {
	bag = "data/images/game/minimap/flag11.png",
	["red up"] = "data/images/game/minimap/flag14.png",
	cross = "data/images/game/minimap/flag5.png",
	sword = "data/images/game/minimap/flag8.png",
	spear = "data/images/game/minimap/flag7.png",
	star = "data/images/game/minimap/flag3.png",
	["$"] = "data/images/game/minimap/flag13.png",
	crossmark = "data/images/game/minimap/flag4.png",
	skull = "data/images/game/minimap/flag12.png",
	flag = "data/images/game/minimap/flag9.png",
	up = "data/images/game/minimap/flag18.png",
	["red down"] = "data/images/game/minimap/flag15.png",
	lock = "data/images/game/minimap/flag10.png",
	mouth = "data/images/game/minimap/flag6.png",
	down = "data/images/game/minimap/flag19.png",
	["!"] = "data/images/game/minimap/flag2.png",
	["red right"] = "data/images/game/minimap/flag16.png",
	["red left"] = "data/images/game/minimap/flag17.png",
	checkmark = "data/images/game/minimap/flag0.png",
	["?"] = "data/images/game/minimap/flag1.png"
}

function RealMap.load()
	if RealMap.loaded then
		return
	end

	RealMap.settings = g_settings.getNode("game_minimap") or {
		ignoreFlag = {}
	}

	RealMap.setMarkers()

	RealMap.loaded = true
end

function RealMap.unload()
	g_realMinimap:clean()
end

function RealMap.setIgnoreFlag(arg_3_0)
	RealMap.settings.ignoreFlag[arg_3_0.x .. "," .. arg_3_0.y .. "," .. arg_3_0.z] = true

	local var_3_0 = {
		ignoreFlag = RealMap.settings.ignoreFlag
	}

	g_settings.setNode("game_minimap", var_3_0)
end

function RealMap.setRegions(arg_4_0, arg_4_1, arg_4_2)
	if not arg_4_0.selectedCity then
		arg_4_0.selectedCity = 0
		arg_4_0.selectedRegions = {}
	end

	for iter_4_0, iter_4_1 in pairs(arg_4_0.selectedRegions) do
		g_realMinimap.disableRegion(iter_4_1)
	end

	if arg_4_0.selectedCity == arg_4_1 then
		arg_4_0:setSelectedCity(0)

		return
	end

	arg_4_0.selectedCity = arg_4_1

	for iter_4_2, iter_4_3 in pairs(g_realMinimap.getRegions()) do
		if table.contains(arg_4_2, iter_4_3.areaId) then
			g_realMinimap.enableRegion(iter_4_2)

			arg_4_0.selectedRegions[#arg_4_0.selectedRegions + 1] = iter_4_2
		end
	end

	modules.game_cyclopedia.MapCyclopedia.setImprovevedValue(arg_4_1)

	if arg_4_0.selectedRegion then
		g_realMinimap.disableRegion(arg_4_0.selectedRegion.id)

		arg_4_0.selectedRegion = nil
	end
end

function RealMap.setRegion(arg_5_0)
	for iter_5_0, iter_5_1 in pairs(g_realMinimap.getRegions()) do
		arg_5_0:addCustomMouseEvent(MouseLeftButton, iter_5_1.fromPos, iter_5_1.toPos, function(arg_6_0, arg_6_1, arg_6_2)
			if not arg_6_0:hasClickedRegion(iter_5_0, arg_6_1) then
				return false
			end

			arg_5_0:setSelectedCity(0)

			if arg_5_0.selectedCity and arg_5_0.selectedCity > 0 then
				for iter_6_0, iter_6_1 in pairs(arg_5_0.selectedRegions) do
					g_realMinimap.disableRegion(iter_6_1)
				end

				arg_5_0.selectedRegions = {}
				arg_5_0.selectedCity = 0
			end

			if arg_5_0.selectedRegion then
				if arg_5_0.selectedRegion.id == iter_5_0 then
					g_realMinimap.disableRegion(arg_5_0.selectedRegion.id)

					arg_5_0.selectedRegion = nil

					return true
				end

				g_realMinimap.disableRegion(arg_5_0.selectedRegion.id)

				arg_5_0.selectedRegion = nil
			end

			arg_5_0.selectedRegion = {
				region = iter_5_1,
				id = iter_5_0
			}

			g_realMinimap.enableRegion(iter_5_0)

			local var_6_0, var_6_1 = arg_6_0:getAreaNameById(iter_5_1.areaId)

			modules.game_cyclopedia.MapCyclopedia.onChangeArea(var_6_0, var_6_1)
			modules.game_cyclopedia.MapCyclopedia.setImprovevedValue(iter_5_1.areaId)

			return true
		end)
	end
end

-- O huntfinder inicializa no onGameStart e passa a posicao do jogador, que nesse
-- instante ainda nao existe: o C++ empurra nil para posicao invalida e o cast para
-- Position estoura -- levando junto todo modulo conectado depois dele.
function RealMap.setCameraPosition(arg_7_0, arg_7_1)
	if not arg_7_1 then
		return
	end

	arg_7_0:setCameraPosition(arg_7_1)
end

function RealMap.getCameraPosition(arg_8_0)
	arg_8_0:getCameraPosition()
end

function RealMap.setCrossPosition(arg_9_0, arg_9_1)
	if not arg_9_1 then
		return
	end

	arg_9_0:setCrossPosition(arg_9_1)
end

function RealMap.hideCross(arg_10_0)
	arg_10_0:hideCross()
end

function RealMap.setZoom(arg_11_0, arg_11_1)
	arg_11_0:setZoom(arg_11_1)
end

function RealMap.setMarkers()
	local var_12_0 = RealMap.settings.ignoreFlag and RealMap.settings.ignoreFlag or {}

	for iter_12_0, iter_12_1 in pairs(RealMap.markers) do
		local var_12_1 = var_0_0[iter_12_1.icon]

		if var_12_1 then
			if not var_12_0[iter_12_1.pos.x .. "," .. iter_12_1.pos.y .. "," .. iter_12_1.pos.z] then
				g_minimap.addWidget(var_12_1, {
					width = 11,
					height = 11
				}, iter_12_1.pos, iter_12_1.description)
			end
		else
			print(iter_12_1.icon, "not loaded!")
		end
	end
end

function RealMap.setUIMarkers(arg_13_0)
	for iter_13_0, iter_13_1 in pairs(RealMap.markers) do
		local var_13_0 = var_0_0[iter_13_1.icon]

		if var_13_0 then
			arg_13_0:addWidget(var_13_0, {
				width = 11,
				height = 11
			}, iter_13_1.pos, iter_13_1.description)
		else
			print(iter_13_1.icon, "not loaded!")
		end
	end

	for iter_13_2, iter_13_3 in pairs(modules.game_minimap.minimapWidget:getFlags()) do
		arg_13_0:addWidget(iter_13_3.imagePath, {
			width = 11,
			height = 11
		}, iter_13_3.position, iter_13_3.description)
	end
end

function RealMap.setLevelSeparator(arg_14_0, arg_14_1)
	arg_14_0:setLevelSeparator(arg_14_1)
end
