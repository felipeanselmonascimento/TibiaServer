UIGameMap = extends(UIMap, "UIGameMap")

function UIGameMap.create()
	local var_1_0 = UIGameMap.internalCreate()

	var_1_0:setKeepAspectRatio(true)
	var_1_0:setVisibleDimension({
		height = 11,
		width = 15
	})
	var_1_0:setDrawLights(true)

	var_1_0.markedThing = nil
	var_1_0.blockNextRelease = 0

	var_1_0:insertLuaCall("onDestroy")

	-- ciclo proprio (nao o do setDrawMarks, que depende da opcao "Show Marks"):
	-- o alvo sob o cursor tambem muda sem o mouse mexer, quando a criatura anda.
	var_1_0.hoverCursorEvent = cycleEvent(function()
		var_1_0:updateHoverCursor()
	end, 100)

	return var_1_0
end

function UIGameMap.onDestroy(arg_2_0)
	if arg_2_0.updateMarkedCreatureEvent then
		removeEvent(arg_2_0.updateMarkedCreatureEvent)
	end

	if arg_2_0.hoverCursorEvent then
		removeEvent(arg_2_0.hoverCursorEvent)

		arg_2_0.hoverCursorEvent = nil
	end

	arg_2_0:setHoverCursor(nil)
end

-- Cursor do RubinOT por cima do que esta' sob o mouse. Os cursores animados
-- (attacker/look/open/quickloot/talk/use/walk) sao os `frames:` do
-- data/cursors/cursors.otml; quem anima e' o Mouse do engine.
function UIGameMap.setHoverCursor(arg_2b_0, arg_2b_1)
	if arg_2b_0.hoverCursor == arg_2b_1 then
		return
	end

	if arg_2b_0.hoverCursor then
		g_mouse.popCursor(arg_2b_0.hoverCursor)
	end

	arg_2b_0.hoverCursor = arg_2b_1

	if arg_2b_1 then
		g_mouse.pushCursor(arg_2b_1)
	end
end

local function cursorForThings(arg_2c_0, arg_2c_1, arg_2c_2)
	-- criatura ganha da pilha do tile, igual ao markThing
	if arg_2c_0 and arg_2c_0 ~= g_game.getLocalPlayer() then
		return arg_2c_0:isNpc() and "talk" or "attacker"
	end

	local thing = arg_2c_1 or arg_2c_2

	if not thing or thing:isGround() then
		return "walk"
	end

	if thing:isContainer() then
		-- corpo aberto pelo quick loot tem cursor proprio no set deles
		return thing:isCorpse() and not thing:isPlayerCorpse() and "quickloot" or "open"
	end

	local thingType = g_things.getThingType(thing:getId())

	if thingType:hasAttribute(ThingAttrForceUse) or thing:isMultiUse() then
		return "use"
	end

	return "look"
end

function UIGameMap.updateHoverCursor(arg_2d_0)
	-- com item selecionado (use-with) manda o cursor de mira de quem selecionou
	if not arg_2d_0:isHovered() or not arg_2d_0.mousePos or not g_game.isOnline()
		or modules.game_interface.selectedThing then
		arg_2d_0:setHoverCursor(nil)

		return
	end

	local var_2d_0 = arg_2d_0.mousePos
	local var_2d_1 = arg_2d_0:getTile(var_2d_0)

	if not var_2d_1 then
		arg_2d_0:setHoverCursor(nil)

		return
	end

	local var_2d_2 = arg_2d_0:getPositionOffset(var_2d_0)
	local ok, cursor = pcall(cursorForThings, var_2d_1:getTopCreatureEx(var_2d_2), var_2d_1:getTopUseThing(), var_2d_1:getTopLookThingEx(var_2d_2))

	arg_2d_0:setHoverCursor(ok and cursor or nil)
end

function UIGameMap.setDrawMarks(arg_3_0, arg_3_1)
	if arg_3_0.updateMarkedCreatureEvent then
		removeEvent(arg_3_0.updateMarkedCreatureEvent)

		arg_3_0.updateMarkedCreatureEvent = nil
	end

	arg_3_0:setCanDrawMarks(arg_3_1)

	if arg_3_1 then
		arg_3_0.updateMarkedCreatureEvent = cycleEvent(function()
			arg_3_0:updateMarkedCreature()
		end, 100)
	elseif arg_3_0.markedThing then
		arg_3_0.markedThing:setMarked("")
	end
end

