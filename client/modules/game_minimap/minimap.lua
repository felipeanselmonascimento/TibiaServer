-- Pacote de minimapa do mundo inteiro. O original apontava para a infra do
-- RubinOT (meta.rubinot.com.br + static.rubinot.com/rtc/minimap.zip) -- alem de
-- ser o mapa DELES, ficava batendo no servidor deles a cada boot. Agora sai do
-- nosso servidor de arquivos, e o formato e o .otmm do proprio client (gerado do
-- otservbr.otbm por tools/minimap/make_minimap_pack.py), entao nao precisa de
-- zip nem de descompactador: baixa por cima de /minimap.otmm e manda carregar.
MINIMAP_PACK_URL = (TIBIASERVER_UPDATES_URL or "http://127.0.0.1:8090") .. "/minimap-pack/"
MINIMAP_PACK_FILE = "/minimap.otmm"
-- o que o jogador revelou andando fica AQUI, nunca por cima do pacote: o logout
-- salvava a memoria inteira em /minimap.otmm e, numa sessao que nao tivesse
-- carregado o pacote, reduzia os 6 MB do mundo ao pedacinho explorado
MINIMAP_LOCAL_FILE = "/minimap-local.otmm"

if not MinimapLoader then
	MinimapLoader = {
		loaded = false,
		etag = "",
		downloaded = false,
		url = MINIMAP_PACK_URL .. "meta.json"
	}
	MinimapLoader.__index = MinimapLoader
end

MinimapIconConfig = {
	["red left"] = 17,
	["red right"] = 16,
	["red down"] = 15,
	["red up"] = 14,
	["$"] = 13,
	skull = 12,
	bag = 11,
	lock = 10,
	flag = 9,
	sword = 8,
	spear = 7,
	mouth = 6,
	cross = 5,
	crossmark = 4,
	star = 3,
	["!"] = 2,
	["?"] = 1,
	checkmark = 0,
	down = 19,
	up = 18
}
minimapWidget = nil
minimapWindow = nil
otmm = true
preloaded = false
fullmapView = false
oldZoom = nil
oldPos = nil

local var_0_0
local var_0_1
local var_0_2
local var_0_3
local var_0_4
local var_0_5

function setDownloadButtonVisible(arg_1_0)
	if var_0_0 then
		var_0_0:setVisible(arg_1_0)
	end

	if var_0_2 then
		var_0_2:setVisible(arg_1_0)
	end

	if var_0_3 then
		var_0_3:setVisible(arg_1_0)
	end
end

-- "o pacote esta no disco?" -- no engine deles o minimapa e uma pasta de blocos;
-- aqui e um arquivo unico, o mesmo que o client grava ao sair
local function var_0_6()
	return g_resources.fileExists(MINIMAP_PACK_FILE)
end

local var_0_7 = KeyBind:getKeyBind("Minimap", "Scroll East")
local var_0_8 = KeyBind:getKeyBind("Minimap", "Scroll North")
local var_0_9 = KeyBind:getKeyBind("Minimap", "Scroll South")
local var_0_10 = KeyBind:getKeyBind("Minimap", "Scroll West")
local var_0_11 = KeyBind:getKeyBind("Minimap", "One Floor Up")
local var_0_12 = KeyBind:getKeyBind("Minimap", "One Floor Down")
local var_0_13 = KeyBind:getKeyBind("Minimap", "Zoom In")
local var_0_14 = KeyBind:getKeyBind("Minimap", "Zoom Out")
local var_0_15 = KeyBind:getKeyBind("Minimap", "Center")
local var_0_16 = KeyBind:getKeyBind("Minimap", "Show")

