if not ImbuementSelection then
	ImbuementSelection = {}
end

ImbuementSelection.__index = ImbuementSelection

local var_0_0 = ImbuementSelection

function ImbuementSelection.startUp()
	var_0_0.pickItem = g_ui.createWidget("UIWidget")

	var_0_0.pickItem:setVisible(false)
	var_0_0.pickItem:setFocusable(false)

	var_0_0.pickItem.onMouseRelease = var_0_0.onChooseItemMouseRelease
end

function ImbuementSelection.shutdown(arg_2_0)
	if arg_2_0.pickItem then
		arg_2_0.pickItem:destroy()

		arg_2_0.pickItem = nil
	end
end

function ImbuementSelection.selectItem(arg_3_0)
	if not arg_3_0.pickItem then
		arg_3_0:startUp()
	end

	if g_ui.isMouseGrabbed() then
		return
	end

	g_mouse.updateGrabber(arg_3_0.pickItem, "target")
	arg_3_0.pickItem:grabMouse()
	g_mouse.pushCursor("target")
end

function ImbuementSelection.onChooseItemMouseRelease(arg_4_0, arg_4_1, arg_4_2)
	local var_4_0

	if arg_4_2 == MouseLeftButton then
		local var_4_1 = m_interface.getRootPanel():recursiveGetChildByPos(arg_4_1, false)

		if var_4_1 then
			if var_4_1:getClassName() == "UIGameMap" then
				local var_4_2 = var_4_1:getTile(arg_4_1)

				if var_4_2 then
					local var_4_3 = var_4_2:getTopMoveThing()

					if var_4_3 and var_4_3:isItem() then
						var_4_0 = var_4_3
					end
				end
			elseif var_4_1:getClassName() == "UIItem" and not var_4_1:isVirtual() then
				var_4_0 = var_4_1:getItem()
			end
		end
	end

	if var_4_0 and var_4_0:isPickupable() then
		g_game.selectImbuementItem(var_4_0:getId(), var_4_0:getPosition(), var_4_0:getStackPos())
	else
		modules.game_textmessage.displayFailureMessage(tr("Sorry, not possible."))
	end

	Imbuement:show()
	g_mouse.updateGrabber(var_0_0.pickItem, "target")
	var_0_0.pickItem:ungrabMouse()
	g_mouse.popCursor("target")

	return true
end