function UIGameMap.markThing(arg_5_0, arg_5_1, arg_5_2)
	if arg_5_0.markedThing == arg_5_1 then
		return
	end

	local var_5_0 = arg_5_1 and arg_5_1:isMarked() and arg_5_1:getMarkedColor()

	if var_5_0 and (var_5_0.r ~= 255 or var_5_0.g ~= 255 or var_5_0.b ~= 0) then
		return
	end

	if arg_5_0.markedThing then
		arg_5_0.markedThing:setMarked("")
	end

	arg_5_0.markedThing = arg_5_1

	if arg_5_0.markedThing and g_settings.getBoolean("highlightThingsUnderCursor") and (g_keyboard.isShiftPressed() or m_settings.getOption("classicControl") == 3) then
		arg_5_0.markedThing:setMarked(arg_5_2)
	end
end

function UIGameMap.onDragEnter(arg_6_0, arg_6_1)
	local var_6_0 = arg_6_0:getTile(arg_6_1)

	if not var_6_0 then
		return false
	end

	if arg_6_0.dragTile ~= var_6_0 then
		return false
	end

	local var_6_1 = var_6_0:getTopMoveThing()

	if not var_6_1 then
		return false
	end

	if var_6_1:isNotMoveable() then
		arg_6_0.allowNextRelease = false

		return false
	end

	arg_6_0.currentDragThing = var_6_1

	if var_6_1:getClassName() == "Item" and not var_6_1:isNotMoveable() then
		local var_6_2 = g_ui.createWidget("DragItem")

		var_6_2:setParent(m_interface.getRootPanel())
		var_6_2:setItemId(var_6_1:getId())
		var_6_2:setItemSubType(var_6_1:getSubType())
		var_6_2:setX(arg_6_1.x + 12)
		var_6_2:setY(arg_6_1.y + 9)

		arg_6_0.dragClone = var_6_2
	end

	g_mouse.pushCursor("target")

	arg_6_0.allowNextRelease = false

	return true
end

function UIGameMap.onDragMove(arg_7_0, arg_7_1, arg_7_2)
	arg_7_0.mousePos = arg_7_1

	if arg_7_0.dragClone then
		arg_7_0.dragClone:setX(arg_7_1.x + 12)
		arg_7_0.dragClone:setY(arg_7_1.y + 9)
	end

	return false
end

function UIGameMap.onDragLeave(arg_8_0, arg_8_1, arg_8_2)
	arg_8_0.currentDragThing = nil
	arg_8_0.hoveredWho = nil

	g_mouse.popCursor("target")

	if arg_8_0.dragClone then
		arg_8_0.dragClone:destroy()

		arg_8_0.dragClone = nil
	end

	return true
end

function UIGameMap.onDrop(arg_9_0, arg_9_1, arg_9_2)
	if arg_9_0.blockNextRelease > g_clock.millis() then
		return true
	end

	if not arg_9_0:canAcceptDrop(arg_9_1, arg_9_2) then
		return false
	end

	local var_9_0 = arg_9_0:getTile(arg_9_2)

	if not var_9_0 then
		return false
	end

	local var_9_1 = arg_9_1.currentDragThing
	local var_9_2 = var_9_0:getPosition()
	local var_9_3 = var_9_1:getPosition()

	if not var_9_3 then
		return false
	end

	if var_9_3.x == var_9_2.x and var_9_3.y == var_9_2.y and var_9_3.z == var_9_2.z then
		return false
	end

	if var_9_1:isItem() then
		m_interface.moveStackableItem(var_9_1, var_9_2)
	else
		g_game.move(var_9_1, var_9_2, var_9_1:isItem() and var_9_1:getCount() or 1, modules.game_containers.useManualSort())
	end

	return true
end

function UIGameMap.onMouseMove(arg_10_0, arg_10_1, arg_10_2)
	arg_10_0.mousePos = arg_10_1

	return false
end

function UIGameMap.updateMarkedCreature(arg_11_0)
	if arg_11_0.mousePos and g_game.isOnline() then
		local var_11_0 = arg_11_0.mousePos
		local var_11_1 = arg_11_0:getPosition(var_11_0)
		local var_11_2 = arg_11_0:getPositionOffset(var_11_0)

		if not var_11_1 then
			arg_11_0:markThing(nil)

			return
		end

		local var_11_3 = g_game.getLocalPlayer():getPosition()

		if var_11_1.z ~= var_11_3.z then
			local var_11_4 = var_11_1.z - var_11_3.z

			var_11_1.x = var_11_1.x + var_11_4
			var_11_1.y = var_11_1.y + var_11_4
			var_11_1.z = var_11_3.z
		end

		local var_11_5
		local var_11_6
		local var_11_7
		local var_11_8
		local var_11_9 = arg_11_0:getTile(var_11_0)

		if var_11_9 then
			var_11_5 = var_11_9:getTopLookThingEx(var_11_2)
			var_11_6 = var_11_9:getTopUseThing()
			var_11_7 = var_11_9:getTopCreatureEx(var_11_2)
		end

		local var_11_10 = g_map.getTile(var_11_1)

		if var_11_10 then
			var_11_8 = var_11_10:getTopCreatureEx(var_11_2)
		end

		if var_11_8 then
			arg_11_0:markThing(var_11_8, "yellow")
		elseif var_11_7 then
			arg_11_0:markThing(var_11_7, "yellow")
		elseif var_11_6 and not var_11_6:isGround() then
			arg_11_0:markThing(var_11_6, "yellow")
		elseif var_11_5 and not var_11_5:isGround() then
			arg_11_0:markThing(var_11_5, "yellow")
		else
			arg_11_0:markThing(nil, "")
		end
	end
