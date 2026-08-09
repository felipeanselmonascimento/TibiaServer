function g_mouse.bindAutoPress(arg_1_0, arg_1_1, arg_1_2, arg_1_3, arg_1_4)
	arg_1_4 = arg_1_4 or 30

	local var_1_0 = arg_1_3 or MouseLeftButton

	connect(arg_1_0, {
		onMousePress = function(arg_2_0, arg_2_1, arg_2_2)
			if arg_2_2 ~= var_1_0 then
				return false
			end

			local var_2_0 = g_clock.millis()

			arg_1_1(arg_2_0, arg_2_1, arg_2_2, 0)
			periodicalEvent(function()
				arg_1_1(arg_2_0, g_window.getMousePosition(), arg_2_2, g_clock.millis() - var_2_0)
			end, function()
				return g_mouse.isPressed(arg_2_2)
			end, arg_1_4, arg_1_2)

			return true
		end
	})
end

function g_mouse.bindPressMove(arg_5_0, arg_5_1)
	connect(arg_5_0, {
		onMouseMove = function(arg_6_0, arg_6_1, arg_6_2)
			if arg_6_0:isPressed() then
				arg_5_1(arg_6_1, arg_6_2)

				return true
			end
		end
	})
end

function g_mouse.bindPress(arg_7_0, arg_7_1, arg_7_2)
	connect(arg_7_0, {
		onMousePress = function(arg_8_0, arg_8_1, arg_8_2)
			if not arg_7_2 or arg_7_2 == arg_8_2 then
				arg_7_1(arg_8_1, arg_8_2)

				return true
			end

			return false
		end
	})
end

if not g_mouse.grabbedMouse then
	g_mouse.grabbedMouse = {}
end

function g_mouse.updateGrabber(arg_9_0, arg_9_1)
	if not g_mouse.grabbedMouse[arg_9_0] then
		g_mouse.grabbedMouse[arg_9_0] = arg_9_1
	else
		g_mouse.grabbedMouse[arg_9_0] = nil
	end
end

function g_mouse.clearGrabber()
	for iter_10_0, iter_10_1 in pairs(g_mouse.grabbedMouse) do
		if iter_10_1 ~= "" then
			g_mouse.popCursor(iter_10_1)
		end

		iter_10_0:ungrabMouse()
	end

	g_mouse.grabbedMouse = {}
end