function init()
	minimapWindow = g_ui.loadUI("minimap", m_interface.getRightPanel())

	minimapWindow:setHeight(120)

	if not minimapWindow.forceOpen then
		minimapButton = modules.client_topmenu.addRightGameToggleButton("minimapButton", tr("Minimap") .. " (Ctrl+M)", "/images/topbuttons/minimap", toggle)

		minimapButton:setOn(true)
	end

	minimapWidget = minimapWindow:recursiveGetChildById("minimap")
	var_0_0 = minimapWindow:recursiveGetChildById("downloadButton")
	var_0_1 = minimapWindow:recursiveGetChildById("downloadingIcon")
	var_0_2 = minimapWindow:recursiveGetChildById("border")
	var_0_3 = minimapWindow:recursiveGetChildById("downloadBright")
	var_0_4 = minimapWindow:recursiveGetChildById("downloadProgress")

	local var_3_0 = m_interface.getRootPanel()

	var_0_7:active(var_3_0)
	var_0_8:active(var_3_0)
	var_0_9:active(var_3_0)
	var_0_10:active(var_3_0)
	var_0_11:active(var_3_0)
	var_0_12:active(var_3_0)
	var_0_13:active(var_3_0)
	var_0_14:active(var_3_0)
	var_0_15:active(var_3_0)
	var_0_16:active(var_3_0)
	minimapWindow:setup()
	minimapWindow:close()

	if minimapWindow.iconResize then
		minimapWindow:getChildById("iconResize"):hide()
	end

	minimapWindow.floorPosition.onMouseWheel = onMouseWheel

	-- estado salvo do HD Minimap: religa o widget e acende o botao
	if g_settings.getBoolean("minimapHDMode") then
		minimapWidget:setHDMode(true)

		local var_3_1 = minimapWindow:recursiveGetChildById("hdModeWidget")

		if var_3_1 then
			var_3_1:setOn(true)
		end
	end

	connect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onPartyDataUpdate = Party.Update,
		onPartyDataClear = Party.Reset,
		onServerTime = onServerTime
	})
	connect(LocalPlayer, {
		onPositionChange = updateCameraPosition
	})

	if g_game.isOnline() then
		online()
	end
end

function terminate()
	disconnect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onPartyDataUpdate = Party.Update,
		onPartyDataClear = Party.Reset,
		onServerTime = onServerTime
	})
	disconnect(LocalPlayer, {
		onPositionChange = updateCameraPosition
	})
	var_0_7:deactive()
	var_0_8:deactive()
	var_0_9:deactive()
	var_0_10:deactive()
	var_0_11:deactive()
	var_0_12:deactive()
	var_0_13:deactive()
	var_0_14:deactive()
	var_0_16:deactive()
	g_settings.set("minimapDataDownloaded", MinimapLoader.downloaded)
	g_settings.save()
	minimapWindow:destroy()

	if minimapButton then
		minimapButton:destroy()
	end
end

function toggle()
	if not minimapButton then
		return
	end

	local var_5_0 = modules.game_sidebuttons.getButtonById("lenshelpFunction")

	if minimapWindow:isVisible() then
		minimapWindow:close()
		minimapButton:setOn(false)
		modules.game_sidebuttons.setButtonVisible("lenshelpFunction", false)

		if var_5_0 then
			var_5_0.highlight:setVisible(true)
		end
	else
		if m_interface.addToPanels(minimapWindow) then
			minimapWindow:open()

			if var_5_0 then
				var_5_0.highlight:setVisible(false)
			end
		end

		minimapButton:setOn(true)
		modules.game_sidebuttons.setButtonVisible("lenshelpFunction", true)
	end
end

function preload()
	loadMap(false)

	preloaded = true
end

function checkRemoteMaphash(arg_7_0)
	local function var_7_0(arg_8_0, arg_8_1, arg_8_2)
		if arg_8_1 then
			return
		end

		if arg_8_0 and arg_8_0.etag then
			local hasPack = true

			if MinimapLoader.etag ~= arg_8_0.etag then
				hasPack = false

				g_logger.info("Minimap data update found. Please download the new version.")
			elseif not var_0_6() then
				hasPack = false

				g_logger.info("Minimap data missing on disk. Please re-download.")
			elseif arg_8_0.size then
				-- pacote sobrescrito/incompleto no disco (o bug antigo salvava o
				-- logout por cima dele): reabre o botao de download
				local packData = g_resources.readFileContents(MINIMAP_PACK_FILE)

				if not packData or #packData ~= arg_8_0.size then
					hasPack = false

					g_logger.info("Minimap pack on disk is incomplete. Please re-download.")
				end
			end

			MinimapLoader.downloaded = hasPack
			MinimapLoader.etag = arg_8_0.etag

			setDownloadButtonVisible(not hasPack)
		end
	end

	HTTP.getJSON(MinimapLoader.url, function(arg_9_0, arg_9_1)
		var_7_0(arg_9_0, arg_9_1, arg_7_0)
	end)
