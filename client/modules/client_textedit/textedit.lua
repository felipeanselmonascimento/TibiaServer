local var_0_0

function init()
	g_ui.importStyle("textedit")
	connect(g_game, {
		onGameEnd = destroyWindow
	})
end

function terminate()
	disconnect(g_game, {
		onGameEnd = destroyWindow
	})
	destroyWindow()
end

function destroyWindow()
	if var_0_0 then
		var_0_0:destroy()

		var_0_0 = nil
	end
end

function show(arg_4_0, arg_4_1, arg_4_2)
	if type(arg_4_0) == "userdata" then
		local var_4_0 = arg_4_0

		function arg_4_2(arg_5_0)
			var_4_0:setText(arg_5_0)
		end

		arg_4_0 = var_4_0:getText()
	elseif type(arg_4_0) == "number" then
		arg_4_0 = tostring(arg_4_0)
	elseif type(arg_4_0) == "nil" then
		arg_4_0 = ""
	elseif type(arg_4_0) ~= "string" then
		return error("Invalid text type for client_textedit: " .. type(arg_4_0))
	end

	if type(arg_4_1) == "function" then
		local var_4_1 = arg_4_2

		arg_4_2 = arg_4_1
		arg_4_1 = arg_4_2
	end

	arg_4_1 = arg_4_1 or {}

	if var_0_0 then
		destroyWindow()
	end

	local var_4_2

	if arg_4_1.multiline then
		var_4_2 = g_ui.createWidget("MultilineTextEditWindow", rootWidget)
		var_4_2.text = var_4_2.textPanel.text
	else
		var_4_2 = g_ui.createWidget("SinglelineTextEditWindow", rootWidget)
	end

	local function var_4_3(arg_6_0)
		if type(arg_4_1.range) == "table" then
			local var_6_0 = tonumber(arg_6_0)

			return var_6_0 >= arg_4_1.range[1] and var_6_0 <= arg_4_1.range[2]
		elseif type(arg_4_1.validation) == "string" and arg_4_1.validation:len() > 0 then
			return #regexMatch(arg_6_0, arg_4_1.validation) == 1
		end

		return true
	end

	local function var_4_4()
		var_4_2:destroy()
	end

	local function var_4_5()
		local var_8_0 = var_4_2.text:getText()

		if not var_4_3(var_8_0) then
			return
		end

		var_4_4()

		if arg_4_2 then
			arg_4_2(var_8_0)
		end
	end

	var_4_2.buttons.ok.onClick = var_4_5
	var_4_2.buttons.cancel.onClick = var_4_4

	if not arg_4_1.multiline then
		var_4_2.onEnter = var_4_5
	end

	var_4_2.onEscape = var_4_4

	var_4_2:insertLuaCall("onDestroy")

	function var_4_2.onDestroy()
		if var_4_2 == var_0_0 then
			var_0_0 = nil
		end
	end

	if arg_4_1.title then
		var_4_2:setText(arg_4_1.title)
	end

	if arg_4_1.description then
		var_4_2.description:show()
		var_4_2.description:setText(arg_4_1.description)
	end

	if type(arg_4_1.examples) == "table" and #arg_4_1.examples > 0 then
		var_4_2.examples:show()

		for iter_4_0, iter_4_1 in ipairs(arg_4_1.examples) do
			var_4_2.examples:addOption(iter_4_1[1], iter_4_1[2])
		end

		function var_4_2.examples.onOptionChange(arg_10_0, arg_10_1, arg_10_2)
			var_4_2.text:setText(arg_10_2)
			var_4_2.text:setCursorPos(-1)
		end
	end

	var_4_2.text:setText(arg_4_0)
	var_4_2.text:setCursorPos(-1)

	function var_4_2.text.onTextChange(arg_11_0, arg_11_1)
		if var_4_3(arg_11_1) then
			var_4_2.buttons.ok:enable()

			if g_app.isMobile() then
				var_4_5()
			end
		else
			var_4_2.buttons.ok:disable()
		end
	end

	if type(arg_4_1.width) == "number" then
		var_4_2:setWidth(arg_4_1.width)
	end

	var_0_0 = var_4_2

	var_0_0:raise()
	var_0_0:focus()

	if g_app.isMobile() then
		var_4_2.text:focus()

		local var_4_6 = 0

		if arg_4_1.multiline then
			var_4_6 = 1
		end

		g_window.showTextEditor(var_4_2:getText(), var_4_2.description:getText(), var_4_2.text:getText(), var_4_6)
	end

	return var_0_0
end

function hide()
	destroyWindow()
end

function edit(...)
	return show(...)
end

function singlelineEditor(arg_14_0, arg_14_1)
	return show(arg_14_0, {}, arg_14_1)
end

function multilineEditor(arg_15_0, arg_15_1, arg_15_2)
	return show(arg_15_1, {
		multiline = true,
		description = arg_15_0
	}, arg_15_2)
end
