windows = {}

function init()
	g_ui.importStyle("textwindow")
	connect(g_game, {
		onEditText = onGameEditText,
		onEditList = onGameEditList,
		onGameEnd = destroyWindows
	})
end

function terminate()
	disconnect(g_game, {
		onEditText = onGameEditText,
		onEditList = onGameEditList,
		onGameEnd = destroyWindows
	})
	destroyWindows()
end

function destroyWindows()
	for iter_3_0, iter_3_1 in pairs(windows) do
		iter_3_1:destroy()
		g_client.setInputLockWidget(nil)
	end

	windows = {}
end

function onGameEditText(arg_4_0, arg_4_1, arg_4_2, arg_4_3, arg_4_4, arg_4_5)
	local var_4_0 = g_ui.createWidget("TextWindow", rootWidget)

	g_client.setInputLockWidget(var_4_0)

	local var_4_1 = arg_4_2 > 0 and (#arg_4_3 == 0 or arg_4_2 > #arg_4_3)
	local var_4_2 = var_4_0:getChildById("textItem")
	local var_4_3 = var_4_0:getChildById("description")
	local var_4_4 = var_4_0:getChildById("text")
	local var_4_5 = var_4_0:getChildById("okButton")
	local var_4_6 = var_4_0:getChildById("cancelButton")
	local var_4_7 = var_4_0:getChildById("reportButton")
	local var_4_8 = var_4_0:getChildById("textScroll")

	if var_4_2:isHidden() then
		var_4_2:show()
	end

	local var_4_9 = g_things.getThingType(arg_4_1)

	if var_4_1 and var_4_9:hasAttribute(ThingAttrWritableOnce or var_4_9:hasAttribute(ThingAttrWritable)) and #arg_4_4 > 0 then
		var_4_1 = false
	end

	var_4_2:setItemId(arg_4_1)
	var_4_4:setMaxLength(arg_4_2)
	var_4_4:setText(arg_4_3)
	var_4_4:setEditable(var_4_1)
	var_4_4:setCursorVisible(var_4_1)

	local var_4_10 = "You read the following."

	if #arg_4_4 > 0 then
		var_4_10 = tr("You read the following, written by \n%s ", arg_4_4)

		var_4_3:setMarginTop(10)

		if #arg_4_5 > 0 then
			var_4_10 = var_4_10 .. tr("on %s.\n", arg_4_5)
		else
			var_4_10 = var_4_10 .. tr(".\n")
		end
	elseif #arg_4_5 > 0 then
		var_4_10 = tr("You read the following, written on \n%s.\n", arg_4_5)
	end

	if #arg_4_3 == 0 and not var_4_1 then
		var_4_10 = tr("It is empty.")
	elseif var_4_1 and #arg_4_3 == 0 then
		var_4_10 = tr("It is currently empty.\nYou can enter new text.")
	elseif var_4_1 then
		var_4_10 = var_4_10 .. tr("You can enter new text.")
	end

	if #{
		string.find(var_4_10, "\n")
	} < 2 then
		var_4_10 = var_4_10 .. "\n"
	end

	var_4_3:setText(var_4_10)

	if not var_4_1 then
		var_4_0:setText(tr("Show Text"))
		var_4_6:hide()
		var_4_6:setWidth(0)
		var_4_7:hide()
		var_4_7:setWidth(0)
		var_4_5:setMarginRight(0)
	else
		var_4_0:focusChild(var_4_4, MouseFocusReason)
		var_4_0:setText(tr("Edit Text"))
	end

	if var_4_3:getHeight() < 64 then
		var_4_3:setHeight(64)
	end

	local function var_4_11()
		var_4_4:destroy()
		var_4_0:destroy()
		g_client.setInputLockWidget(nil)
		table.removevalue(windows, var_4_0)
		scheduleEvent(function()
			rootWidget:getChildById("gameRootPanel"):focus()
		end, 50)
	end

	local function var_4_12()
		if var_4_1 then
			g_game.editText(arg_4_0, var_4_4:getText())
		end

		g_client.setInputLockWidget(nil)
		var_4_11()
	end

	local function var_4_13()
		modules.game_report.doReportText(arg_4_4, arg_4_3)
		g_client.setInputLockWidget(nil)
		var_4_11()
	end

	var_4_5.onClick = var_4_12
	var_4_6.onClick = var_4_11
	var_4_7.onClick = var_4_13

	if not var_4_1 then
		var_4_0.onEnter = var_4_12
	end

	var_4_0.onEscape = var_4_11

	table.insert(windows, var_4_0)
	var_4_4:setCursorPos(-1)
end

function onGameEditList(arg_9_0, arg_9_1, arg_9_2)
	local var_9_0 = g_ui.createWidget("TextWindow", rootWidget)

	g_client.setInputLockWidget(var_9_0)

	local var_9_1 = var_9_0:getChildById("text")
	local var_9_2 = var_9_0:getChildById("description")
	local var_9_3 = var_9_0:getChildById("okButton")
	local var_9_4 = var_9_0:getChildById("cancelButton")
	local var_9_5 = var_9_0:getChildById("reportButton")
	local var_9_6 = var_9_0:getChildById("textItem")

	if var_9_6 and not var_9_6:isHidden() then
		var_9_6:hide()
	end

	var_9_1:setMaxLength(8192)
	var_9_1:setText(arg_9_2)
	var_9_1:setEditable(true)
	var_9_2:setText(tr("Enter one name per line."))
	var_9_0:setText(tr("Edit List"))

	if var_9_2:getHeight() < 64 then
		var_9_2:setHeight(64)
	end

	local function var_9_7()
		var_9_0:destroy()
		g_client.setInputLockWidget(nil)
		table.removevalue(windows, var_9_0)
		scheduleEvent(function()
			rootWidget:getChildById("gameRootPanel"):focus()
		end, 50)
	end

	function var_9_3.onClick()
		g_game.editList(arg_9_0, arg_9_1, var_9_1:getText())
		g_client.setInputLockWidget(nil)
		var_9_7()
	end

	var_9_4.onClick = var_9_7
	var_9_0.onEscape = var_9_7
	var_9_5.onClick = var_9_7

	table.insert(windows, var_9_0)
end

function callbackCancel(arg_13_0)
	local var_13_0 = arg_13_0:recursiveGetChildById("cancelButton")

	if var_13_0 then
		var_13_0.onClick()
	end
end
