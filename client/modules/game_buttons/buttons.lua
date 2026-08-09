buttonsWindow = nil
contentsPanel = nil

function init()
	buttonsWindow = g_ui.loadUI("buttons", m_interface.getRightPanel())

	buttonsWindow:disableResize()
	buttonsWindow:setup()

	contentsPanel = buttonsWindow.contentsPanel

	if not buttonsWindow.forceOpen or not contentsPanel.buttons then
		buttonsWindow:close()
	end
end

function terminate()
	buttonsWindow:destroy()
end

function takeButtons(arg_3_0)
	if not buttonsWindow.forceOpen or not contentsPanel.buttons then
		return
	end

	for iter_3_0, iter_3_1 in ipairs(arg_3_0) do
		takeButton(iter_3_1, true)
	end

	updateOrder()
end

function takeButton(arg_4_0, arg_4_1)
	if not buttonsWindow.forceOpen or not contentsPanel.buttons then
		return
	end

	arg_4_0:setParent(contentsPanel.buttons)

	if not arg_4_1 then
		updateOrder()
	end
end

function updateOrder()
	local var_5_0 = contentsPanel.buttons:getChildren()

	table.sort(var_5_0, function(arg_6_0, arg_6_1)
		return (arg_6_0.index or 1000) < (arg_6_1.index or 1000)
	end)
	contentsPanel.buttons:reorderChildren(var_5_0)

	local var_5_1 = 0

	for iter_5_0, iter_5_1 in ipairs(var_5_0) do
		if iter_5_1:isVisible() then
			var_5_1 = var_5_1 + 1
		end
	end

	if var_5_1 > 6 and buttonsWindow:getHeight() < 30 then
		buttonsWindow:setHeight(buttonsWindow:getHeight() + 22)
	end
end
