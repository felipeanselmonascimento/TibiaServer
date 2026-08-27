MapCyclopedia = {}
MapCyclopedia.__index = MapCyclopedia
MapCyclopedia.currentArea = 0
MapCyclopedia.currentAreaName = ""
MapCyclopedia.askWindow = nil

function MapCyclopedia.setup()
	MapCyclopedia.currentArea = 0
	MapCyclopedia.currentAreaName = ""

	g_game.requestResource(ResourceBank)
	g_game.requestResource(ResourceInventary)

	local var_1_0 = g_game.getLocalPlayer()
	local var_1_1 = var_1_0:getResourceValue(ResourceBank)
	local var_1_2 = var_1_0:getResourceValue(ResourceInventary)

	cyclopediaWindow:recursiveGetChildById("coinsAmount"):setText(comma_value(var_1_1 + var_1_2))

	VisibleCyclopediaPanel = g_ui.createWidget("MapDataPanel", cyclopediaWindow.optionsPanel)

	VisibleCyclopediaPanel:setId("MapDataPanel")

	if MinimapViewCheckBox then
		MinimapViewCheckBox:destroy()

		MinimapViewCheckBox = nil
	end

	local var_1_3 = VisibleCyclopediaPanel:recursiveGetChildById("minimap")

	if var_1_3 then
		RealMap.setRegion(var_1_3)
		RealMap.setUIMarkers(var_1_3)
		var_1_3:clearWaypoints()
		var_1_3:clearRoutePath()
		RealMap.setCameraPosition(var_1_3, g_game.getLocalPlayer():getPosition())
		RealMap.setCrossPosition(var_1_3, g_game.getLocalPlayer():getPosition())
		RealMap.setZoom(var_1_3, 2)

		-- Map View em HD: os chunks pre-renderizados com sprites (make_hd_chunks.py)
		-- entram por cima do raster de cores, e com zoom >= 3 os tiles vivos com
		-- sprites reais. So afeta a view "minimap" — o satellite ignora a flag.
		var_1_3:setHDMode(true)

		-- nomes de cidade + marcadores estilo oficial (balao de NPC, casas,
		-- servicos) — no oficial e AQUI que eles moram (painel de filtros do
		-- mapa da Cyclopedia); o painel e recriado a cada aberta, o attach
		-- reconstroi no widget novo
		if modules.game_minimap and modules.game_minimap.MapCities then
			modules.game_minimap.MapCities.attach(var_1_3)
		end

		var_1_3.view = "satellite"

		function var_1_3.onFloorChange(arg_2_0, arg_2_1, arg_2_2)
			MapCyclopedia.updateFloorImage(var_1_3:getCameraPosition().z)

			if arg_2_1.z > 7 then
				var_1_3:setCurrentView("minimap")
				var_1_3:setBackgroundColor("#000000ff")
				MinimapViewCheckBox:selectWidget(MapCyclopedia.mapView)
				MapCyclopedia.surfaceView:setEnabled(false)
			else
				var_1_3:setCurrentView(var_1_3.view)
				var_1_3:setBackgroundColor("#274DA6")

				if not MapCyclopedia.surfaceView:isEnabled() then
					MapCyclopedia.surfaceView:setEnabled(true)
				end
			end
		end

		MinimapViewCheckBox = UIRadioGroup.create()

		function MinimapViewCheckBox.onSelectionChange(arg_3_0, arg_3_1)
			if arg_3_1:getId() == "surfaceView" then
				var_1_3:setCurrentView("satellite")

				var_1_3.view = "satellite"
			else
				var_1_3:setCurrentView("minimap")

				var_1_3.view = "minimap"
			end

			local var_3_0 = g_game.getLocalPlayer()
			local var_3_1 = var_3_0:getPosition()

			MapCyclopedia.updatePlayerPosition(var_3_0, var_3_1, var_3_1)
		end

		MapCyclopedia.surfaceView = VisibleCyclopediaPanel:recursiveGetChildById("surfaceView")
		MapCyclopedia.mapView = VisibleCyclopediaPanel:recursiveGetChildById("mapView")

		MinimapViewCheckBox:addWidget(MapCyclopedia.surfaceView)
		MinimapViewCheckBox:addWidget(MapCyclopedia.mapView)

		local var_1_4 = g_game.getLocalPlayer():getPosition() or {
			x = 0,
			z = 0,
			y = 0
		}

		MinimapViewCheckBox:selectWidget(var_1_4.z <= 7 and MapCyclopedia.surfaceView or MapCyclopedia.mapView)
		MinimapViewCheckBox.onSelectionChange(MinimapViewCheckBox, MinimapViewCheckBox:getSelectedWidget())

		local var_1_5 = VisibleCyclopediaPanel:recursiveGetChildById("zoomInWidget")
		local var_1_6 = VisibleCyclopediaPanel:recursiveGetChildById("zoomOutWidget")

		if var_1_5 then
			var_1_5.onClick = MapCyclopedia.zoomIn
		end

		if var_1_6 then
			var_1_6.onClick = MapCyclopedia.zoomOut
		end

		local var_1_7 = VisibleCyclopediaPanel:recursiveGetChildById("floorUp")
		local var_1_8 = VisibleCyclopediaPanel:recursiveGetChildById("floorDown")

		if var_1_7 then
			function var_1_7.onClick()
				MapCyclopedia.floor(true)
			end
		end

		if var_1_8 then
			function var_1_8.onClick()
				MapCyclopedia.floor(false)
			end
		end

		local var_1_9 = VisibleCyclopediaPanel:recursiveGetChildById("floorPosition")

		if var_1_9 then
			function var_1_9.onMouseWheel(arg_6_0, arg_6_1, arg_6_2)
				if arg_6_2 == MouseWheelUp then
					MapCyclopedia.floor(true)
				else
					MapCyclopedia.floor(false)
				end

				return true
			end
		end
	end