end

function UIGameMap.onMousePress(arg_12_0, arg_12_1)
	if not arg_12_0:isDragging() and arg_12_0.blockNextRelease < g_clock.millis() then
		arg_12_0.dragTile = arg_12_0:getTile(arg_12_1)
		arg_12_0.allowNextRelease = true
		arg_12_0.markingMouseRelease = false
	end
end

function UIGameMap.blockNextMouseRelease(arg_13_0, arg_13_1)
	arg_13_0.allowNextRelease = false

	if arg_13_1 then
		arg_13_0.blockNextRelease = g_clock.millis() + 10
	else
		arg_13_0.blockNextRelease = g_clock.millis() + 10
	end
end

function UIGameMap.scheduleBlockMouseRelease(arg_14_0, arg_14_1)
	arg_14_1 = arg_14_1 or 10
	arg_14_0.blockNextRelease = g_clock.millis() + arg_14_1
end

function UIGameMap.onMouseRelease(arg_15_0, arg_15_1, arg_15_2)
	modules.game_actionbar.closeCurrentMultiActionPanel()

	if not arg_15_0.allowNextRelease and not arg_15_0.markingMouseRelease then
		return true
	end

	local var_15_0 = arg_15_0:getPosition(arg_15_1)
	local var_15_1 = arg_15_0:getPositionOffset(arg_15_1)

	if not var_15_0 then
		if arg_15_0.markingMouseRelease then
			arg_15_0:markThing(nil)
		end

		return false
	end

	local var_15_2 = {
		z = 0,
		x = 0,
		y = 0
	}
	local var_15_3 = g_game.getLocalPlayer()

	if var_15_3 then
		var_15_2 = var_15_3:getPosition()
	end

	if var_15_0.z ~= var_15_2.z then
		local var_15_4 = var_15_0.z - var_15_2.z

		var_15_0.x = var_15_0.x + var_15_4
		var_15_0.y = var_15_0.y + var_15_4
		var_15_0.z = var_15_2.z
	end

	local var_15_5
	local var_15_6
	local var_15_7
	local var_15_8
	local var_15_9
	local var_15_10 = arg_15_0:getTile(arg_15_1)

	if var_15_10 then
		var_15_5 = var_15_10:getTopLookThingEx(var_15_1)
		var_15_6 = var_15_10:getTopUseThing()
		var_15_7 = var_15_10:getTopCreatureEx(var_15_1)
		var_15_7 = var_15_7 or g_map.getCreatureById(var_15_10:getCollisionCreatureId())
	end

	local var_15_11 = g_map.getTile(var_15_0)

	if var_15_11 then
		var_15_9 = var_15_11:getTopCreatureEx(var_15_1)
	end

	local var_15_12 = m_interface.processMouseAction(var_15_10, arg_15_1, arg_15_2, var_15_0, var_15_5, var_15_6, var_15_7, var_15_9, arg_15_0.markingMouseRelease)

	if var_15_12 then
		arg_15_0.allowNextRelease = false
	end

	return var_15_12
end

function UIGameMap.onTouchRelease(arg_16_0, arg_16_1, arg_16_2)
	if arg_16_2 ~= MouseTouch then
		return arg_16_0:onMouseRelease(arg_16_1, arg_16_2)
	end
end

function UIGameMap.canAcceptDrop(arg_17_0, arg_17_1, arg_17_2)
	if not arg_17_1 or not arg_17_1.currentDragThing then
		return false
	end

	if arg_17_1:getClassName() == "UIItem" and arg_17_1:getItem() and modules.game_actionbar.isPresetWindowVisible() then
		return false
	end

	local var_17_0 = rootWidget:recursiveGetChildrenByPos(arg_17_2)

	for iter_17_0 = 1, #var_17_0 do
		local var_17_1 = var_17_0[iter_17_0]

		if var_17_1 == arg_17_0 then
			return true
		elseif not var_17_1:isPhantom() then
			return false
		end
	end

	error("Widget " .. arg_17_0:getId() .. " not in drop list.")

	return false
end
