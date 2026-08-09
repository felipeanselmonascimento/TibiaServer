tibiaInspect = nil

function init()
	tibiaInspect = g_ui.displayUI("styles/inspectItem")

	hide()
	connect(g_game, {
		onInspection = onInspection,
		onGameStart = hide,
		onGameEnd = hide
	})
end

function terminate()
	if tibiaInspect then
		tibiaInspect:destroy()

		tibiaInspect = nil
	end

	disconnect(g_game, {
		onInspection = onInspection,
		onGameStart = hide,
		onGameEnd = hide
	})
end

function toggle()
	if tibiaInspect:isVisible() then
		tibiaInspect:hide()
		g_client.setInputLockWidget(nil)
	else
		tibiaInspect:show(true)
		g_client.setInputLockWidget(tibiaInspect)
	end
end

function hide()
	tibiaInspect:hide()
	g_client.setInputLockWidget(nil)
end

function show()
	tibiaInspect:show(true)
	g_client.setInputLockWidget(tibiaInspect)
end

function onInspection(arg_6_0, arg_6_1, arg_6_2, arg_6_3, arg_6_4)
	if arg_6_0 > 0 then
		return
	end

	show()

	if #arg_6_4 == 3 then
		tibiaInspect.contentPanel.name:setWidth(170)
	elseif #arg_6_4 == 2 then
		tibiaInspect.contentPanel.name:setWidth(240)
	elseif #arg_6_4 == 1 then
		tibiaInspect.contentPanel.name:setWidth(315)
	end

	tibiaInspect.contentPanel.item:setItemId(arg_6_2:getId())
	tibiaInspect.contentPanel.item:getItem():setTier(arg_6_2:getTier())
	tibiaInspect.contentPanel.name:setText("You are inspecting: " .. arg_6_1)

	for iter_6_0 = 1, 3 do
		local var_6_0 = tibiaInspect:recursiveGetChildById("imbuiSlot" .. iter_6_0)

		var_6_0:setVisible(false)
		var_6_0:setImageSource("/images/game/imbuing/slot-inactive")
		var_6_0:setImageClip("0 0 64 64")
	end

	for iter_6_1, iter_6_2 in pairs(arg_6_4) do
		local var_6_1 = tibiaInspect:recursiveGetChildById("imbuiSlot" .. 4 - iter_6_1)

		var_6_1:setVisible(true)

		if iter_6_2 > 0 then
			var_6_1:setImageSource("/images/game/imbuing/imbuement-icons-64")
			var_6_1:setImageClip(getFramePosition(iter_6_2, 64, 64, 21) .. " 64 64")
		end
	end

	tibiaInspect.contentPanel.itemInfo:destroyChildren()

	for iter_6_3, iter_6_4 in pairs(arg_6_3) do
		local var_6_2 = g_ui.createWidget("InspectLabel", tibiaInspect.contentPanel.itemInfo)

		var_6_2.label:setText(iter_6_4.detail .. ":")
		var_6_2.content:setText(iter_6_4.description)

		if var_6_2.content:isTextWraped() then
			local var_6_3 = var_6_2.content:getWrappedLinesCount()

			if var_6_3 == 1 then
				var_6_2:setSize(tosize("270 " .. 19 * (var_6_3 + 1)))
			else
				var_6_2:setSize(tosize("270 " .. 21 * var_6_3))
			end
		end
	end
end