end

function MapCyclopedia.updatePlayerPosition(arg_7_0, arg_7_1, arg_7_2)
	if not VisibleCyclopediaPanel then
		return
	end

	local var_7_0 = VisibleCyclopediaPanel:recursiveGetChildById("minimap")

	if not var_7_0 then
		return
	end

	RealMap.setCrossPosition(var_7_0, g_game.getLocalPlayer():getPosition())

	if arg_7_1.z > 7 then
		var_7_0:setCurrentView("minimap")
		var_7_0:setBackgroundColor("#000000ff")
		MinimapViewCheckBox:selectWidget(MapCyclopedia.mapView)
		MapCyclopedia.surfaceView:setEnabled(false)
	else
		var_7_0:setCurrentView(var_7_0.view)
		var_7_0:setBackgroundColor("#274DA6")

		if not MapCyclopedia.surfaceView:isEnabled() then
			MapCyclopedia.surfaceView:setEnabled(true)
		end
	end
end

function MapCyclopedia.zoomIn()
	local var_8_0 = VisibleCyclopediaPanel:recursiveGetChildById("minimap")

	if var_8_0 then
		local var_8_1 = var_8_0:getZoom()

		var_8_0:setZoom(var_8_1 + 1)
	end
end

function MapCyclopedia.zoomOut()
	local var_9_0 = VisibleCyclopediaPanel:recursiveGetChildById("minimap")

	if var_9_0 then
		local var_9_1 = var_9_0:getZoom()

		var_9_0:setZoom(var_9_1 - 1)
	end
end

function MapCyclopedia.floorUp()
	local var_10_0 = VisibleCyclopediaPanel:recursiveGetChildById("minimap")

	if var_10_0 then
		local var_10_1 = var_10_0:getFloor()

		var_10_0:setFloor(var_10_1 - 1)
	end
end

function MapCyclopedia.floorDown()
	local var_11_0 = VisibleCyclopediaPanel:recursiveGetChildById("minimap")

	if var_11_0 then
		local var_11_1 = var_11_0:getFloor()

		var_11_0:setFloor(var_11_1 + 1)
	end
end

function MapCyclopedia.updateFloorImage(arg_12_0)
	local var_12_0 = VisibleCyclopediaPanel:recursiveGetChildById("floorPosition")

	if var_12_0 then
		var_12_0:setImageClip(arg_12_0 * 14 .. " 0 14 67")
	end
end

function MapCyclopedia.getMinimapWidget()
	return VisibleCyclopediaPanel:recursiveGetChildById("minimap")
end

function MapCyclopedia.floor(arg_14_0)
	local var_14_0 = VisibleCyclopediaPanel:recursiveGetChildById("minimap")

	if var_14_0 then
		if arg_14_0 then
			var_14_0:floorUp(1)
		else
			var_14_0:floorDown(1)
		end

		MapCyclopedia.updateFloorImage(var_14_0:getCameraPosition().z)
	end
end

local var_0_0 = {
	"data/images/game/minimap/flag0.png",
	"data/images/game/minimap/flag1.png",
	"data/images/game/minimap/flag2.png",
	"data/images/game/minimap/flag3.png",
	"data/images/game/minimap/flag4.png",
	"",
	"data/images/game/minimap/flag5.png",
	"data/images/game/minimap/flag6.png",
	"data/images/game/minimap/flag7.png",
	"data/images/game/minimap/flag8.png",
	"data/images/game/minimap/flag9.png",
	"",
	"data/images/game/minimap/flag10.png",
	"data/images/game/minimap/flag11.png",
	"data/images/game/minimap/flag12.png",
	"data/images/game/minimap/flag13.png",
	"data/images/game/minimap/flag14.png",
	"",
	"data/images/game/minimap/flag15.png",
	"data/images/game/minimap/flag16.png",
	"data/images/game/minimap/flag17.png",
	"data/images/game/minimap/flag18.png",
	"data/images/game/minimap/flag19.png"
}

function MapCyclopedia.getWidget()
	if not VisibleCyclopediaPanel then
		return nil
	end

	return VisibleCyclopediaPanel:recursiveGetChildById("minimap")
end

