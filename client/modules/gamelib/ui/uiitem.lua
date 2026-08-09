local var_0_0

function UIItem.onDragMove(arg_1_0, arg_1_1, arg_1_2)
	if arg_1_0.dragClone then
		arg_1_0.dragClone:setX(arg_1_1.x + 12)
		arg_1_0.dragClone:setY(arg_1_1.y + 9)
	end

	arg_1_0:onDragMoveEquipment(arg_1_1)

	return true
end

function UIItem.onDragMoveEquipment(arg_2_0, arg_2_1)
	local var_2_0 = rootWidget:recursiveGetChildByPos(arg_2_1, true)

	if var_2_0 and string.find(var_2_0:getId(), "equipSlot") and var_2_0:getId() ~= "equipSlot3" then
		local var_2_1 = arg_2_0:getItem()

		if not var_2_1 then
			return
		end

		local var_2_2 = "$var-text-cip-color-green"
		local var_2_3 = tonumber(string.match(var_2_0:getId(), "%d+"))
		local var_2_4, var_2_5 = modules.game_actionbar.isValidEquipSlot(var_2_1, var_2_3)

		if not var_2_4 then
			var_2_2 = "$var-text-cip-store-red"

			if var_0_0 then
				var_0_0:setText(var_2_5)
			else
				var_0_0 = g_ui.createWidget("UILabel", rootWidget)

				var_0_0:setId("toolTip")
				var_0_0:setTextAlign(AlignNone)
				var_0_0:setTextOffset(topoint(3 .. " " .. 2))
				var_0_0:setText(var_2_5)
				var_0_0:setFont("Verdana Bold-11px")
				var_0_0:resizeToText()
				var_0_0:resize(var_0_0:getWidth() + 8, var_0_0:getHeight() + 4)
				var_0_0:setBackgroundColor("#c0c0c0")
				var_0_0:setColor("#3f3f3f")
				var_0_0:setBorderWidth(1)
				var_0_0:setBorderColor("#000000")
			end
		end

		if var_2_4 and var_0_0 then
			var_0_0:destroy()

			var_0_0 = nil
		end

		var_2_0:setBorderWidth(1)
		var_2_0:setBorderColor(var_2_2)
	elseif var_0_0 then
		var_0_0:destroy()

		var_0_0 = nil
	end

	if var_0_0 then
		var_0_0:setX(arg_2_1.x + 12)
		var_0_0:setY(arg_2_1.y + 46)
	end
end

function UIItem.onDragEnter(arg_3_0, arg_3_1)
	if arg_3_0:isVirtual() and not arg_3_0:isDraggable() then
		return false
	end

	local var_3_0 = arg_3_0:getItem()

	if not var_3_0 or var_3_0:getId() == 0 then
		return false
	end

	if not var_3_0 and arg_3_0:getImageSource() == "" then
		return false
	end

	arg_3_0:setBorderWidth(1)

	arg_3_0.currentDragThing = var_3_0

	g_mouse.pushCursor("target")

	if not var_3_0:isNotMoveable() then
		local var_3_1 = g_ui.createWidget("DragItem")

		var_3_1:setParent(m_interface.getRootPanel():getParent())
		var_3_1:setItemId(var_3_0:getStoreId() > 0 and var_3_0:getStoreId() or var_3_0:getId())
		var_3_1:setItemSubType(var_3_0:getSubType())
		var_3_1:setX(arg_3_1.x + 12)
		var_3_1:setY(arg_3_1.y + 9)

		arg_3_0.dragClone = var_3_1
	end

	return true
end

function UIItem.onDragLeave(arg_4_0, arg_4_1, arg_4_2)
	if var_0_0 then
		var_0_0:destroy()

		var_0_0 = nil
	end

	if arg_4_0:isVirtual() and not arg_4_0:isDraggable() then
		return false
	end

	arg_4_0.currentDragThing = nil

	g_mouse.popCursor("target")
	arg_4_0:setBorderWidth(0)

	arg_4_0.hoveredWho = nil

	if arg_4_0.dragClone then
		arg_4_0.dragClone:destroy()

		arg_4_0.dragClone = nil
	end

	return true
