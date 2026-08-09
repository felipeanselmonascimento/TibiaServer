UIScrollArea = extends(UIWidget, "UIScrollArea")

function UIScrollArea.create()
	local var_1_0 = UIScrollArea.internalCreate()

	var_1_0:setClipping(true)

	var_1_0.inverted = false
	var_1_0.alwaysScrollMaximum = false

	var_1_0:insertLuaCall("onLayoutUpdate")

	var_1_0.keepScrollRange = false
	var_1_0.invertedView = true

	return var_1_0
end

function UIScrollArea.onStyleApply(arg_2_0, arg_2_1, arg_2_2)
	for iter_2_0, iter_2_1 in pairs(arg_2_2) do
		if iter_2_0 == "vertical-scrollbar" then
			addEvent(function()
				local var_3_0 = arg_2_0:getParent()

				if var_3_0 then
					arg_2_0:setVerticalScrollBar(var_3_0:getChildById(iter_2_1))
				end
			end)
		elseif iter_2_0 == "horizontal-scrollbar" then
			addEvent(function()
				if arg_2_0:getParent() then
					arg_2_0:setHorizontalScrollBar(arg_2_0:getParent():getChildById(iter_2_1))
				end
			end)
		elseif iter_2_0 == "inverted-scroll" then
			arg_2_0:setInverted(iter_2_1)
		elseif iter_2_0 == "always-scroll-maximum" then
			arg_2_0:setAlwaysScrollMaximum(iter_2_1)
		elseif iter_2_0 == "keep-scroll-range" then
			arg_2_0:setKeepScrollRange(iter_2_1)
		elseif iter_2_0 == "inverted-view" then
			arg_2_0.invertedView = iter_2_1
		end
	end
end

function UIScrollArea.updateScrollBars(arg_5_0)
	local var_5_0 = math.max(arg_5_0:getChildrenRect().width - arg_5_0:getPaddingRect().width, 0)
	local var_5_1 = math.max(arg_5_0:getChildrenRect().height - arg_5_0:getPaddingRect().height, 0)
	local var_5_2 = arg_5_0.verticalScrollBar

	if var_5_2 and not arg_5_0.keepScrollRange then
		if arg_5_0.inverted then
			var_5_2:setMinimum(-var_5_1)
			var_5_2:setMaximum(0)
		else
			var_5_2:setMinimum(0)
			var_5_2:setMaximum(var_5_1)
		end
	end

	local var_5_3 = arg_5_0.horizontalScrollBar

	if var_5_3 and not arg_5_0.keepScrollRange then
		if arg_5_0.inverted then
			var_5_3:setMinimum(-var_5_0)
			var_5_3:setMaximum(0)
		else
			var_5_3:setMinimum(0)
			var_5_3:setMaximum(var_5_0)
		end
	end

	if arg_5_0.lastScrollWidth ~= var_5_0 then
		arg_5_0:onScrollWidthChange()
	end

	if arg_5_0.lastScrollHeight ~= var_5_1 then
		arg_5_0:onScrollHeightChange()
	end

	arg_5_0.lastScrollWidth = var_5_0
	arg_5_0.lastScrollHeight = var_5_1
end

function UIScrollArea.setVerticalScrollBar(arg_6_0, arg_6_1)
	arg_6_0.verticalScrollBar = arg_6_1

	connect(arg_6_0.verticalScrollBar, "onValueChange", function(arg_7_0, arg_7_1, arg_7_2)
		local var_7_0 = arg_6_0:getVirtualOffset()

		if not arg_6_0.keepScrollRange then
			var_7_0.y = arg_7_1

			arg_6_0:setVirtualOffset(var_7_0)
		end

		signalcall(arg_6_0.onScrollChange, arg_6_0, var_7_0)
	end)
	arg_6_0:updateScrollBars()
end

function UIScrollArea.setHorizontalScrollBar(arg_8_0, arg_8_1)
	arg_8_0.horizontalScrollBar = arg_8_1

	connect(arg_8_0.horizontalScrollBar, "onValueChange", function(arg_9_0, arg_9_1)
		local var_9_0 = arg_8_0:getVirtualOffset()

		if not arg_8_0.keepScrollRange then
			var_9_0.x = arg_9_1

			arg_8_0:setVirtualOffset(var_9_0)
		end

		signalcall(arg_8_0.onScrollChange, arg_8_0, var_9_0)
	end)
	arg_8_0:updateScrollBars()
end

function UIScrollArea.setInverted(arg_10_0, arg_10_1)
	arg_10_0.inverted = arg_10_1
end