function MapCyclopedia.onChangeButtonMarks(arg_16_0, arg_16_1)
	local var_16_0 = var_0_0[arg_16_1]
	local var_16_1 = arg_16_0:isChecked()
	local var_16_2 = VisibleCyclopediaPanel:recursiveGetChildById("minimap")

	var_16_2:ignoreWidget(var_16_0)

	if var_16_1 then
		arg_16_0:setImageClip("0 0 43 20")
		arg_16_0:setChecked(false)
	else
		arg_16_0:setImageClip("0 20 43 20")
		arg_16_0:setChecked(true)
		var_16_2:unignoreWidget(var_16_0)
	end
end

function MapCyclopedia.onChangeArea(arg_17_0, arg_17_1)
	if not VisibleCyclopediaPanel then
		return true
	end

	local var_17_0 = VisibleCyclopediaPanel:recursiveGetChildById("areaorsub")

	if var_17_0 then
		var_17_0:getParent():ensureChildVisible(var_17_0)
	end

	local var_17_1 = VisibleCyclopediaPanel:recursiveGetChildById("nameSubarea")

	if var_17_1 then
		var_17_1:setText(arg_17_0)
	end

	MapCyclopedia.currentAreaName = arg_17_0

	local var_17_2 = VisibleCyclopediaPanel:recursiveGetChildById("respawnText")

	if var_17_2 then
		var_17_2:setText(arg_17_1)
	end
end

function MapCyclopedia.setImprovevedValue(arg_18_0)
	if not VisibleCyclopediaPanel then
		return true
	end

	local var_18_0 = g_things.getAreaById(arg_18_0)

	if var_18_0 == 0 then
		return
	end

	local var_18_1 = VisibleCyclopediaPanel:recursiveGetChildById("donateAmountTextEdit")

	if var_18_1 then
		var_18_1:setText("")
	end

	local var_18_2 = g_game.getBoostedAreas()[var_18_0]
	local var_18_3 = var_18_2 and var_18_2.second or 0
	local var_18_4 = VisibleCyclopediaPanel:recursiveGetChildById("totalGoldDonate")

	if var_18_4 then
		var_18_4:setText(comma_value(var_18_3))
	end

	local var_18_5 = VisibleCyclopediaPanel:recursiveGetChildById("progressBox")

	if var_18_5 then
		var_18_5:setValue(var_18_3, 0, g_game.getMapBoostPrice())
		var_18_5:setTooltip(string.format("%s of %s gold donated -\nYour game world needs to donate at least %s gold\nto be able to win the Improved Respawn Rate for this area.", comma_value(var_18_3), comma_value(g_game.getMapBoostPrice()), comma_value(g_game.getMapBoostPrice())))
	end

	MapCyclopedia.currentArea = var_18_0
end

function MapCyclopedia.onDonateTextChange(arg_19_0)
	local var_19_0 = g_game.getLocalPlayer()
	local var_19_1 = var_19_0:getResourceValue(ResourceBank)
	local var_19_2 = var_19_0:getResourceValue(ResourceInventary)
	local var_19_3 = VisibleCyclopediaPanel:recursiveGetChildById("donateButton")

	if arg_19_0 > 0 and arg_19_0 <= var_19_1 + var_19_2 and MapCyclopedia.currentArea ~= 0 then
		var_19_3:setEnabled(true)
	else
		var_19_3:setEnabled(false)
	end
end

function MapCyclopedia.onDonateClick()
	local var_20_0 = VisibleCyclopediaPanel:recursiveGetChildById("donateAmountTextEdit"):getText()

	if var_20_0 == "" then
		return
	end

	local var_20_1 = tonumber(var_20_0)

	if var_20_1 == nil then
		return
	end

	local var_20_2 = g_game.getLocalPlayer()

	if var_20_1 > var_20_2:getResourceValue(ResourceBank) + var_20_2:getResourceValue(ResourceInventary) then
		return
	end

	if MapCyclopedia.askWindow then
		MapCyclopedia.askWindow:destroy()

		MapCyclopedia.askWindow = nil
	end

	local function var_20_3()
		VisibleCyclopediaPanel:recursiveGetChildById("donateAmountTextEdit"):setText("")
		g_client.setInputLockWidget(nil)
		MapCyclopedia.askWindow:destroy()

		MapCyclopedia.askWindow = nil

		cyclopediaWindow:setVisible(true)
	end

	local function var_20_4()
		g_game.doDonateMap(MapCyclopedia.currentArea, var_20_1)
		var_20_3()
	end

	local var_20_5 = string.format("Do you really want to donate %s gold coins for %s?", comma_value(var_20_1), MapCyclopedia.currentAreaName)
	local var_20_6 = "Information"

	MapCyclopedia.askWindow = displayGeneralBox(var_20_6, var_20_5, {
		{
			text = tr("Yes"),
			callback = var_20_4
		},
		{
			text = tr("No"),
			callback = var_20_3
		}
	}, var_20_4, var_20_3)

	cyclopediaWindow:setVisible(false)
	g_client.setInputLockWidget(MapCyclopedia.askWindow)
end
