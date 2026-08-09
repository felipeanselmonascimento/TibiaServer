g_videoPlayer = {
	players = {}
}

local function var_0_0(arg_1_0)
	local var_1_0 = g_window.getMousePosition()
	local var_1_1 = arg_1_0.mousePos

	if var_1_0.x == var_1_1.x and var_1_0.y == var_1_1.y then
		g_effects.fadeOut(arg_1_0.timeline, 250)
		g_mouse.pushCursor("hidden")
	end

	arg_1_0.mousePos = var_1_0
	arg_1_0.mouseCheckEvent = scheduleEvent(function()
		var_0_0(arg_1_0)
	end, 3000)
end

local function var_0_1(arg_3_0, arg_3_1, arg_3_2)
	if arg_3_2.x ~= 0 or arg_3_2.y ~= 0 then
		if arg_3_0.mouseCheckEvent then
			removeEvent(arg_3_0.mouseCheckEvent)

			arg_3_0.mouseCheckEvent = nil
		end

		arg_3_0.timeline:setOpacity(1)
		g_mouse.popCursor("hidden")

		arg_3_0.mousePos = arg_3_1
		arg_3_0.mouseCheckEvent = scheduleEvent(function()
			var_0_0(arg_3_0)
		end, 2000)
	end

	return true
end

local function var_0_2(arg_5_0, arg_5_1)
	if arg_5_0.mouseCheckEvent then
		removeEvent(arg_5_0.mouseCheckEvent)

		arg_5_0.mouseCheckEvent = nil
	end

	if arg_5_1 then
		if arg_5_0.fadeEvent then
			removeEvent(arg_5_0.fadeEvent)

			arg_5_0.fadeEvent = nil
		end

		arg_5_0.timeline:setOpacity(1)

		arg_5_0.mousePos = g_window.getMousePosition()
		arg_5_0.mouseCheckEvent = scheduleEvent(function()
			var_0_0(arg_5_0)
		end, 2000)
	elseif not arg_5_0.fadeEvent then
		arg_5_0.fadeEvent = scheduleEvent(function()
			g_effects.fadeOut(arg_5_0.timeline, 250)

			arg_5_0.fadeEvent = nil
		end, 1000)
	end
end

local function var_0_3(arg_8_0)
	arg_8_0.video:play()
	arg_8_0.timeline.playPause:setOn(true)
end

local function var_0_4(arg_9_0)
	arg_9_0.video:pause()
	arg_9_0.timeline.playPause:setOn(false)
end

local function var_0_5(arg_10_0)
	if arg_10_0.timeline.playPause:isOn() then
		arg_10_0.video:pause()
	else
		arg_10_0.video:play()
	end

	arg_10_0.timeline.playPause:setOn(not arg_10_0.timeline.playPause:isOn())
end

local var_0_6 = false

local function var_0_7(arg_11_0)
	local var_11_0 = arg_11_0.video:isPaused()

	var_0_4(arg_11_0)

	if arg_11_0.timeline.fullscreen:isOn() then
		if not var_0_6 then
			g_window.setFullscreen(false)
		end

		arg_11_0.resizeRight:show()
		arg_11_0.resizeBottom:show()
		arg_11_0:setSize(arg_11_0.size)
	else
		var_0_6 = g_window.isFullscreen()

		if not var_0_6 then
			g_window.setFullscreen(true)
		end

		arg_11_0.resizeRight:hide()
		arg_11_0.resizeBottom:hide()
		scheduleEvent(function()
			arg_11_0.size = arg_11_0:getSize()

			arg_11_0:setSize(g_window.getSize())
		end, 100)
	end

	arg_11_0.timeline.fullscreen:setOn(not arg_11_0.timeline.fullscreen:isOn())

	if not var_11_0 then
		var_0_3(arg_11_0)
	end
end

local function var_0_8(arg_13_0, arg_13_1)
	local var_13_0 = arg_13_0:getParent():getParent()

	var_0_4(var_13_0)

	return true
end

local function var_0_9(arg_14_0)
	arg_14_0:getParent():getParent().video:seek(arg_14_0.seek, true)

	return true
end

local var_0_10

