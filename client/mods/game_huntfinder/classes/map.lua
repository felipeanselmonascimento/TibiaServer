if not MapFinder then
	MapFinder = {}
	MapFinder.__index = MapFinder
end

local var_0_0 = MapFinder

function MapFinder.init()
	var_0_0.widget = HuntFinder.widget:recursiveGetChildById("minimap")

	RealMap.setRegion(var_0_0.widget)
	RealMap.setCameraPosition(var_0_0.widget, g_game.getLocalPlayer():getPosition())
	RealMap.setCrossPosition(var_0_0.widget, g_game.getLocalPlayer():getPosition())
	RealMap.setZoom(var_0_0.widget, 2)

	var_0_0.widget.view = "minimap"

	var_0_0.widget:setCurrentView(var_0_0.widget.view)
	var_0_0.widget:setBackgroundColor("#274DA6")
	var_0_0.widget:setDrawWaypoints(true)

	function var_0_0.widget.onFloorChange(arg_2_0, arg_2_1, arg_2_2)
		var_0_0:onFloorChange(arg_2_0, arg_2_1, arg_2_2)
	end

	var_0_0.widget:clearWaypoints()
	var_0_0.widget:clearRoutePath()
	var_0_0.widget:resetCustomMouseEvent()
	var_0_0.widget:setDrawRegions(false)

	-- nomes das areas escritos no mapa (Carlin City, Fields of Glory...), como no
	-- huntfinder deles. Sao as areas do map.dat, nao os nomes de cidade do Map View
	RealMap.setAreaLabels(var_0_0.widget)
end

function MapFinder.clear(arg_3_0)
	if not arg_3_0.widget then
		return
	end

	arg_3_0.widget:destroyChildren()

	arg_3_0.widget = nil
end

function MapFinder.onFloorChange(arg_4_0, arg_4_1, arg_4_2, arg_4_3)
	if arg_4_2.z > 7 then
		arg_4_0.widget.view = "minimap"

		arg_4_0.widget:setBackgroundColor("#000000ff")
	else
		arg_4_0.widget.view = "minimap"

		arg_4_0.widget:setBackgroundColor("#274DA6")
	end

	arg_4_0.widget:setCurrentView(arg_4_0.widget.view)
end

function MapFinder.setHuntPosition(arg_5_0, arg_5_1)
	if arg_5_1.x == 0 and arg_5_1.y == 0 and arg_5_1.z == 0 then
		return
	end

	RealMap.setCameraPosition(arg_5_0.widget, arg_5_1)
	MapFinder:onFloorChange(arg_5_0.widget, arg_5_1, {
		y = 0,
		x = 0,
		z = 0
	})
end

function MapFinder.setPath(arg_6_0, arg_6_1)
	if table.size(arg_6_1) == 0 then
		return
	end

	arg_6_0.widget:clearWaypoints()

	for iter_6_0, iter_6_1 in pairs(arg_6_1) do
		if tonumber(iter_6_0) then
			arg_6_0.widget:makeWaypoints(iter_6_1, tonumber(iter_6_0))
		end
	end
end

function MapFinder.setRoutePath(arg_7_0, arg_7_1)
	if table.size(arg_7_1) == 0 then
		return
	end

	arg_7_0.widget:clearRoutePath()

	for iter_7_0, iter_7_1 in pairs(arg_7_1) do
		if tonumber(iter_7_0) then
			arg_7_0.widget:makeRouth(iter_7_1, tonumber(iter_7_0))
		end
	end
end
