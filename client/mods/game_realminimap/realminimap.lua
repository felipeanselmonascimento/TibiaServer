minimapWidget = nil
minimapButton = nil
minimapWindow = nil
fullmapView = false
loaded = false
oldZoom = nil
oldPos = nil

local var_0_0 = {
	mouth = "data/images/game/minimap/flag6.png",
	bag = "data/images/game/minimap/flag11.png",
	down = "data/images/game/minimap/flag19.png",
	cross = "data/images/game/minimap/flag5.png",
	["!"] = "data/images/game/minimap/flag2.png",
	spear = "data/images/game/minimap/flag7.png",
	["red right"] = "data/images/game/minimap/flag16.png",
	["$"] = "data/images/game/minimap/flag13.png",
	["red left"] = "data/images/game/minimap/flag17.png",
	checkmark = "data/images/game/minimap/flag0.png",
	["?"] = "data/images/game/minimap/flag1.png",
	["red up"] = "data/images/game/minimap/flag14.png",
	sword = "data/images/game/minimap/flag8.png",
	star = "data/images/game/minimap/flag3.png",
	crossmark = "data/images/game/minimap/flag4.png",
	skull = "data/images/game/minimap/flag12.png",
	flag = "data/images/game/minimap/flag9.png",
	up = "data/images/game/minimap/flag18.png",
	["red down"] = "data/images/game/minimap/flag15.png",
	lock = "data/images/game/minimap/flag10.png"
}

function init()
	if g_app.isMobile() then
		return
	end

	minimapWindow = g_ui.displayUI("realminimap")
	minimapButton = modules.client_topmenu.addRightGameToggleButton("minimapButton", tr("Real Minimap") .. " (Ctrl+M)", "/images/topbuttons/minimap", toggle)

	minimapButton:setOn(true)

	minimapWidget = minimapWindow:recursiveGetChildById("realMinimap")

	local var_1_0 = m_interface.getRootPanel()

	connect(g_game, {
		onGameStart = online,
		onGameEnd = offline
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
		onGameEnd = offline
	})
	disconnect(LocalPlayer, {
		onPositionChange = updateCameraPosition
	})

	local var_2_0 = m_interface.getRootPanel()

	minimapWindow:destroy()

	if minimapButton then
		minimapButton:destroy()
	end
end

function toggle()
	if not minimapButton then
		return
	end

	if minimapButton:isOn() then
		minimapWindow:hide()
		minimapButton:setOn(false)
	else
		minimapWindow:show()
		minimapButton:setOn(true)
	end
end

function onClose()
	if minimapButton then
		minimapButton:setOn(false)
	end

	minimapWindow:hide()
end

function online()
	loadMap()
	updateCameraPosition()
end

function offline()
	return
end

function updateCameraPosition()
	local var_7_0 = minimapWidget:getCameraPosition()
end

function loadMap()
	local var_8_0 = false

	for iter_8_0 = 1, 2 do
		if iter_8_0 == 2 then
			var_8_0 = true
		end

		local var_8_1 = g_resources.listDirectoryFiles("/data/minimap" .. (var_8_0 and "/satellite" or ""))
		local var_8_2 = #var_8_1

		for iter_8_1, iter_8_2 in pairs(var_8_1) do
			if g_resources.isFileType(iter_8_2, "png") then
				local var_8_3 = iter_8_2:split("/")
				local var_8_4 = var_8_3[#var_8_3]
				local var_8_5 = regexMatch(var_8_4, string.format("%s-([0-9]+)-([0-9]+)-([0-9]+)-([0-9]+)-([0-9a-zA-Z]+)\\.bmp.lzma.png", var_8_0 and "satellite" or "minimap"))[1]

				if var_8_5 then
					local var_8_6 = tonumber(var_8_5[2]) / 32
					local var_8_7 = tonumber(var_8_5[3])
					local var_8_8 = tonumber(var_8_5[4])
					local var_8_9 = tonumber(var_8_5[5])
					local var_8_10 = var_8_5[6]
					local var_8_11 = true

					if var_8_11 then
						var_8_7 = var_8_7 * 32
						var_8_8 = var_8_8 * 32
					end

					local var_8_12 = 0
					local var_8_13 = 100

					if var_8_6 == 2 then
						var_8_12 = 0
						var_8_13 = 1
					elseif var_8_6 == 1 then
						var_8_12 = 1
						var_8_13 = 100
					elseif var_8_6 == 0.5 then
						var_8_12 = 2
						var_8_13 = 100
					end

					g_realMinimap.loadImage("/data/minimap/" .. (var_8_0 and "satellite/" or "") .. iter_8_2, var_8_0 and "satellite" or "fullMinimap", {
						x = var_8_7,
						y = var_8_8,
						z = var_8_9
					}, var_8_6, var_8_12, var_8_13)
				end
			end
		end
	end

	for iter_8_3, iter_8_4 in pairs(regions) do
		local var_8_14 = g_realMinimap.loadRegion(iter_8_4.image, iter_8_4.fromPos, 1, 0, 64, iter_8_4.markedColor)

		minimapWidget:addCustomMouseEvent(MouseLeftButton, iter_8_4.fromPos, iter_8_4.toPos, function(arg_9_0, arg_9_1, arg_9_2)
			if not arg_9_0:hasClickedRegion(var_8_14, arg_9_1) then
				return false
			end

			if minimapWidget.selectedRegion then
				if minimapWidget.selectedRegion.id == var_8_14 then
					g_realMinimap.disableRegion(minimapWidget.selectedRegion.id)

					minimapWidget.selectedRegion = nil

					return true
				end

				g_realMinimap.disableRegion(minimapWidget.selectedRegion.id)

				minimapWidget.selectedRegion = nil
			end

			minimapWidget.selectedRegion = {
				region = iter_8_4,
				id = var_8_14
			}

			g_realMinimap.enableRegion(var_8_14)

			return true
		end, true)
	end

	minimapWidget:setCameraPosition({
		z = 7,
		y = 31000,
		x = 31000
	})

	minimapWidget.view = "fullMinimap"

	minimapWidget:setCurrentView("fullMinimap")

	-- HD: no zoom alto o drawHD poe os tiles do hdmap.bin em resolucao nativa
	-- por cima dos chunks (mesma cura do preview de casa; vale nas duas vistas)
	minimapWidget:setHDMode(true)

	function minimapWidget.onFloorChange(arg_10_0, arg_10_1, arg_10_2)
		if arg_10_1.z > 7 then
			minimapWidget:setCurrentView("minimap")
			minimapWidget:setBackgroundColor("#000000ff")
		else
			minimapWidget:setCurrentView(minimapWidget.view)
			minimapWidget:setBackgroundColor("#336699ff")
		end
	end

	minimapWidget:addWidget("data/images/game/minimap/flag1.png", {
		height = 11,
		width = 11
	}, {
		z = 7,
		y = 31754,
		x = 32334
	}, "TESTE AQUI!")

	for iter_8_5, iter_8_6 in pairs(markers) do
		local var_8_15 = var_0_0[iter_8_6.icon]

		if var_8_15 then
			g_realMinimap.addWidget(var_8_15, {
				height = 11,
				width = 11
			}, iter_8_6.pos, iter_8_6.description)
			g_minimap.addWidget(var_8_15, {
				height = 11,
				width = 11
			}, iter_8_6.pos, iter_8_6.description)
		else
			print(iter_8_6.icon, "not loaded!")
		end
	end
end