function UIScrollArea.setAlwaysScrollMaximum(arg_11_0, arg_11_1)
	arg_11_0.alwaysScrollMaximum = arg_11_1
end

function UIScrollArea.setKeepScrollRange(arg_12_0, arg_12_1)
	arg_12_0.keepScrollRange = arg_12_1
end

function UIScrollArea.isKeepScrollRange(arg_13_0)
	return arg_13_0.keepScrollRange
end

function UIScrollArea.onLayoutUpdate(arg_14_0)
	if not arg_14_0 then
		return
	end

	arg_14_0:updateScrollBars()
end

function UIScrollArea.onMouseWheel(arg_15_0, arg_15_1, arg_15_2)
	if arg_15_0.verticalScrollBar then
		if not arg_15_0.verticalScrollBar:isOn() then
			return false
		end

		if arg_15_2 == MouseWheelUp then
			if arg_15_0.verticalScrollBar:getMinimum() >= arg_15_0.verticalScrollBar:getValue() then
				return false
			end

			arg_15_0.verticalScrollBar:decrement()
		else
			if arg_15_0.verticalScrollBar:getMaximum() <= arg_15_0.verticalScrollBar:getValue() then
				return false
			end

			arg_15_0.verticalScrollBar:increment()
		end
	elseif arg_15_0.horizontalScrollBar then
		if not arg_15_0.horizontalScrollBar:isOn() then
			return false
		end

		if arg_15_2 == MouseWheelUp then
			if not arg_15_0.invertedView then
				if arg_15_0.horizontalScrollBar:getMaximum() <= arg_15_0.horizontalScrollBar:getValue() then
					return false
				end

				arg_15_0.horizontalScrollBar:increment()
			else
				if arg_15_0.horizontalScrollBar:getMinimum() >= arg_15_0.horizontalScrollBar:getValue() then
					return false
				end

				arg_15_0.horizontalScrollBar:decrement()
			end
		elseif not arg_15_0.invertedView then
			if arg_15_0.horizontalScrollBar:getMinimum() >= arg_15_0.horizontalScrollBar:getValue() then
				return false
			end

			arg_15_0.horizontalScrollBar:decrement()
		else
			if arg_15_0.horizontalScrollBar:getMaximum() <= arg_15_0.horizontalScrollBar:getValue() then
				return false
			end

			arg_15_0.horizontalScrollBar:increment()
		end
	end

	return true
end

function UIScrollArea.ensureChildVisible(arg_16_0, arg_16_1, arg_16_2)
	if arg_16_1 then
		local var_16_0 = arg_16_0:getPaddingRect()

		arg_16_2 = arg_16_2 or {
			x = 0,
			y = 0
		}

		if arg_16_0.verticalScrollBar and arg_16_1.getY then
			local var_16_1 = var_16_0.y - arg_16_1:getY()

			if var_16_1 > 0 then
				arg_16_0.verticalScrollBar:decrement(var_16_1)
			end

			local var_16_2 = arg_16_1:getY() + arg_16_1:getHeight() + arg_16_2.y - (var_16_0.y + var_16_0.height)

			if var_16_2 > 0 then
				arg_16_0.verticalScrollBar:increment(var_16_2)
			end
		elseif arg_16_0.horizontalScrollBar then
			local var_16_3 = var_16_0.x - arg_16_1:getX()

			if var_16_3 > 0 then
				arg_16_0.horizontalScrollBar:decrement(var_16_3)
			end

			local var_16_4 = arg_16_1:getX() + arg_16_1:getWidth() + arg_16_2.x - (var_16_0.x + var_16_0.width)

			if var_16_4 > 0 then
				arg_16_0.horizontalScrollBar:increment(var_16_4)
			end
		end
	end
end

function UIScrollArea.onChildFocusChange(arg_17_0, arg_17_1, arg_17_2, arg_17_3)
	if not arg_17_1 or arg_17_1:getClassName() == "UIItem" then
		return
	end

	if arg_17_1 and (arg_17_3 == MouseFocusReason or arg_17_3 == KeyboardFocusReason) then
		arg_17_0:ensureChildVisible(arg_17_1)
	end
end

function UIScrollArea.onScrollWidthChange(arg_18_0)
	if arg_18_0.alwaysScrollMaximum and arg_18_0.horizontalScrollBar then
		arg_18_0.horizontalScrollBar:setValue(arg_18_0.horizontalScrollBar:getMaximum())
	end
end

function UIScrollArea.onScrollHeightChange(arg_19_0)
	if arg_19_0.alwaysScrollMaximum and arg_19_0.verticalScrollBar then
		arg_19_0.verticalScrollBar:setValue(arg_19_0.verticalScrollBar:getMaximum())
	end
end
