UIVerticalProgressBarSD = extends(UIWidget, "UIVerticalProgressBarSD")

function UIVerticalProgressBarSD.create()
	local var_1_0 = UIVerticalProgressBarSD.internalCreate()

	var_1_0:setFocusable(false)
	var_1_0:setOn(true)

	-- Os metodos desta classe leem minimum/maximum, mas o create so' inicializava
	-- min/max: qualquer setMinimum(x > 0) caia no math.min com maximum == nil e
	-- abortava quem chamou (era o que matava o timer de streak da reward wall).
	var_1_0.min = 0
	var_1_0.max = 100
	var_1_0.minimum = 0
	var_1_0.maximum = 100
	var_1_0.value = 0
	var_1_0.bgBorderLeft = 0
	var_1_0.bgBorderRight = 0
	var_1_0.bgBorderTop = 0
	var_1_0.bgBorderBottom = 0

	var_1_0:insertLuaCall("onSetup")
	var_1_0:insertLuaCall("onGeometryChange")

	return var_1_0
end

function UIVerticalProgressBarSD.setMinimum(arg_2_0, arg_2_1)
	arg_2_0.minimum = arg_2_1

	if arg_2_1 > arg_2_0.value then
		arg_2_0:setValue(arg_2_1)
	end
end

function UIVerticalProgressBarSD.setMaximum(arg_3_0, arg_3_1)
	arg_3_0.maximum = arg_3_1

	if arg_3_1 < arg_3_0.value then
		arg_3_0:setValue(arg_3_1)
	end
end

function UIVerticalProgressBarSD.setValue(arg_4_0, arg_4_1, arg_4_2, arg_4_3)
	if arg_4_2 then
		arg_4_0:setMinimum(arg_4_2)
	end

	if arg_4_3 then
		arg_4_0:setMaximum(arg_4_3)
	end

	arg_4_0.value = math.max(math.min(arg_4_1, arg_4_0.maximum), arg_4_0.minimum)

	arg_4_0:updateBackground()
end

function UIVerticalProgressBarSD.setPercent(arg_5_0, arg_5_1)
	arg_5_0:setValue(arg_5_1, 0, 100)
end

function UIVerticalProgressBarSD.getPercent(arg_6_0)
	return arg_6_0.value
end

function UIVerticalProgressBarSD.getPercentPixels(arg_7_0)
	return (arg_7_0.maximum - arg_7_0.minimum) / arg_7_0:getHeight()
end

function UIVerticalProgressBarSD.getProgress(arg_8_0)
	if arg_8_0.minimum == arg_8_0.maximum then
		return 1
	end

	return (arg_8_0.value - arg_8_0.minimum) / (arg_8_0.maximum - arg_8_0.minimum)
end

function UIVerticalProgressBarSD.updateBackground(arg_9_0)
	if arg_9_0:isOn() then
		local var_9_0 = math.round(math.max(arg_9_0:getProgress() * (arg_9_0:getHeight() - arg_9_0.bgBorderTop - arg_9_0.bgBorderBottom), 1))
		local var_9_1 = arg_9_0:getWidth() - arg_9_0.bgBorderLeft - arg_9_0.bgBorderRight
		local var_9_2 = {
			x = arg_9_0.bgBorderLeft,
			y = arg_9_0.bgBorderTop + (arg_9_0:getHeight() - var_9_0 - arg_9_0.bgBorderBottom),
			width = var_9_1,
			height = var_9_0
		}

		if arg_9_0:getImageSource() == "" then
			arg_9_0:setBackgroundRect(var_9_2)
		else
			arg_9_0:setImageRect(var_9_2)
		end

		if var_9_0 == 1 then
			arg_9_0:setImageVisible(false)
		else
			arg_9_0:setImageVisible(true)
		end
	end
end

function UIVerticalProgressBarSD.onSetup(arg_10_0)
	arg_10_0:updateBackground()
end

function UIVerticalProgressBarSD.onStyleApply(arg_11_0, arg_11_1, arg_11_2)
	for iter_11_0, iter_11_1 in pairs(arg_11_2) do
		if iter_11_0 == "background-border-left" then
			arg_11_0.bgBorderLeft = tonumber(iter_11_1)
		elseif iter_11_0 == "background-border-right" then
			arg_11_0.bgBorderRight = tonumber(iter_11_1)
		elseif iter_11_0 == "background-border-top" then
			arg_11_0.bgBorderTop = tonumber(iter_11_1)
		elseif iter_11_0 == "background-border-bottom" then
			arg_11_0.bgBorderBottom = tonumber(iter_11_1)
		elseif iter_11_0 == "background-border" then
			arg_11_0.bgBorderLeft = tonumber(iter_11_1)
			arg_11_0.bgBorderRight = tonumber(iter_11_1)
			arg_11_0.bgBorderTop = tonumber(iter_11_1)
			arg_11_0.bgBorderBottom = tonumber(iter_11_1)
		elseif iter_11_0 == "percent" then
			arg_11_0.percent = arg_11_0:setPercent(tonumber(iter_11_1))
		end
	end
end

function UIVerticalProgressBarSD.onGeometryChange(arg_12_0, arg_12_1, arg_12_2)
	if not arg_12_0:isOn() then
		arg_12_0:setHeight(0)
	end

	arg_12_0:updateBackground()
end
