local var_0_0 = {
	[LogDebug] = "pink",
	[LogInfo] = "white",
	[LogWarning] = "yellow",
	[LogError] = "red",
	[LogFatal] = "red"
}
local var_0_1 = 128
local var_0_2 = 1000
local var_0_3 = getfenv(0)

setfenv(0, _G)

_G.commandEnv = runinsandbox("commands")

setfenv(0, var_0_3)

local var_0_4
local var_0_5
local var_0_6 = false
local var_0_7
local var_0_8
local var_0_9 = {}
local var_0_10 = 0
local var_0_11 = false
local var_0_12
local var_0_13
local var_0_14 = false
local var_0_15
local var_0_16 = {}
local var_0_17 = false
local var_0_18 = {}

local function var_0_19(arg_1_0)
	if var_0_7:isMultiline() then
		return
	end

	local var_1_0 = #var_0_9

	if var_1_0 > 0 then
		var_0_10 = math.min(math.max(var_0_10 + arg_1_0, 0), var_1_0)

		if var_0_10 > 0 then
			local var_1_1 = var_0_9[var_1_0 - var_0_10 + 1]

			var_0_7:setText(var_1_1)
			var_0_7:setCursorPos(-1)
		else
			var_0_7:clearText()
		end
	end
end

local function var_0_20()
	local var_2_0 = var_0_7:getCursorPos()

	if var_2_0 == 0 then
		return
	end

	local var_2_1 = var_0_7:getText():sub(1, var_2_0)
	local var_2_2 = {}
	local var_2_3 = table.copy(_G)

	table.merge(var_2_3, commandEnv)

	for iter_2_0, iter_2_1 in pairs(var_2_3) do
		if iter_2_0:sub(1, var_2_0) == var_2_1 then
			table.insert(var_2_2, iter_2_0)
		end
	end

	if #var_2_2 == 1 then
		var_0_7:setText(var_2_2[1])
		var_0_7:setCursorPos(-1)
	elseif #var_2_2 > 0 then
		print(">> " .. var_2_1)

		local var_2_4 = var_2_1
		local var_2_5 = false

		while not var_2_5 do
			local var_2_6 = #var_2_1 + 1

			if var_2_6 > #var_2_2[1] then
				break
			end

			local var_2_7 = var_2_1 .. var_2_2[1]:sub(var_2_6, var_2_6)

			for iter_2_2, iter_2_3 in ipairs(var_2_2) do
				if iter_2_3:sub(1, #var_2_7) ~= var_2_7 then
					var_2_5 = true
				end
			end

			if not var_2_5 then
				var_2_1 = var_2_7
			end
		end

		var_0_7:setText(var_2_1)
		var_0_7:setCursorPos(-1)

		for iter_2_4, iter_2_5 in ipairs(var_2_2) do
			print(iter_2_5)
		end
	end
end

local function var_0_21(arg_3_0)
	local var_3_0 = arg_3_0:getText()

	executeCommand(var_3_0)
	arg_3_0:clearText()

	return true
end

local function var_0_22(arg_4_0)
	if not arg_4_0:isOn() then
		arg_4_0:setOn(true)
	end

	arg_4_0:appendText("\n")
end

local function var_0_23(arg_5_0, arg_5_1, arg_5_2)
	local var_5_0, var_5_1 = string.gsub(arg_5_1, "\n", "\n")

	arg_5_0:setHeight((var_5_1 + 1) * arg_5_0.baseHeight)

	if var_5_1 == 0 and arg_5_0:isOn() then
		arg_5_0:setOn(false)
	end
end

local function var_0_24(arg_6_0, arg_6_1, arg_6_2)
	if var_0_17 then
		return
	end

	if var_0_6 then
		return
	end

	var_0_6 = true

	addLine(arg_6_1, var_0_0[arg_6_0])

	var_0_6 = false
end

function init()
	if not DEVELOPERMODE then
		return
	end

	var_0_4 = g_ui.displayUI("terminal")

	var_0_4:setVisible(false)

	var_0_4.onDoubleClick = popWindow
	var_0_5 = modules.client_topmenu.addLeftButton("terminalButton", tr("Terminal") .. " (Ctrl + T)", "/images/topbuttons/terminal", toggle)

	var_0_5:setOn(false)
	g_keyboard.bindKeyDown("Ctrl+Shift+T", toggle)

	var_0_9 = g_settings.getList("terminal-history")
	var_0_7 = var_0_4:getChildById("commandTextEdit")

	var_0_7:setHeight(var_0_7.baseHeight)
	connect(var_0_7, {
		onTextChange = var_0_23
	})
	g_keyboard.bindKeyPress("Up", function()
		var_0_19(1)
	end, var_0_7)
	g_keyboard.bindKeyPress("Down", function()
		var_0_19(-1)
	end, var_0_7)
	g_keyboard.bindKeyPress("Ctrl+C", function()
		if var_0_7:hasSelection() or not terminalSelectText:hasSelection() then
			return false
		end

		g_window.setClipboardText(terminalSelectText:getSelection())

		return true
	end, var_0_7)
	g_keyboard.bindKeyDown("Tab", var_0_20, var_0_7)
	g_keyboard.bindKeyPress("Shift+Enter", var_0_22, var_0_7)
	g_keyboard.bindKeyDown("Enter", var_0_21, var_0_7)
	g_keyboard.bindKeyDown("Escape", hide, var_0_4)

	var_0_8 = var_0_4:getChildById("terminalBuffer")
	terminalSelectText = var_0_4:getChildById("terminalSelectText")
	terminalSelectText.onDoubleClick = popWindow

	function terminalSelectText.onMouseWheel(arg_11_0, arg_11_1, arg_11_2)
		var_0_8:onMouseWheel(arg_11_1, arg_11_2)
	end

	function var_0_8.onScrollChange(arg_12_0, arg_12_1)
		terminalSelectText:setTextVirtualOffset(arg_12_1)
	end

	g_logger.setOnLog(var_0_24)

	if not g_app.isRunning() then
		g_logger.fireOldMessages()
	elseif _G.terminalLines then
		for iter_7_0, iter_7_1 in pairs(_G.terminalLines) do
			addLine(iter_7_1.text, iter_7_1.color)
		end
	end
end

function terminate()
	if not DEVELOPERMODE then
		return
	end

	g_settings.setList("terminal-history", var_0_9)
	removeEvent(var_0_15)

	if var_0_11 then
		var_0_12 = var_0_4:getPosition()
		var_0_13 = var_0_4:getSize()
	end

	local var_13_0 = {
		size = var_0_13,
		pos = var_0_12,
		poped = var_0_11
	}

	g_settings.setNode("terminal-window", var_13_0)
	g_keyboard.unbindKeyDown("Ctrl+Shift+T")
	g_logger.setOnLog(nil)
	var_0_4:destroy()
	var_0_5:destroy()

	commandEnv = nil
	_G.terminalLines = var_0_18
end

function hideButton()
	return
end

function popWindow()
	if var_0_11 then
		var_0_12 = var_0_4:getPosition()
		var_0_13 = var_0_4:getSize()

		var_0_4:fill("parent")
		var_0_4:setOn(false)
		var_0_4:getChildById("bottomResizeBorder"):disable()
		var_0_4:getChildById("rightResizeBorder"):disable()
		var_0_4:getChildById("titleBar"):hide()
		var_0_4:getChildById("terminalScroll"):setMarginTop(0)
		var_0_4:getChildById("terminalScroll"):setMarginBottom(0)
		var_0_4:getChildById("terminalScroll"):setMarginRight(0)

		var_0_11 = false
	else
		var_0_4:breakAnchors()
		var_0_4:setOn(true)

		local var_15_0 = var_0_13 or {
			width = g_window.getWidth() / 2.5,
			height = g_window.getHeight() / 4
		}

		var_0_4:setSize(var_15_0)

		local var_15_1 = var_0_12 or {
			x = 0,
			y = g_window.getHeight()
		}

		var_0_4:setPosition(var_15_1)
		var_0_4:getChildById("bottomResizeBorder"):enable()
		var_0_4:getChildById("rightResizeBorder"):enable()
		var_0_4:getChildById("titleBar"):show()
		var_0_4:getChildById("terminalScroll"):setMarginTop(18)
		var_0_4:getChildById("terminalScroll"):setMarginBottom(1)
		var_0_4:getChildById("terminalScroll"):setMarginRight(1)
		var_0_4:bindRectToParent()

		var_0_11 = true
	end
end

function toggle()
	if var_0_4:isVisible() then
		hide()
	else
		if not var_0_14 then
			local var_16_0 = g_settings.getNode("terminal-window")

			if var_16_0 then
				if var_16_0.size then
					var_0_13 = var_16_0.size
				end

				if var_16_0.pos then
					var_0_12 = var_16_0.pos
				end

				if var_16_0.poped then
					popWindow()
				end
			end

			var_0_14 = true
		end

		show()
	end
end

function show()
	var_0_4:show()
	var_0_4:raise()
	var_0_4:focus()
end

function hide()
	var_0_4:hide()
end

function disable()
	g_keyboard.unbindKeyDown("Ctrl+T")

	var_0_17 = true
end

function flushLines()
	local var_20_0 = var_0_8:getChildCount() + #var_0_16
	local var_20_1 = terminalSelectText:getText()

	for iter_20_0, iter_20_1 in pairs(var_0_16) do
		if var_20_0 > var_0_1 then
			local var_20_2 = var_0_8:getChildByIndex(1)

			if var_20_2 then
				local var_20_3 = #var_20_2:getText()

				var_20_2:destroy()
				table.remove(var_0_18, 1)

				var_20_1 = string.sub(var_20_1, var_20_3)
			end
		end

		local var_20_4 = g_ui.createWidget("TerminalLabel", var_0_8)

		var_20_4:setId("terminalLabel" .. var_20_0)
		var_20_4:setText(iter_20_1.text)
		var_20_4:setColor(iter_20_1.color)
		table.insert(var_0_18, {
			text = iter_20_1.text,
			color = iter_20_1.color
		})

		var_20_1 = var_20_1 .. "\n" .. iter_20_1.text
	end

	terminalSelectText:setText(var_20_1)

	var_0_16 = {}

	removeEvent(var_0_15)

	var_0_15 = nil
end

function addLine(arg_21_0, arg_21_1)
	if not var_0_15 then
		var_0_15 = scheduleEvent(flushLines, 10)
	end

	arg_21_0 = string.gsub(arg_21_0, "\t", "    ")

	table.insert(var_0_16, {
		text = arg_21_0,
		color = arg_21_1
	})
end

function terminalPrint(arg_22_0)
	if type(arg_22_0) == "table" then
		return print(json.encode(arg_22_0, 2))
	end

	print(tostring(arg_22_0))
end

function executeCommand(arg_23_0)
	if arg_23_0 == nil or #string.gsub(arg_23_0, "\n", "") == 0 then
		return
	end

	addLine("> " .. arg_23_0, "#ffffff")

	if g_game.getFeature(GameNoDebug) then
		addLine("Terminal is disabled on this server", "#ff8888")

		return
	end

	var_0_10 = 0

	if #var_0_9 == 0 or var_0_9[#var_0_9] ~= arg_23_0 then
		table.insert(var_0_9, arg_23_0)

		while #var_0_9 > var_0_2 do
			table.remove(var_0_9, 1)
		end
	end

	local var_23_0

	if string.sub(arg_23_0, 1, 1) == "=" then
		var_23_0 = "modules.client_terminal.terminalPrint(" .. string.sub(arg_23_0, 2) .. ")"
	else
		var_23_0 = arg_23_0
	end

	local var_23_1, var_23_2 = loadstring(var_23_0, "@")

	if not var_23_1 then
		local var_23_3 = arg_23_0:match("^([%w_]+)[%s]*.*")

		if var_23_3 then
			local var_23_4 = string.split(arg_23_0:match("^[%w_]+[%s]*(.*)"), " ")

			if commandEnv[var_23_3] and type(commandEnv[var_23_3]) == "function" then
				function var_23_1()
					modules.client_terminal.commandEnv[var_23_3](unpack(var_23_4))
				end
			elseif var_23_3 == arg_23_0 then
				addLine("ERROR: command not found", "red")

				return
			end
		end
	end

	if not var_23_1 then
		addLine("ERROR: incorrect lua syntax: " .. var_23_2:sub(5), "red")

		return
	end

	commandEnv.player = g_game.getLocalPlayer()

	setfenv(var_23_1, commandEnv)

	local var_23_5, var_23_6 = pcall(var_23_1)

	if var_23_5 then
		if var_23_6 then
			addLine(var_23_6, "white")
		end
	else
		addLine("ERROR: command failed: " .. var_23_6, "red")
	end
end

function clear()
	var_0_8:destroyChildren()
	terminalSelectText:setText("")

	var_0_16 = {}
	var_0_18 = {}
end