end

function online()
	if not MinimapLoader.loaded then
		loadMap(not preloaded)
	end

	-- chunks HD (make_hd_chunks.py) moram junto dos assets; sem indexar aqui o
	-- modo HD do minimapa so teria os tiles vivos (a cyclopedia indexa por ela)
	local var_10_v = g_game.getClientVersion()

	if var_10_v and var_10_v > 0 then
		g_satelliteMap.loadFloors("/data/things/" .. var_10_v, 0, 15)

		-- hdmap.bin (make_hd_tiles.py): a pilha de itens de cada tile do mapa —
		-- deixa o drawHD desenhar sprites reais fora da area viva. load repetido
		-- com o mesmo caminho e no-op; sem o arquivo o HD segue so com os vivos
		if g_staticHdMap then
			g_staticHdMap.load("/data/things/" .. var_10_v .. "/hdmap.bin")
		end
	end

	-- O mapa marcado como o do RubinOT: os ~5900 marcadores deles (markers.lua:
	-- escada, buraco, banco, loja, entrada de caverna) e os nomes das areas do
	-- map.dat. Aqui e nao no init() porque depende dos assets ja carregados.
	-- Substituiu o nosso conjunto proprio (nome de cidade ancorado no templo +
	-- 90 marcas de guia): o Felipe pediu identico ao deles
	RealMap.addWorldMarkers(minimapWidget)
	RealMap.setAreaLabels(minimapWidget)

	updateCameraPosition({
		z = 0,
		y = 0,
		x = 0
	}, {
		z = 1,
		y = 0,
		x = 0
	})

	if minimapwidget then
		Party.Reset()
	end

	local var_10_0 = var_0_6()

	MinimapLoader.downloaded = var_10_0

	setDownloadButtonVisible(not var_10_0)

	MinimapLoader.etag = g_settings.getString("minimapDataEtag") or ""

	checkRemoteMaphash()
end

function offline()
	minimapWidget:resetParty()
	minimapWidget:clearWaypoints()
	minimapWidget:clearRoutePath()
	minimapWidget:save()

	-- o :save() do widget guarda so os marcadores; a planta baixa (pacote + o que
	-- o jogador revelou) vai para o arquivo LOCAL — o do pacote e' imutavel
	g_minimap.saveOtmm(MINIMAP_LOCAL_FILE)
end

function loadMap(arg_12_0)
	-- No engine deles o minimapa e uma pasta de blocos que o C++ carrega sozinho.
	-- Aqui e um arquivo unico e ninguem carregava: o pacote ficava no disco (com o
	-- botao escondido, porque o arquivo existe) e o Map View abria preto, so com o
	-- que o jogador revelasse andando na sessao.
	if g_resources.fileExists(MINIMAP_PACK_FILE) then
		g_minimap.clean()

		if not g_minimap.loadOtmm(MINIMAP_PACK_FILE) then
			g_logger.error("Failed to load minimap data from " .. MINIMAP_PACK_FILE)
		end
	end

	-- progresso do jogador por cima do pacote (loadOtmm faz merge em memoria)
	if g_resources.fileExists(MINIMAP_LOCAL_FILE) then
		g_minimap.loadOtmm(MINIMAP_LOCAL_FILE)
	end

	minimapWidget:load()
	m_interface.addToPanels(minimapWindow)

	MinimapLoader.loaded = true
end

function updateCameraPosition(arg_13_0, arg_13_1)
	local var_13_0 = g_game.getLocalPlayer()

	if not var_13_0 then
		return
	end

	if not var_13_0:getPosition() then
		return
	end

	if not minimapWidget:isDragging() then
		if not fullmapView then
			minimapWidget:setCameraPosition(var_13_0:getPosition())
		end

		minimapWidget:setCrossPosition(var_13_0:getPosition())
	end

	if oldPos and newPos.z ~= oldPos.z then
		Party.UpdateFloor(newPos.z)
	end

	if #Party.Members >= 1 then
		Party.SendUpdate(newPos)
	end

	if arg_13_0.z ~= arg_13_1.z then
		minimapWindow.floorPosition:setImageClip(var_13_0:getPosition().z * 14 .. " 0 14 67")
	end
end

function updateFloorImage(arg_14_0)
	minimapWindow.floorPosition:setImageClip(arg_14_0 * 14 .. " 0 14 67")
