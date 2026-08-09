g_effects = {}

function g_effects.fadeIn(arg_1_0, arg_1_1, arg_1_2)
	arg_1_2 = arg_1_2 or 0
	arg_1_1 = arg_1_1 or 300

	arg_1_0:setOpacity(math.min(arg_1_2 / arg_1_1, 1))
	arg_1_0:setVisible(true)
	removeEvent(arg_1_0.fadeEvent)

	if arg_1_2 < arg_1_1 then
		removeEvent(arg_1_0.fadeEvent)

		arg_1_0.fadeEvent = scheduleEvent(function()
			g_effects.fadeIn(arg_1_0, arg_1_1, arg_1_2 + 30)
		end, 30)
	else
		arg_1_0.fadeEvent = nil
	end
end

function g_effects.fadeOut(arg_3_0, arg_3_1, arg_3_2, arg_3_3)
	arg_3_2 = arg_3_2 or 0
	arg_3_1 = arg_3_1 or 300
	arg_3_3 = arg_3_3 or false
	arg_3_2 = math.max((1 - arg_3_0:getOpacity()) * arg_3_1, arg_3_2)

	removeEvent(arg_3_0.fadeEvent)
	arg_3_0:setOpacity(math.max((arg_3_1 - arg_3_2) / arg_3_1, 0))

	if arg_3_2 < arg_3_1 then
		arg_3_0.fadeEvent = scheduleEvent(function()
			g_effects.fadeOut(arg_3_0, arg_3_1, arg_3_2 + 30, arg_3_3)
		end, 30)
	else
		arg_3_0.fadeEvent = nil

		if arg_3_3 then
			arg_3_0:hide()
			arg_3_0:setOpacity(100)
		end
	end
end

function g_effects.cancelFade(arg_5_0)
	removeEvent(arg_5_0.fadeEvent)

	arg_5_0.fadeEvent = nil
end

function g_effects.startBlink(arg_6_0, arg_6_1, arg_6_2, arg_6_3)
	arg_6_1 = arg_6_1 or 0
	arg_6_2 = arg_6_2 or 500
	arg_6_3 = arg_6_3 or true

	removeEvent(arg_6_0.blinkEvent)
	removeEvent(arg_6_0.blinkStopEvent)

	arg_6_0.blinkEvent = cycleEvent(function()
		arg_6_0:setOn(not arg_6_0:isOn())
	end, arg_6_2)

	if arg_6_1 > 0 then
		arg_6_0.blinkStopEvent = scheduleEvent(function()
			g_effects.stopBlink(arg_6_0)
		end, arg_6_1)
	end

	connect(arg_6_0, {
		onClick = g_effects.stopBlink
	})
end

function g_effects.stopBlink(arg_9_0)
	disconnect(arg_9_0, {
		onClick = g_effects.stopBlink
	})
	removeEvent(arg_9_0.blinkEvent)
	removeEvent(arg_9_0.blinkStopEvent)

	arg_9_0.blinkEvent = nil
	arg_9_0.blinkStopEvent = nil

	arg_9_0:setOn(false)
end

function g_effects.startBorderBlink(arg_10_0, arg_10_1, arg_10_2, arg_10_3)
	arg_10_1 = arg_10_1 or 250
	arg_10_2 = arg_10_2 or 500

	removeEvent(arg_10_0.borderBlinkEvent)
	removeEvent(arg_10_0.borderBlinkStopEvent)

	arg_10_0.borderBlinkEvent = cycleEvent(function()
		arg_10_0:setBorderWidth(arg_10_0:getBorderLeftWidth() == 0 and arg_10_3 or 0)
	end, arg_10_2)

	if arg_10_1 > 0 then
		arg_10_0.borderBlinkStopEvent = scheduleEvent(function()
			g_effects.stopBorderBlink(arg_10_0, arg_10_3)
		end, arg_10_1)
	end
end

function g_effects.stopBorderBlink(arg_13_0, arg_13_1)
	removeEvent(arg_13_0.borderBlinkEvent)
	removeEvent(arg_13_0.borderBlinkStopEvent)

	arg_13_0.borderBlinkEvent = nil
	arg_13_0.borderBlinkStopEvent = nil

	arg_13_0:setBorderWidth(arg_13_1)
end

function g_effects.doShake(arg_14_0, arg_14_1, arg_14_2, arg_14_3)
	arg_14_1 = arg_14_1 or 5
	arg_14_2 = arg_14_2 or 500

	if arg_14_0.shakeEvent then
		removeEvent(arg_14_0.shakeEvent)

		arg_14_0.shakeEvent = nil

		arg_14_0:setMarginLeft(arg_14_0.origLeft)
		arg_14_0:setMarginTop(arg_14_0.origTop)
	end

	arg_14_0.origLeft = arg_14_0:getMarginLeft()
	arg_14_0.origTop = arg_14_0:getMarginTop()

	local var_14_0 = g_clock.millis()

	arg_14_0.shakeEvent = cycleEvent(function()
		if g_clock.millis() - var_14_0 >= arg_14_2 then
			removeEvent(arg_14_0.shakeEvent)

			arg_14_0.shakeEvent = nil

			arg_14_0:setMarginLeft(arg_14_0.origLeft)
			arg_14_0:setMarginTop(arg_14_0.origTop)

			if arg_14_3 then
				arg_14_3()
			end
		else
			arg_14_0:setMarginLeft(arg_14_0.origLeft + math.random(-arg_14_1, arg_14_1))
			arg_14_0:setMarginTop(arg_14_0.origTop + math.random(-arg_14_1, arg_14_1))
		end
	end, 30)
end

function g_effects.stopShake(arg_16_0)
	if arg_16_0.shakeEvent then
		removeEvent(arg_16_0.shakeEvent)

		arg_16_0.shakeEvent = nil

		arg_16_0:setMarginLeft(arg_16_0.origLeft)
		arg_16_0:setMarginTop(arg_16_0.origTop)
	end
end