end

function UIItem.onDrop(arg_5_0, arg_5_1, arg_5_2, arg_5_3)
	if var_0_0 then
		var_0_0:destroy()

		var_0_0 = nil
	end

	arg_5_0:setBorderWidth(0)

	if not arg_5_0:canAcceptDrop(arg_5_1, arg_5_2) and not arg_5_3 then
		return false
	end

	local var_5_0 = arg_5_1.currentDragThing

	if not var_5_0 or not var_5_0:isItem() then
		return false
	end

	local var_5_1 = rootWidget:recursiveGetChildByPos(arg_5_2, true)
	local var_5_2 = arg_5_0:backwardsGetWidgetById("tabBar") and arg_5_0 or var_5_1

	if var_5_2 and var_5_2:backwardsGetWidgetById("tabBar") then
		if var_5_2:getParent():getParent().locked then
			return false
		end

		modules.game_actionbar.assignItem(var_5_2:getParent(), var_5_0:getId(), var_5_0:getTier(), true)

		return true
	end

	if var_5_1 and var_5_1:getParent() then
		local var_5_3 = var_5_1:getParent():getId()
		local var_5_4 = tonumber(string.match(var_5_3 or "", "actionButton(%d)"))

		if var_5_4 and var_5_4 >= 1 and var_5_4 <= 3 then
			local var_5_5 = var_5_1:getParent():getParent()

			if var_5_5 and var_5_5.button then
				modules.game_actionbar.assignMultiItem(var_5_5.button, var_5_4, var_5_0:getId(), var_5_0:getTier(), true)

				return true
			end
		end
	end

	if var_5_1 and string.find(var_5_1:getId(), "equipSlot") then
		modules.game_actionbar.onDropPresetItem(var_5_1, var_5_0)

		return true
	end

	if var_5_1:getId() == "slot5" and var_5_1:getChildById("slot5Dual"):isVisible() then
		return false
	end

	if arg_5_0.selectable then
		if var_5_0:isPickupable() then
			local var_5_6 = Item.create(var_5_0:getId(), var_5_0:getCountOrSubType())

			var_5_6:setTier(var_5_0:getTier())
			arg_5_0:setItem(var_5_6)

			return true
		end

		return false
	end

	local var_5_7 = arg_5_0.position

	if not var_5_7 then
		return false
	end

	local var_5_8 = var_5_0:getPosition() or {
		z = 0,
		x = 0,
		y = 0
	}

	if var_5_8.x == var_5_7.x and var_5_8.y == var_5_7.y and var_5_8.z == var_5_7.z then
		return false
	end

	if var_5_7.y == 32 or var_5_7.y == 33 then
		return false
	end

	if var_5_0:getCount() > 1 then
		m_interface.moveStackableItem(var_5_0, var_5_7)
	else
		local var_5_9 = modules.game_containers.useManualSort()

		if var_5_0:isContainer() then
			local var_5_10 = true
			local var_5_11 = rootWidget:recursiveGetChildByPos(arg_5_2, false)

			if var_5_11 and (var_5_11:getClassName() == "UIItem" or var_5_11:getClassName() == "Item") and var_5_11:getItem() and not var_5_11:isVirtual() then
				local var_5_12 = var_5_11:getItem():getPosition()

				if m_settings.getOption("stowContainer") and var_5_12.x == 65535 and var_5_12.y == 65 and var_5_12.z == 1 and var_5_11:getItemId() == 28750 then
					modules.game_stash.stowContainerContent(var_5_0, var_5_7, true)

					var_5_10 = false
				end
			end

			if var_5_10 then
				g_game.move(var_5_0, var_5_7, 1, var_5_9)
			end
		else
			g_game.move(var_5_0, var_5_7, 1, var_5_9)
		end
	end

	arg_5_0:setBorderWidth(0)

	return true
end