end

function onMouseWheel(arg_15_0, arg_15_1, arg_15_2)
	if arg_15_2 == MouseWheelUp then
		minimapWindow:recursiveGetChildById("minimap"):floorUp(1)
	elseif arg_15_2 == MouseWheelDown then
		minimapWindow:recursiveGetChildById("minimap"):floorDown(1)
	end

	updateFloorImage(minimapWindow:recursiveGetChildById("minimap"):getCameraPosition().z)

	return true
end

function zoom(arg_16_0)
	if arg_16_0 then
		minimapWindow:recursiveGetChildById("minimap"):zoomIn()
	else
		minimapWindow:recursiveGetChildById("minimap"):zoomOut()
	end
end

-- No RubinOT isso e' g_minimap.setHDMode (flag global). Aqui o modo HD mora no
-- proprio widget (UIMinimap::setHDMode, como o satellite mode): com zoom
-- suficiente ele desenha os tiles vivos com sprites por cima do raster de cores.
function toggleHD()
	local var_17_0 = minimapWindow:recursiveGetChildById("hdModeWidget")

	if not var_17_0 then
		return
	end

	local var_17_1 = not var_17_0:isOn()

	var_17_0:setOn(var_17_1)
	minimapWidget:setHDMode(var_17_1)
	g_settings.set("minimapHDMode", var_17_1)
end

function floor(arg_18_0)
	if arg_18_0 then
		minimapWindow:recursiveGetChildById("minimap"):floorUp(1)
	else
		minimapWindow:recursiveGetChildById("minimap"):floorDown(1)
	end

	updateFloorImage(minimapWindow:recursiveGetChildById("minimap"):getCameraPosition().z)
end

function center()
	minimapWindow:recursiveGetChildById("minimap"):reset()
end

local var_0_17 = {
	[0] = -10,
	-10,
	0,
	10,
	10,
	10,
	0,
	-10
}
local var_0_18 = {
	[0] = 0,
	10,
	10,
	10,
	0,
	-10,
	-10,
	-10
}

function onGlassMouseRelease(arg_20_0, arg_20_1, arg_20_2)
	if arg_20_2 ~= MouseLeftButton then
		return false
	end

	if not arg_20_0:containsPoint(arg_20_1) then
		return false
	end

	if not minimapWidget then
		return false
	end

	local var_20_0 = arg_20_0:getRect()
	local var_20_1 = var_20_0.x + var_20_0.width / 2
	local var_20_2 = var_20_0.y + var_20_0.height / 2
	local var_20_3 = arg_20_1.x - var_20_1
	local var_20_4 = arg_20_1.y - var_20_2
	local var_20_5 = math.sqrt(var_20_3 * var_20_3 + var_20_4 * var_20_4)
	local var_20_6 = math.min(var_20_0.width, var_20_0.height) / 2

	if var_20_6 < var_20_5 then
		return false
	end

	if var_20_5 < var_20_6 * 0.4 then
		minimapWidget:reset()

		return true
	end

	local var_20_7 = math.atan2(-var_20_4, var_20_3)

	if var_20_7 < 0 then
		var_20_7 = var_20_7 + 2 * math.pi
	end

	local var_20_8 = math.floor((var_20_7 + math.pi / 8) / (math.pi / 4)) % 8

	minimapWidget:move(var_0_17[var_20_8], var_0_18[var_20_8])

	return true
end

function checkXByHour(arg_21_0)
	local var_21_0 = 62
	local var_21_1 = var_21_0 / 12
	local var_21_2 = math.floor(var_21_0 + arg_21_0 * var_21_1)

	if var_21_2 > 124 then
		var_21_2 = var_21_2 - 124
	end

	return var_21_2
end

