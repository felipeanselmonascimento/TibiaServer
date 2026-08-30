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

	-- Os chunks oficiais do 15.25 (satellite-*/minimap-*.bmp.lzma) moram junto dos
	-- assets em data/things/<versao>/ e ninguem os indexava no g_satelliteMap: o
	-- Surface View da cyclopedia caia no fallback (minimapa vivo) e ficava igual
	-- ao Map View. Indexa so' metadados; a textura carrega no primeiro draw.
	local version = g_game.getClientVersion()

	if version and version > 0 then
		g_satelliteMap.loadFloors("/data/things/" .. version, 0, 15)

		-- hdmap.bin (make_hd_tiles.py): tiles estaticos para o modo HD do Map View
		if g_staticHdMap then
			g_staticHdMap.load("/data/things/" .. version .. "/hdmap.bin")
		end
	end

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

-- No RubinOT as regioes vinham do g_realMinimap (C++, populado pelo game_realminimap,
-- que tem janela propria e nao carregamos) e o clique era filtrado por hasClickedRegion
-- — que so' bate num quadrado de 64 tiles porque o loadRegion recalcula o toPos.
-- Aqui a fonte e' a tabela RubinotMapRegions (/rubinot_regions, gerada do map.dat) com o
-- retangulo REAL de cada subarea: o proprio addCustomMouseEvent ja testa o retangulo no
-- onMouseRelease, entao dispensa hasClickedRegion e o mapa-mundi C++.
function RealMap.setRegion(arg_5_0)
	if not RubinotMapRegions then
		return
	end

	for _, region in ipairs(RubinotMapRegions) do
		arg_5_0:addCustomMouseEvent(MouseLeftButton, region.from, region.to, function(arg_6_0, arg_6_1, arg_6_2)
			local name, respawn = arg_6_0:getAreaNameById(region.areaId)

			modules.game_cyclopedia.MapCyclopedia.onChangeArea(name, respawn)
			modules.game_cyclopedia.MapCyclopedia.setImprovevedValue(region.areaId)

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

-- Os ~5900 marcadores do RubinOT (markers.lua: escada, buraco, banco, loja...)
-- em CIMA de um UIMinimap. Ate 2026-08-30 so o mapa da Cyclopedia os recebia: o
-- Map View passava pelo RealMap.setMarkers, que empurra para g_minimap.addWidget
-- -- e esse e no-op no nosso engine (stub do rubinot_compat), entao sumia tudo.
--
-- type "poi": o right-click nao oferece "Delete mark" neles -- nao sao marca do
-- jogador, sao o acervo do servidor.
function RealMap.addWorldMarkers(widget)
	if not widget or widget.worldMarkersDone then
		return
	end

	widget.worldMarkersDone = true

	for _, marker in pairs(RealMap.markers) do
		local image = var_0_0[marker.icon]

		if image then
			widget:addWidget(image, {
				width = 11,
				height = 11
			}, marker.pos, marker.description, "poi")
		else
			print(marker.icon, "not loaded!")
		end
	end
end

function RealMap.setUIMarkers(arg_13_0)
	RealMap.addWorldMarkers(arg_13_0)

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

-- Aba Houses da cyclopedia: aponta o mapa-mundi para a entrada da casa. No engine
-- do RubinOT era metodo C++ do widget (o acervo de casas deles mora no map.dat);
-- aqui a fonte e' o catalogo RubinotHouses (/rubinot_houses) e so' e' preciso
-- gravar a posicao no g_realMinimap -- o House.setupMinimap segue dali
-- (getHousePosition -> vista por andar -> camera -> zoom).
function UIRealMinimap:setupHouse(houseId)
	local house = RubinotHouses and RubinotHouses[houseId]

	if not house then
		-- 0/desconhecida: invalida a posicao; o chamador ja' zera a camera
		g_realMinimap.setHousePosition({
			x = 65535,
			y = 65535,
			z = 255
		})

		return
	end

	g_realMinimap.setHousePosition({
		x = house.x,
		y = house.y,
		z = house.z
	})
end

-- Nomes das areas escritos por cima do mapa, como no RubinOT ("Carlin City",
-- "Fields of Glory", "Ghostlands"...) -- no huntfinder, no Map View e no mapa da
-- Cyclopedia. Sao as areas do map.dat deles (RubinotMapAreas).
--
-- Posicao do rotulo: o `center` da area (campo #5 do map.dat) quando existe; senao
-- o centro do retangulo clicavel da subarea (RubinotMapRegions). Area sem nenhum
-- dos dois e subterranea/oculta e o cliente deles tambem nao rotula.
--
-- ARMADILHAS: ancorar pelo CENTRO do tile, nunca pela borda (getTileRect devolve
-- spriteSize*scale, nao o tile do minimapa); userdata de widget nao serve de chave
-- de tabela -- o estado vai em field do proprio widget; getCameraPosition() e nil
-- antes da primeira posicao (login).
local AREA_LABEL_MAX_ZOOM = 3

local function areaLabelPositions()
	if not RubinotMapAreas then
		return {}
	end

	local positions = {}

	-- so SUBAREA (type 2). O map.dat tambem da centro para as 18 cidades (type 1)
	-- e o cliente deles desenha as duas camadas -- em Thais isso poe um "Thais"
	-- em cima do marcador do templo, logo abaixo do "Thais City". O Felipe mandou
	-- tirar o de cidade (2026-08-30); e a unica divergencia proposital do deles
	for id, area in pairs(RubinotMapAreas) do
		if area.center and area.type ~= 1 then
			positions[id] = area.center
		end
	end

	for _, region in ipairs(RubinotMapRegions or {}) do
		if not positions[region.areaId] then
			positions[region.areaId] = {
				x = math.floor((region.from.x + region.to.x) / 2),
				y = math.floor((region.from.y + region.to.y) / 2),
				z = region.from.z
			}
		end
	end

	return positions
end

function RealMap.setAreaLabels(widget)
	if not widget or widget.mapAreaLabelsState then
		return
	end

	local state = { labels = {} }

	for id, pos in pairs(areaLabelPositions()) do
		local area = RubinotMapAreas[id]

		if area and area.name ~= "" then
			-- mesma arte dos nomes de cidade do Map View; se o game_minimap ainda nao
			-- registrou o estilo, um UILabel cru -- estourar aqui calaria o resto do
			-- onGameStart (ver [[sinal-truncado-ongamestart]])
			local label

			if g_ui.getStyle("MinimapCityLabel") then
				label = g_ui.createWidget("MinimapCityLabel", widget)
			else
				label = g_ui.createWidget("UILabel", widget)

				label:setFont("verdana-11px-rounded")
				label:setColor("#ffffff")
				label:setTextAutoResize(true)
				label:setPhantom(true)
			end

			label:setText(area.name)
			widget:centerInPosition(label, pos)
			table.insert(state.labels, {
				widget = label,
				pos = pos,
				z = pos.z
			})
		end
	end

	widget.mapAreaLabelsState = state

	connect(widget, {
		onZoomChange = RealMap.updateAreaLabels,
		onCameraPositionChange = RealMap.updateAreaLabels
	})
	RealMap.updateAreaLabels(widget)
end

-- primeiro arg e o proprio widget (o callLuaField dos sinais passa self)
function RealMap.updateAreaLabels(widget)
	local state = widget.mapAreaLabelsState

	if not state then
		return
	end

	local zoom = widget:getZoom()
	local cam = widget:getCameraPosition()
	local camZ = cam and cam.z or 7

	if zoom == state.lastZoom and camZ == state.lastZ then
		return
	end

	state.lastZoom = zoom
	state.lastZ = camZ

	-- todos os centros sao de superficie: some ao descer para os andares de hunt,
	-- senao o nome fica mentindo sobre o que esta desenhado
	local show = zoom <= AREA_LABEL_MAX_ZOOM and math.abs(camZ - 7) <= 1

	for _, entry in ipairs(state.labels) do
		entry.widget:setVisible(show)
	end
end