function UIItem.onDestroy(arg_6_0)
	if arg_6_0 == g_ui.getDraggingWidget() and arg_6_0.hoveredWho then
		arg_6_0.hoveredWho:setBorderWidth(0)
	end

	if arg_6_0.hoveredWho then
		arg_6_0.hoveredWho = nil
	end

	if arg_6_0.dragClone then
		arg_6_0.dragClone:destroy()

		arg_6_0.dragClone = nil
	end
end

function UIItem.onHoverChange(arg_7_0, arg_7_1)
	UIWidget.onHoverChange(arg_7_0, arg_7_1)

	if arg_7_0:isVirtual() and not arg_7_0.clone or not arg_7_0:isDraggable() and not arg_7_0.clone then
		arg_7_0:setBorderWidth(0)

		return
	end

	local var_7_0 = g_ui.getDraggingWidget()

	if var_7_0 then
		if arg_7_0 == var_7_0 and arg_7_1 then
			var_7_0:setBorderWidth(1)
		else
			var_7_0:setBorderWidth(0)
		end
	end

	if var_7_0 and arg_7_0 ~= var_7_0 then
		local var_7_1 = var_7_0:getClassName() == "UIGameMap"
		local var_7_2 = var_7_0:getClassName() == "UIItem" and not var_7_0:isVirtual()

		if arg_7_1 and (var_7_2 or var_7_1) then
			arg_7_0:setBorderWidth(1)

			var_7_0.hoveredWho = arg_7_0
		else
			arg_7_0:setBorderWidth(0)

			var_7_0.hoveredWho = nil
		end
	end
end

function UIItem.onMouseRelease(arg_8_0, arg_8_1, arg_8_2)
	if arg_8_0.cancelNextRelease then
		arg_8_0.cancelNextRelease = false

		return true
	end

	if arg_8_0:isVirtual() then
		return false
	end

	local var_8_0 = arg_8_0:getItem()

	if not var_8_0 or not arg_8_0:containsPoint(arg_8_1) then
		return false
	end

	if m_settings.getOption("classicControl") == 1 and (g_mouse.isPressed(MouseLeftButton) and arg_8_2 == MouseRightButton or g_mouse.isPressed(MouseRightButton) and arg_8_2 == MouseLeftButton) then
		g_game.look(var_8_0)

		arg_8_0.cancelNextRelease = true

		return true
	elseif m_interface.processMouseAction(nil, arg_8_1, arg_8_2, nil, var_8_0, var_8_0, nil, nil) then
		return true
	end

	return false
end

function UIItem.canAcceptDrop(arg_9_0, arg_9_1, arg_9_2)
	local var_9_0 = rootWidget:recursiveGetChildByPos(arg_9_2, true)

	if var_9_0 and string.find(var_9_0:getId(), "equipSlot") and var_9_0:getId() ~= "equipSlot3" then
		return true
	end

	if not arg_9_0.selectable and (arg_9_0:isVirtual() and not arg_9_0.clone or not arg_9_0:isDraggable() and not arg_9_0.clone) then
		return false
	end

	if not arg_9_1 or not arg_9_1.currentDragThing then
		return false
	end

	local var_9_1 = rootWidget:recursiveGetChildrenByPos(arg_9_2)

	for iter_9_0 = 1, #var_9_1 do
		local var_9_2 = var_9_1[iter_9_0]

		if var_9_2 == arg_9_0 then
			return true
		elseif not var_9_2:isPhantom() then
			return false
		end
	end

	error("Widget " .. arg_9_0:getId() .. " not in drop list.")

	return false
end

function UIItem.onClick(arg_10_0, arg_10_1)
	g_client.onReleaseFocusedWidgets()

	if not arg_10_0.selectable or not arg_10_0.editable then
		return
	end

	if modules.game_itemselector then
		modules.game_itemselector.show(arg_10_0)
	end
end

function UIItem.onItemChange(arg_11_0)
	local var_11_0

	if arg_11_0:getItem() and arg_11_0:getItem():getTooltip():len() > 0 then
		var_11_0 = arg_11_0:getItem():getTooltip()
	end

	arg_11_0:setTooltip(var_11_0)
end