function LoadTibiaMap()
	local function var_22_0(arg_23_0)
		return not arg_23_0:lower():find("waypointcost") and arg_23_0:match(".*%.png$")
	end

	local function var_22_1(arg_24_0)
		local var_24_0 = arg_24_0:sub(1, -5):split("_")

		if #var_24_0 >= 3 then
			local var_24_1 = tonumber(var_24_0[#var_24_0 - 2])
			local var_24_2 = tonumber(var_24_0[#var_24_0 - 1])
			local var_24_3 = tonumber(var_24_0[#var_24_0])

			if var_24_1 and var_24_2 and var_24_3 then
				g_minimap.loadImage("/minimap/" .. arg_24_0, {
					x = var_24_1,
					y = var_24_2,
					z = var_24_3
				}, 1)
			end
		end
	end

	local var_22_2 = {}

	;(function()
		local var_25_0 = g_resources.listDirectoryFiles("/minimap", false, true)

		for iter_25_0, iter_25_1 in ipairs(var_25_0) do
			if var_22_0(iter_25_1) and not var_22_2[iter_25_1] then
				var_22_1(iter_25_1)

				var_22_2[iter_25_1] = true
			end
		end
	end)()
end

function move(arg_26_0, arg_26_1, arg_26_2)
	if not arg_26_0 then
		return
	end

	if string.find(arg_26_0:getId(), "horizontal") then
		addEvent(function()
			minimapWindow:setParent(arg_26_0)

			if arg_26_1 then
				minimapWindow:setHeight(arg_26_1)
			end
		end)
	else
		minimapWindow:setParent(arg_26_0)

		if arg_26_1 then
			minimapWindow:setHeight(arg_26_1)
		end
	end

	minimapWindow:open()
	modules.game_sidebuttons.setButtonVisible("lenshelpFunction", true)

	return minimapWindow
end

function onPlayerUnload()
	local var_28_0 = -1
	local var_28_1 = minimapWindow:getParent()

	if var_28_1 then
		local var_28_2 = var_28_1:getChildIndex(minimapWindow)

		modules.game_sidebars.registerMinimapConfig({
			contentHeight = minimapWindow:getHeight(),
			index = var_28_2
		})
	end
end

function loadMarks()
	local var_29_0 = "/data/json/markers.json"

	if g_resources.fileExists(var_29_0) then
		local var_29_1, var_29_2 = pcall(function()
			return json.decode(g_resources.readFileContents(var_29_0))
		end)

		if not var_29_1 then
			return g_logger.error("Error while reading marks file. Details: " .. var_29_2)
		end

		local function var_29_3(arg_31_0, arg_31_1)
			if arg_31_0.z >= 0 and arg_31_0.z <= 7 and arg_31_1.z >= 0 and arg_31_1.z <= 7 or arg_31_0.z >= 8 and arg_31_0.z <= 14 and arg_31_1.z >= 8 and arg_31_1.z <= 14 then
				return arg_31_0.z > arg_31_1.z
			elseif arg_31_0.z >= 0 and arg_31_0.z <= 7 then
				return true
			elseif arg_31_1.z >= 0 and arg_31_1.z <= 7 then
				return false
			else
				return arg_31_0.z < arg_31_1.z
			end
		end

		table.sort(var_29_2, var_29_3)

		for iter_29_0, iter_29_1 in pairs(var_29_2) do
			scheduleEvent(function()
				if MinimapIconConfig[iter_29_1.icon] and minimapWidget and minimapWidget:isVisible() then
					minimapWidget:addFlag({
						x = iter_29_1.x,
						y = iter_29_1.y,
						z = iter_29_1.z
					}, "/data/images/game/minimap/icon/" .. MinimapIconConfig[iter_29_1.icon], iter_29_1.description, true)
				end
			end, iter_29_0 * 60)
		end
	end

	g_settings.set("seeMapMark", true)
end

function onClose()
	return
end

function useMobileMinimap()
	if not g_app.isMobile() then
		return
	end

	local var_34_0 = rootWidget:recursiveGetChildById("android_topright_minimap_inner")

	if not var_34_0 then
		g_logger.warning("useMobileMinimap: android_topright_minimap_inner not found")

		return
	end

	minimapWidget = var_34_0

	pcall(function()
		minimapWidget:load()
	end)

	local var_34_1 = g_game.getLocalPlayer()

	if var_34_1 then
		updateCameraPosition(var_34_1:getPosition(), var_34_1:getPosition())
	end
end

function togglePartyView()
	Party.ChangeView()
end

function onServerTime(arg_37_0, arg_37_1)
	if not minimapWindow then
		return
	end

	minimapWindow.centerMap:setImageClip(checkXByHour(arg_37_0) .. " 0 31 31")
end

function setPath(arg_38_0)
	if not minimapWidget then
		return
	end

	if table.size(arg_38_0) == 0 then
		return
	end

	minimapWidget:clearWaypoints()
	minimapWidget:setDrawWaypoints(true)

	for iter_38_0, iter_38_1 in pairs(arg_38_0) do
		if tonumber(iter_38_0) then
			minimapWidget:makeWaypoints(iter_38_1, tonumber(iter_38_0))
		end
	end
end

function clearPath()
	minimapWidget:clearWaypoints()
	minimapWidget:setDrawWaypoints(false)
end

function setRoutePath(arg_40_0)
	if not minimapWidget then
		return
	end

	if table.size(arg_40_0) == 0 then
		return
	end

	minimapWidget:clearRoutePath()
	minimapWidget:setDrawWaypoints(true)

	for iter_40_0, iter_40_1 in pairs(arg_40_0) do
		if tonumber(iter_40_0) then
			minimapWidget:makeRouth(iter_40_1, tonumber(iter_40_0))
		end
	end
end

function clearRoutePath()
	minimapWidget:clearRoutePath()
	minimapWidget:setDrawWaypoints(false)
end

local function var_0_19(arg_42_0)
	if not var_0_4 then
		return
	end

	if arg_42_0 < 0 then
		arg_42_0 = 0
	elseif arg_42_0 > 100 then
		arg_42_0 = 100
	end

	var_0_4:setPercent(arg_42_0)
end

function downloadMinimapData()
	if var_0_5 or MinimapLoader.downloaded then
		return
	end

	setDownloadButtonVisible(false)

	if var_0_1 then
		var_0_1:setVisible(true)
	end

	if var_0_4 then
		var_0_4:setPercent(0)
		var_0_4:setVisible(true)
	end

	var_0_5 = HTTP.download(MINIMAP_PACK_URL .. "minimap.otmm", MINIMAP_PACK_FILE, onDownload, onDownloadProgress)
end

function onDownload(arg_44_0, arg_44_1, arg_44_2)
	var_0_5 = nil

	-- o download termina em memoria (Http::m_downloads): gravar e carregar e' o
	-- que o g_minimap.onDownload deles fazia no C++
	local var_44_3 = not arg_44_2 and g_http.getFileContents(arg_44_0) or nil

	if arg_44_2 or not var_44_3 or #var_44_3 == 0 then
		g_logger.error("Minimap pack download failed: " .. tostring(arg_44_2 or "empty response"))

		if var_0_4 then
			var_0_4:setVisible(false)
		end

		if var_0_1 then
			var_0_1:setVisible(false)
		end

		setDownloadButtonVisible(true)

		return
	end

	g_resources.writeFileContents(arg_44_0, var_44_3)
	g_minimap.clean()

	if not g_minimap.loadOtmm(arg_44_0) then
		g_logger.error("Minimap pack downloaded but failed to load: " .. tostring(arg_44_0))

		if var_0_1 then
			var_0_1:setVisible(false)
		end

		setDownloadButtonVisible(true)

		return
	end

	-- o clean() acima descartou a memoria: reaplica o progresso do jogador
	if g_resources.fileExists(MINIMAP_LOCAL_FILE) then
		g_minimap.loadOtmm(MINIMAP_LOCAL_FILE)
	end

	MinimapLoader.downloaded = true

	g_settings.set("minimapDataEtag", MinimapLoader.etag)
	g_settings.save()

	if var_0_4 then
		var_0_4:setPercent(0)
		var_0_4:setVisible(false)
	end

	if var_0_1 then
		var_0_1:setVisible(false)
	end

	g_logger.info("Minimap pack loaded (" .. math.floor(#var_44_3 / 1024) .. " KB)")
	setDownloadButtonVisible(false)
end

function onDownloadProgress(arg_45_0, arg_45_1)
	var_0_19(math.floor((arg_45_0 or 0) + 0.5))
end

function onExtractProgress(arg_46_0, arg_46_1)
	if not arg_46_1 or arg_46_1 <= 0 then
		return
	end

	var_0_19(math.floor(arg_46_0 / arg_46_1 * 100 + 0.5))
end

function onExtractDone(arg_47_0)
	if var_0_4 then
		var_0_4:setVisible(false)
	end

	if var_0_1 then
		var_0_1:setVisible(false)
	end
end

function getDownloadIcon()
	return var_0_1
end
