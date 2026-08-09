g_videoTooltip = {}

local var_0_0
local var_0_1
local var_0_2 = 0

local function var_0_3(arg_1_0)
	if not arg_1_0 and (not var_0_0:isVisible() or var_0_0:getOpacity() < 0.1) then
		return
	end

	local var_1_0 = g_window.getMousePosition()
	local var_1_1 = g_window.getSize()
	local var_1_2 = var_0_0:getSize()

	var_1_0.x = var_1_0.x + 1
	var_1_0.y = var_1_0.y + 1

	if var_1_1.width - (var_1_0.x + var_1_2.width) < 10 then
		var_1_0.x = var_1_0.x - var_1_2.width - 3
	else
		var_1_0.x = var_1_0.x + 10
	end

	if var_1_1.height - (var_1_0.y + var_1_2.height) < 10 then
		var_1_0.y = var_1_0.y - var_1_2.height - 3
	else
		var_1_0.y = var_1_0.y + 10
	end

	var_0_0:setPosition(var_1_0)
end

function g_videoTooltip.display(arg_2_0)
	local var_2_0 = os.time()

	if var_2_0 - var_0_2 < 0.5 then
		return
	end

	if type(arg_2_0.videoTooltip) ~= "string" or arg_2_0.videoTooltip:len() == 0 then
		return
	end

	if not var_0_0 then
		return
	end

	if var_0_1 then
		g_videoPlayer.destroy(var_0_1)

		var_0_1 = nil
	end

	disconnect(rootWidget, {
		onMouseMove = var_0_3
	})

	local var_2_1 = arg_2_0.videoTooltip
	local var_2_2, var_2_3, var_2_4 = var_2_1:match("([^|]+)|(%d+)|(%d+)")

	if not var_2_2 then
		var_2_2 = var_2_1
		var_2_3 = 320
		var_2_4 = 240
	else
		var_2_3 = tonumber(var_2_3) or 320
		var_2_4 = tonumber(var_2_4) or 240
	end

	var_0_0:setSize({
		width = var_2_3,
		height = var_2_4
	})

	var_0_1 = g_videoPlayer.create("Video Tooltip", var_2_2, var_2_3, var_2_4)

	var_0_1:setParent(var_0_0)
	var_0_0:show()
	var_0_0:raise()
	var_0_0:enable()
	g_effects.fadeIn(var_0_0, 100)
	var_0_3(true)
	connect(rootWidget, {
		onMouseMove = var_0_3
	})

	var_0_2 = var_2_0
end

function g_videoTooltip.hide()
	if var_0_0 then
		g_effects.fadeOut(var_0_0, 100)
		var_0_0:hide()

		if var_0_1 then
			g_videoPlayer.destroy(var_0_1)

			var_0_1 = nil
		end

		disconnect(rootWidget, {
			onMouseMove = var_0_3
		})
	end
end

function g_videoTooltip.init()
	addEvent(function()
		var_0_0 = g_ui.createWidget("UIWidget", rootWidget)

		var_0_0:setId("videoToolTip")
		var_0_0:setBackgroundColor("#111111cc")
		var_0_0:hide()
	end)
end

function g_videoTooltip.terminate()
	if var_0_1 then
		g_videoPlayer.destroy(var_0_1)

		var_0_1 = nil
	end

	if var_0_0 then
		var_0_0:destroy()

		var_0_0 = nil
	end

	disconnect(rootWidget, {
		onMouseMove = var_0_3
	})

	g_videoTooltip = nil
end

function UIWidget.setVideoTooltip(arg_7_0, arg_7_1)
	arg_7_0.videoTooltip = arg_7_1

	function arg_7_0.onHoverChange(arg_8_0, arg_8_1)
		if arg_8_1 then
			if arg_8_0.videoTooltip and not g_mouse.isPressed() then
				g_videoTooltip.display(arg_8_0)
			end
		else
			g_videoTooltip.hide()
		end
	end
end

function UIWidget.removeVideoTooltip(arg_9_0)
	arg_9_0.videoTooltip = nil
	arg_9_0.onHoverChange = nil
end

function UIWidget.getVideoTooltip(arg_10_0)
	return arg_10_0.videoTooltip
end

g_videoTooltip.init()
connect(g_app, {
	onTerminate = g_videoTooltip.terminate
})
