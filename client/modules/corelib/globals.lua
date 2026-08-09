rootWidget = g_ui.getRootWidget()

rootWidget:insertLuaCall("onGeometryChange")

G = G or {}

function scheduleEvent(arg_1_0, arg_1_1, arg_1_2)
	local var_1_0 = "lua"
	local var_1_1 = debug.getinfo(2, "Sl")

	if var_1_1 then
		var_1_0 = var_1_1.short_src .. ":" .. var_1_1.currentline
	end

	local var_1_2 = g_dispatcher.scheduleEvent(var_1_0, arg_1_0, arg_1_1, arg_1_2)

	var_1_2._callback = arg_1_0

	return var_1_2
end

function addEvent(arg_2_0, arg_2_1)
	local var_2_0 = "lua"
	local var_2_1 = debug.getinfo(2, "Sl")

	if var_2_1 then
		var_2_0 = var_2_1.short_src .. ":" .. var_2_1.currentline
	end

	local var_2_2 = g_dispatcher.addEvent(var_2_0, arg_2_0, arg_2_1)

	var_2_2._callback = arg_2_0

	return var_2_2
end

function cycleEvent(arg_3_0, arg_3_1)
	local var_3_0 = "lua"
	local var_3_1 = debug.getinfo(2, "Sl")

	if var_3_1 then
		var_3_0 = var_3_1.short_src .. ":" .. var_3_1.currentline
	end

	local var_3_2 = g_dispatcher.cycleEvent(var_3_0, arg_3_0, arg_3_1)

	var_3_2._callback = arg_3_0

	return var_3_2
end

function periodicalEvent(arg_4_0, arg_4_1, arg_4_2, arg_4_3)
	arg_4_2 = arg_4_2 or 30
	arg_4_3 = arg_4_3 or arg_4_2

	local var_4_0

	local function var_4_1()
		if arg_4_1 and not arg_4_1() then
			var_4_1 = nil

			return
		end

		arg_4_0()
		scheduleEvent(var_4_1, arg_4_2)
	end

	scheduleEvent(function()
		var_4_1()
	end, arg_4_3)
end

function removeEvent(arg_7_0)
	if arg_7_0 then
		arg_7_0:cancel()

		arg_7_0._callback = nil
	end
end