local function var_0_11(arg_15_0, arg_15_1, arg_15_2)
	if arg_15_2.x ~= 0 then
		local var_15_0 = arg_15_0:getParent():getParent()

		if not var_0_10 then
			var_0_10 = scheduleEvent(function()
				arg_15_1 = g_window.getMousePosition()

				local var_16_0 = arg_15_0:getPosition().x
				local var_16_1 = math.max(0, math.min(var_15_0.timeline.bar:getWidth(), arg_15_1.x - var_16_0))
				local var_16_2 = var_15_0.video
				local var_16_3 = math.floor(var_16_1 / var_15_0.timeline.bar:getWidth() * var_16_2:getTotalFrames())

				arg_15_0.seek = var_16_3

				var_16_2:seek(arg_15_0.seek, true)

				var_0_10 = nil
			end, 100)
		end
	end
end

local function var_0_12(arg_17_0)
	local var_17_0 = arg_17_0:getParent():getParent()
	local var_17_1 = g_window.getMousePosition()
	local var_17_2 = arg_17_0:getPosition().x
	local var_17_3 = math.max(0, math.min(var_17_0.timeline.bar:getWidth(), var_17_1.x - var_17_2))
	local var_17_4 = var_17_0.video
	local var_17_5 = math.floor(var_17_3 / var_17_0.timeline.bar:getWidth() * var_17_4:getTotalFrames())

	var_17_4:seek(var_17_5, var_17_4:isPaused())
end

local function var_0_13(arg_18_0, arg_18_1)
	return true
end

local function var_0_14(arg_19_0)
	return true
end

local function var_0_15(arg_20_0, arg_20_1, arg_20_2)
	if arg_20_2.x ~= 0 then
		local var_20_0 = arg_20_0:getParent():getParent()

		arg_20_1 = g_window.getMousePosition()

		local var_20_1 = arg_20_0:getPosition().x
		local var_20_2 = math.max(0, math.min(var_20_0.timeline.volume:getWidth(), arg_20_1.x - var_20_1))
		local var_20_3 = var_20_0.video
		local var_20_4 = math.floor(var_20_2 / var_20_0.timeline.volume:getWidth() * 100)
		local var_20_5 = math.min(100, var_20_4)
		local var_20_6 = math.max(0, var_20_5)

		var_20_3:setVolume(var_20_6 / 100)
		var_20_0.timeline.volumeFill:setWidth(var_20_0.timeline.volume:getWidth() * (var_20_6 / 100))
	end
end

local function var_0_16(arg_21_0)
	local var_21_0 = arg_21_0:getParent():getParent()
	local var_21_1 = g_window.getMousePosition()
	local var_21_2 = arg_21_0:getPosition().x
	local var_21_3 = math.max(0, math.min(var_21_0.timeline.volume:getWidth(), var_21_1.x - var_21_2))
	local var_21_4 = var_21_0.video
	local var_21_5 = math.floor(var_21_3 / var_21_0.timeline.volume:getWidth() * 100)
	local var_21_6 = math.min(100, var_21_5)
	local var_21_7 = math.max(0, var_21_6)

	var_21_4:setVolume(var_21_7 / 100)
	var_21_0.timeline.volumeFill:setWidth(var_21_0.timeline.volume:getWidth() * (var_21_7 / 100))
end

local function var_0_17(arg_22_0)
	local var_22_0 = math.floor(arg_22_0 / 60)

	arg_22_0 = arg_22_0 % 60

	return string.format("%d:%02d", var_22_0, arg_22_0)
end

local function var_0_18(arg_23_0)
	local var_23_0 = arg_23_0:getParent()
	local var_23_1 = arg_23_0:getElapsed()
	local var_23_2 = arg_23_0:getDuration()
	local var_23_3 = var_0_17(var_23_1)
	local var_23_4 = var_0_17(var_23_2)
	local var_23_5 = string.format("%s / %s", var_23_3, var_23_4)

	var_23_0.timeline.time:setText(var_23_5)
	var_23_0.timeline.fill:setWidth(var_23_0.timeline.bar:getWidth() * (arg_23_0:getCurrentFrame() / arg_23_0:getTotalFrames()))
end

local function var_0_19(arg_24_0)
	local var_24_0 = arg_24_0:getParent()
	local var_24_1 = arg_24_0:getElapsed()
	local var_24_2 = arg_24_0:getDuration()
	local var_24_3 = var_0_17(var_24_1)
	local var_24_4 = var_0_17(var_24_2)
	local var_24_5 = string.format("%s / %s", var_24_3, var_24_4)

	var_24_0.timeline.time:setText(string.format("%s / %s", var_24_4, var_24_4))
	var_24_0.timeline.time:setWidth(var_24_0.timeline.time:getTextSize().width)
	var_0_18(arg_24_0)
end

local function var_0_20(arg_25_0)
	local var_25_0 = arg_25_0:getParent()

	var_0_18(arg_25_0)
	var_25_0.timeline.playPause:setOn(false)
end

function g_videoPlayer.create(arg_26_0, arg_26_1, arg_26_2, arg_26_3)
	local var_26_0 = g_videoPlayer.players[arg_26_1]

	if var_26_0 then
		g_videoPlayer.destroy(var_26_0)
	end

	g_videoPlayer.players[arg_26_1] = g_ui.displayUI("video_player")

	local var_26_1 = g_videoPlayer.players[arg_26_1]

	var_26_1:setSize({
		width = arg_26_2,
		height = arg_26_3
	})

	var_26_1.size = var_26_1:getSize()

	var_26_1.timeline.title:setText(arg_26_0)

	var_26_1.timeline.bar.onDragEnter = var_0_8
	var_26_1.timeline.bar.onDragLeave = var_0_9
	var_26_1.timeline.bar.onDragMove = var_0_11
	var_26_1.timeline.bar.onClick = var_0_12

	connect(var_26_1.video, {
		onLoaded = var_0_19,
		onNewFrame = var_0_18,
		onVideoEnd = var_0_20
	})
	var_26_1.video:setVideoSource(arg_26_1)
	var_0_2(var_26_1, false)

	function var_26_1.onHoverChange(arg_27_0, arg_27_1)
		var_0_2(var_26_1, arg_27_1)
	end

	var_26_1.onMouseMove = var_0_1

	function var_26_1.timeline.bar.onHoverChange(arg_28_0, arg_28_1)
		var_0_2(var_26_1, arg_28_1)
	end

	function var_26_1.timeline.playPause.onHoverChange(arg_29_0, arg_29_1)
		var_0_2(var_26_1, arg_29_1)
	end

	function var_26_1.timeline.fullscreen.onHoverChange(arg_30_0, arg_30_1)
		var_0_2(var_26_1, arg_30_1)
	end

	function var_26_1.onClick()
		var_0_5(var_26_1)
	end

	function var_26_1.timeline.playPause.onClick()
		var_0_5(var_26_1)
	end

	function var_26_1.timeline.fullscreen.onClick()
		var_0_7(var_26_1)
	end

	function var_26_1.onKeyPress(arg_34_0, arg_34_1)
		if arg_34_1 == KeyEscape and var_26_1.timeline.fullscreen:isOn() then
			var_0_7(var_26_1)
		end

		return true
	end

	var_26_1.timeline.volume.onDragEnter = var_0_13
	var_26_1.timeline.volume.onDragLeave = var_0_14
	var_26_1.timeline.volume.onDragMove = var_0_15
	var_26_1.timeline.volume.onClick = var_0_16

	var_26_1.timeline.volumeFill:setWidth(var_26_1.timeline.volume:getWidth() * (var_26_1.video:getVolume() / 1))
	var_0_3(var_26_1)

	return var_26_1
end

function g_videoPlayer.destroy(arg_35_0)
	if type(arg_35_0) == "string" then
		arg_35_0 = g_videoPlayer.players[arg_35_0]
	end

	if not arg_35_0 or not arg_35_0:isVisible() then
		return
	end

	disconnect(arg_35_0.video, {
		onLoaded = var_0_19,
		onNewFrame = var_0_18,
		onVideoEnd = var_0_20
	})

	for iter_35_0, iter_35_1 in pairs(g_videoPlayer.players) do
		if iter_35_1 == arg_35_0 then
			g_videoPlayer.players[iter_35_0] = nil

			break
		end
	end

	arg_35_0:destroy()
end

function g_videoPlayer.terminate()
	for iter_36_0, iter_36_1 in pairs(g_videoPlayer.players) do
		g_videoPlayer.destroy(iter_36_1)
	end

	g_videoPlayer.players = {}
end
